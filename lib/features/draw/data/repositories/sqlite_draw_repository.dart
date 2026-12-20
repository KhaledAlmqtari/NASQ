import 'dart:convert';
import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/core/utils/id_generator.dart';
import 'package:finance_departments/features/draw/domain/entities/draw_schedule_view.dart';
import 'package:finance_departments/features/draw/domain/repositories/draw_repository.dart';
import 'package:finance_departments/features/draw/domain/services/draw_engine.dart';

/// التنفيذ المحلي لمستودع القرعة وجدول الاستلام في SQLite.
class SqliteDrawRepository implements DrawRepository {
  SqliteDrawRepository({required AppDatabase database}) : _db = database;

  final AppDatabase _db;

  Future<void> _assertManager({
    required String associationId,
    required String actorUserId,
  }) async {
    final rows = await _db.raw.query(
      'Associations',
      where: 'id = ?',
      whereArgs: [associationId],
      limit: 1,
    );
    if (rows.isEmpty) throw const ValidationFailure('الجمعية غير موجودة');
    if (rows.first['status'] == 'Archived') {
      throw const PermissionFailure('الجمعية مؤرشفة للقراءة فقط');
    }
    if (rows.first['manager_user_id'] != actorUserId) {
      throw const PermissionFailure('إدارة القرعة متاحة للمدير فقط');
    }
  }

  @override
  Future<CycleDrawState> getCycleDraw(String cycleId) async {
    final draws = await _db.raw.query(
      'Draws',
      where: "cycle_id = ? AND status != 'Superseded'",
      whereArgs: [cycleId],
      orderBy: 'version DESC',
      limit: 1,
    );
    if (draws.isEmpty) {
      return const CycleDrawState(drawId: null, status: 'None', items: []);
    }
    final draw = draws.first;
    final drawId = draw['id'] as String;

    final resultRows = await _db.raw.rawQuery('''
      SELECT dr.*, s.membership_id, m.display_name
      FROM DrawResults dr
      JOIN Shares s ON s.id = dr.share_id
      JOIN Memberships m ON m.id = s.membership_id
      WHERE dr.draw_id = ?
      ORDER BY dr.position ASC
    ''', [drawId]);

    final items = resultRows
        .map(
          (r) => DrawScheduleViewItem(
            drawResultId: r['id'] as String,
            shareId: r['share_id'] as String,
            membershipId: r['membership_id'] as String,
            memberName: r['display_name'] as String,
            position: r['position'] as int,
            scheduledDateMs: r['scheduled_date'] as int,
            amountMinor: r['amount_minor'] as int,
            status: r['status'] as String,
          ),
        )
        .toList();

    return CycleDrawState(
      drawId: drawId,
      status: draw['status'] as String,
      items: items,
    );
  }

  @override
  Future<void> runRandomDraw({
    required String associationId,
    required String cycleId,
    required String actorUserId,
  }) async {
    await _assertManager(associationId: associationId, actorUserId: actorUserId);

    final approved = await _db.raw.query(
      'Draws',
      where: "cycle_id = ? AND status = 'Approved'",
      whereArgs: [cycleId],
      limit: 1,
    );
    if (approved.isNotEmpty) {
      throw const FinancialInvariantFailure('القرعة معتمدة ومقفلة بالفعل لهذه الدورة');
    }

    final cycleRows = await _db.raw.query(
      'AssociationCycles',
      where: 'id = ?',
      whereArgs: [cycleId],
      limit: 1,
    );
    if (cycleRows.isEmpty) throw const ValidationFailure('الدورة غير موجودة');
    final cycle = cycleRows.first;

    final shareRows = await _db.raw.query(
      'Shares',
      where: "cycle_id = ? AND status = 'Active'",
      whereArgs: [cycleId],
    );
    final inputs = shareRows
        .map(
          (r) => DrawShareInput(
            shareId: r['id'] as String,
            membershipId: r['membership_id'] as String,
            initialGroupId: r['initial_group_id'] as String?,
          ),
        )
        .toList();

    final schedule = DrawEngine.generateInitialDraw(
      shares: inputs,
      startDateMs: cycle['start_date'] as int,
      intervalDays: cycle['interval_days'] as int,
      contributionPerShareMinor: cycle['contribution_per_share'] as int,
    );

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final drawId = IdGenerator.newUuid();

    await _db.runInTransaction((txn) async {
      // تحويل أي مسودة سابقة إلى Superseded
      final prevRows = await txn.rawQuery(
        'SELECT COALESCE(MAX(version), 0) AS max_v FROM Draws WHERE cycle_id = ?',
        [cycleId],
      );
      final nextVersion = ((prevRows.first['max_v'] as int?) ?? 0) + 1;

      await txn.update(
        'Draws',
        {'status': 'Superseded'},
        where: "cycle_id = ? AND status = 'Draft'",
        whereArgs: [cycleId],
      );

      await txn.insert('Draws', {
        'id': drawId,
        'association_id': associationId,
        'cycle_id': cycleId,
        'version': nextVersion,
        'randomization_method': DrawEngine.algorithmName,
        'created_at': nowMs,
        'approved_at': null,
        'approved_by': null,
        'status': 'Draft',
      });

      for (final item in schedule) {
        await txn.insert('DrawResults', {
          'id': IdGenerator.newUuid(),
          'draw_id': drawId,
          'share_id': item.shareId,
          'position': item.position,
          'scheduled_date': item.scheduledDateMs,
          'status': 'Scheduled',
          'amount_minor': item.amountMinor,
        });
      }

      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'Draw',
        'entity_id': drawId,
        'action': 'RunDraw',
        'before_json': null,
        'after_json': jsonEncode({'version': nextVersion, 'shares': schedule.length}),
        'reason': 'إجراء قرعة عشوائية (مسودة)',
        'created_at': nowMs,
      });
    });
  }

  @override
  Future<void> swapPositionsBeforeApproval({
    required String drawId,
    required String actorUserId,
    required int firstPosition,
    required int secondPosition,
  }) async {
    if (firstPosition == secondPosition) return;
    final drawRows = await _db.raw.query('Draws', where: 'id = ?', whereArgs: [drawId], limit: 1);
    if (drawRows.isEmpty) throw const ValidationFailure('القرعة غير موجودة');
    final draw = drawRows.first;
    if (draw['status'] != 'Draft') {
      throw const FinancialInvariantFailure('لا يمكن التعديل العادي بعد اعتماد القرعة');
    }
    await _assertManager(
      associationId: draw['association_id'] as String,
      actorUserId: actorUserId,
    );

    await _swapInternal(
      drawId: drawId,
      firstPosition: firstPosition,
      secondPosition: secondPosition,
    );
  }

  @override
  Future<void> approveDraw({
    required String drawId,
    required String actorUserId,
  }) async {
    final drawRows = await _db.raw.query('Draws', where: 'id = ?', whereArgs: [drawId], limit: 1);
    if (drawRows.isEmpty) throw const ValidationFailure('القرعة غير موجودة');
    final draw = drawRows.first;
    if (draw['status'] != 'Draft') {
      throw const FinancialInvariantFailure('القرعة معتمدة مسبقاً أو ملغاة');
    }

    final associationId = draw['association_id'] as String;
    final cycleId = draw['cycle_id'] as String;
    await _assertManager(associationId: associationId, actorUserId: actorUserId);

    final results = await _db.raw.rawQuery('''
      SELECT dr.*, s.membership_id
      FROM DrawResults dr
      JOIN Shares s ON s.id = dr.share_id
      WHERE dr.draw_id = ?
      ORDER BY dr.position ASC
    ''', [drawId]);

    if (results.isEmpty) {
      throw const ValidationFailure('لا توجد نتائج قرعة للاعتماد');
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.runInTransaction((txn) async {
      await txn.update(
        'Draws',
        {
          'status': 'Approved',
          'approved_at': nowMs,
          'approved_by': actorUserId,
        },
        where: 'id = ?',
        whereArgs: [drawId],
      );

      await txn.update(
        'Associations',
        {'status': 'Running'},
        where: 'id = ?',
        whereArgs: [associationId],
      );
      await txn.update(
        'AssociationCycles',
        {'status': 'Running'},
        where: 'id = ?',
        whereArgs: [cycleId],
      );

      // إنشاء استحقاقات التسليم لكل سهم في القرعة المعتمدة
      for (final r in results) {
        await txn.insert('Payouts', {
          'id': IdGenerator.newUuid(),
          'draw_result_id': r['id'],
          'membership_id': r['membership_id'],
          'cycle_id': cycleId,
          'due_date': r['scheduled_date'],
          'expected_amount_minor': r['amount_minor'],
          'status': 'Scheduled',
        });
      }

      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'Draw',
        'entity_id': drawId,
        'action': 'ApproveDraw',
        'before_json': jsonEncode({'status': 'Draft'}),
        'after_json': jsonEncode({'status': 'Approved'}),
        'reason': 'اعتماد القرعة وإقفال الترتيب',
        'created_at': nowMs,
      });
    });
  }

  @override
  Future<void> exceptionalSwapAfterApproval({
    required String drawId,
    required String actorUserId,
    required int firstPosition,
    required int secondPosition,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw const ValidationFailure('يجب كتابة سبب واضح للتصحيح الاستثنائي');
    }
    final drawRows = await _db.raw.query('Draws', where: 'id = ?', whereArgs: [drawId], limit: 1);
    if (drawRows.isEmpty) throw const ValidationFailure('القرعة غير موجودة');
    final draw = drawRows.first;
    final associationId = draw['association_id'] as String;
    final cycleId = draw['cycle_id'] as String;

    await _assertManager(associationId: associationId, actorUserId: actorUserId);

    await _swapInternal(
      drawId: drawId,
      firstPosition: firstPosition,
      secondPosition: secondPosition,
    );

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.raw.insert('AuditLogs', {
      'id': IdGenerator.newUuid(),
      'association_id': associationId,
      'cycle_id': cycleId,
      'actor_user_id': actorUserId,
      'entity_type': 'Draw',
      'entity_id': drawId,
      'action': 'ExceptionalDrawCorrection',
      'before_json': jsonEncode({'posA': firstPosition, 'posB': secondPosition}),
      'after_json': jsonEncode({'posA': secondPosition, 'posB': firstPosition}),
      'reason': reason.trim(),
      'created_at': nowMs,
    });
  }

  Future<void> _swapInternal({
    required String drawId,
    required int firstPosition,
    required int secondPosition,
  }) async {
    final rows = await _db.raw.query(
      'DrawResults',
      where: 'draw_id = ? AND position IN (?, ?)',
      whereArgs: [drawId, firstPosition, secondPosition],
    );
    if (rows.length != 2) {
      throw const ValidationFailure('أحد الموضعين غير موجود في القرعة');
    }
    final a = rows[0];
    final b = rows[1];
    if (a['status'] == 'Paid' || b['status'] == 'Paid') {
      throw const FinancialInvariantFailure('لا يمكن تعديل ترتيب دور تم تسليمه بالفعل');
    }

    await _db.runInTransaction((txn) async {
      // تبديل الموضعين باستخدام قيمة مؤقتة لتجنب تعارض القيد الفريد
      await txn.update(
        'DrawResults',
        {'position': 999999},
        where: 'id = ?',
        whereArgs: [a['id']],
      );
      await txn.update(
        'DrawResults',
        {
          'position': a['position'],
          'scheduled_date': a['scheduled_date'],
        },
        where: 'id = ?',
        whereArgs: [b['id']],
      );
      await txn.update(
        'DrawResults',
        {
          'position': b['position'],
          'scheduled_date': b['scheduled_date'],
        },
        where: 'id = ?',
        whereArgs: [a['id']],
      );

      // تحديث مواعيد Payouts المرتبطة إن وجدت
      await txn.update(
        'Payouts',
        {'due_date': a['scheduled_date']},
        where: "draw_result_id = ? AND status IN ('Scheduled', 'Due')",
        whereArgs: [b['id']],
      );
      await txn.update(
        'Payouts',
        {'due_date': b['scheduled_date']},
        where: "draw_result_id = ? AND status IN ('Scheduled', 'Due')",
        whereArgs: [a['id']],
      );
    });
  }
}
