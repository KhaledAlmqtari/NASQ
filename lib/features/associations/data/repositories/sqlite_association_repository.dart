import 'dart:convert';
import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/core/utils/id_generator.dart';
import 'package:finance_departments/features/associations/domain/entities/association_summary.dart';
import 'package:finance_departments/features/associations/domain/repositories/association_repository.dart';
import 'package:finance_departments/features/contributions/domain/rules/contribution_calculator.dart';

/// التنفيذ المحلي لمستودع الجمعيات والدورات باستخدام SQLite الذري.
class SqliteAssociationRepository implements AssociationRepository {
  SqliteAssociationRepository({required AppDatabase database}) : _db = database;

  final AppDatabase _db;

  @override
  Future<List<AssociationSummary>> getAssociationsForUser(String userId) async {
    final rows = await _db.raw.rawQuery('''
      SELECT DISTINCT a.id
      FROM Associations a
      LEFT JOIN Memberships m ON m.association_id = a.id AND m.user_id = ?
      WHERE a.manager_user_id = ? OR (m.user_id = ? AND m.status != 'DeletedBeforePayment')
      ORDER BY a.created_at DESC
    ''', [userId, userId, userId]);

    final list = <AssociationSummary>[];
    for (final row in rows) {
      final summary = await getAssociationSummary(
        associationId: row['id'] as String,
        userId: userId,
      );
      if (summary != null) {
        list.add(summary);
      }
    }
    return list;
  }

  @override
  Future<AssociationSummary?> getAssociationSummary({
    required String associationId,
    required String userId,
  }) async {
    final assocRows = await _db.raw.query(
      'Associations',
      where: 'id = ?',
      whereArgs: [associationId],
      limit: 1,
    );
    if (assocRows.isEmpty) return null;
    final assoc = assocRows.first;

    final cycleRows = await _db.raw.query(
      'AssociationCycles',
      where: 'association_id = ?',
      whereArgs: [associationId],
      orderBy: 'cycle_number DESC',
      limit: 1,
    );
    if (cycleRows.isEmpty) return null;
    final cycle = cycleRows.first;
    final cycleId = cycle['id'] as String;

    // عدد الأعضاء النشطين
    final membersCountRow = await _db.raw.rawQuery(
      "SELECT COUNT(*) AS cnt FROM Memberships WHERE cycle_id = ? AND status = 'Active'",
      [cycleId],
    );
    final activeMembersCount = (membersCountRow.first['cnt'] as int?) ?? 0;

    // عدد الأسهم النشطة
    final sharesCountRow = await _db.raw.rawQuery(
      "SELECT COUNT(*) AS cnt FROM Shares WHERE cycle_id = ? AND status = 'Active'",
      [cycleId],
    );
    final activeSharesCount = (sharesCountRow.first['cnt'] as int?) ?? 0;

    // حساب الصندوق الفعلي من حركات الصندوق المؤكدة
    final fundInRow = await _db.raw.rawQuery(
      "SELECT COALESCE(SUM(amount_minor), 0) AS total FROM FundTransactions WHERE cycle_id = ? AND direction = 'In'",
      [cycleId],
    );
    final fundOutRow = await _db.raw.rawQuery(
      "SELECT COALESCE(SUM(amount_minor), 0) AS total FROM FundTransactions WHERE cycle_id = ? AND direction = 'Out'",
      [cycleId],
    );
    final totalIn = (fundInRow.first['total'] as int?) ?? 0;
    final totalOut = (fundOutRow.first['total'] as int?) ?? 0;
    final actualBalance = totalIn - totalOut;

    // إجمالي التحصيل من المساهمات وإجمالي المستحقات المتبقية
    final collectedRow = await _db.raw.rawQuery(
      "SELECT COALESCE(SUM(amount_minor), 0) AS total FROM Payments WHERE cycle_id = ? AND status = 'Confirmed'",
      [cycleId],
    );
    final totalCollected = (collectedRow.first['total'] as int?) ?? 0;

    final dueRow = await _db.raw.rawQuery(
      "SELECT COALESCE(SUM(expected_amount_minor), 0) AS total FROM Contributions WHERE cycle_id = ? AND status = 'Due'",
      [cycleId],
    );
    final totalDue = (dueRow.first['total'] as int?) ?? 0;

    // أقرب موعد تسليم قادم
    final nextPayoutRows = await _db.raw.rawQuery('''
      SELECT p.due_date, m.display_name
      FROM Payouts p
      JOIN Memberships m ON m.id = p.membership_id
      WHERE p.cycle_id = ? AND p.status IN ('Scheduled', 'Due')
      ORDER BY p.due_date ASC
      LIMIT 1
    ''', [cycleId]);

    int? nextPayoutDateMs;
    String? nextPayoutMemberName;
    if (nextPayoutRows.isNotEmpty) {
      nextPayoutDateMs = nextPayoutRows.first['due_date'] as int?;
      nextPayoutMemberName = nextPayoutRows.first['display_name'] as String?;
    }

    // بيانات العضو الحالي (المشترك أو المدير بصفته مشتركاً)
    final myMemRows = await _db.raw.query(
      'Memberships',
      where: 'cycle_id = ? AND user_id = ?',
      whereArgs: [cycleId, userId],
      limit: 1,
    );
    var mySharesCount = 0;
    var myDueMinor = 0;
    var myPaidMinor = 0;
    int? myNextPayoutDateMs;

    if (myMemRows.isNotEmpty) {
      final myMemId = myMemRows.first['id'] as String;
      final mySharesRow = await _db.raw.rawQuery(
        "SELECT COUNT(*) AS cnt FROM Shares WHERE membership_id = ? AND status = 'Active'",
        [myMemId],
      );
      mySharesCount = (mySharesRow.first['cnt'] as int?) ?? 0;

      final myDueRow = await _db.raw.rawQuery(
        "SELECT COALESCE(SUM(expected_amount_minor), 0) AS total FROM Contributions WHERE membership_id = ? AND status = 'Due'",
        [myMemId],
      );
      myDueMinor = (myDueRow.first['total'] as int?) ?? 0;

      final myPaidRow = await _db.raw.rawQuery(
        "SELECT COALESCE(SUM(amount_minor), 0) AS total FROM Payments WHERE membership_id = ? AND status = 'Confirmed'",
        [myMemId],
      );
      myPaidMinor = (myPaidRow.first['total'] as int?) ?? 0;

      final myNextPayoutRow = await _db.raw.rawQuery(
        "SELECT due_date FROM Payouts WHERE membership_id = ? AND status IN ('Scheduled', 'Due') ORDER BY due_date ASC LIMIT 1",
        [myMemId],
      );
      if (myNextPayoutRow.isNotEmpty) {
        myNextPayoutDateMs = myNextPayoutRow.first['due_date'] as int?;
      }
    }

    return AssociationSummary(
      associationId: assoc['id'] as String,
      name: assoc['name'] as String,
      associationCode: assoc['association_code'] as String,
      currencyCode: assoc['currency_code'] as String,
      managerUserId: assoc['manager_user_id'] as String,
      status: assoc['status'] as String,
      activeCycleId: cycleId,
      cycleNumber: cycle['cycle_number'] as int,
      startDateMs: cycle['start_date'] as int,
      contributionPerShareMinor: cycle['contribution_per_share'] as int,
      intervalDays: cycle['interval_days'] as int,
      maxAllowedDelays: cycle['max_allowed_delays'] as int,
      openingBalanceMinor: cycle['opening_balance_minor'] as int,
      activeMembersCount: activeMembersCount,
      activeSharesCount: activeSharesCount,
      actualFundBalanceMinor: actualBalance,
      totalCollectedMinor: totalCollected,
      totalDueMinor: totalDue,
      isCurrentUserManager: assoc['manager_user_id'] == userId,
      nextPayoutDateMs: nextPayoutDateMs,
      nextPayoutMemberName: nextPayoutMemberName,
      mySharesCount: mySharesCount,
      myDueMinor: myDueMinor,
      myPaidMinor: myPaidMinor,
      myNextPayoutDateMs: myNextPayoutDateMs,
    );
  }

  @override
  Future<AssociationSummary> createAssociation({
    required String name,
    required String managerUserId,
    required String managerDisplayName,
    required int startDateMs,
    required int contributionPerShareMinor,
    required int intervalDays,
    required int maxAllowedDelays,
    required int openingBalanceMinor,
    required int managerSharesCount,
    String currencyCode = 'YER',
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const ValidationFailure('اسم الجمعية مطلوب');
    }
    if (contributionPerShareMinor <= 0) {
      throw const ValidationFailure('المساهمة الدورية للسهم يجب أن تكون أكبر من صفر');
    }
    if (intervalDays <= 0) {
      throw const ValidationFailure('الفاصل الزمني بالأيام يجب أن يكون أكبر من صفر');
    }
    if (openingBalanceMinor < 0) {
      throw const ValidationFailure('الرصيد الافتتاحي لا يمكن أن يكون سالباً');
    }
    if (managerSharesCount < 0) {
      throw const ValidationFailure('عدد الأسهم لا يمكن أن يكون سالباً');
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final assocId = IdGenerator.newUuid();
    final cycleId = IdGenerator.newUuid();
    final assocCode = IdGenerator.newShortCode(prefix: 'JAM', length: 6);

    await _db.runInTransaction((txn) async {
      await txn.insert('Associations', {
        'id': assocId,
        'name': cleanName,
        'manager_user_id': managerUserId,
        'currency_code': currencyCode,
        'association_code': assocCode,
        'status': 'DrawPending',
        'created_at': nowMs,
      });

      await txn.insert('AssociationCycles', {
        'id': cycleId,
        'association_id': assocId,
        'cycle_number': 1,
        'start_date': startDateMs,
        'contribution_per_share': contributionPerShareMinor,
        'interval_days': intervalDays,
        'max_allowed_delays': maxAllowedDelays,
        'opening_balance_minor': openingBalanceMinor,
        'status': 'DrawPending',
        'created_at': nowMs,
        'completed_at': null,
      });

      if (openingBalanceMinor > 0) {
        await txn.insert('FundTransactions', {
          'id': IdGenerator.newUuid(),
          'association_id': assocId,
          'cycle_id': cycleId,
          'transaction_type': 'OpeningBalance',
          'direction': 'In',
          'amount_minor': openingBalanceMinor,
          'source_type': 'AssociationCycle',
          'source_id': cycleId,
          'transaction_date': nowMs,
          'created_by': managerUserId,
          'reversal_of_id': null,
          'reason': 'الرصيد الافتتاحي للدورة الأولى',
        });
      }

      if (managerSharesCount > 0) {
        final memId = IdGenerator.newUuid();
        final batchId = IdGenerator.newUuid();
        final groupId = managerSharesCount > 1 ? IdGenerator.newUuid() : null;

        await txn.insert('Memberships', {
          'id': memId,
          'association_id': assocId,
          'cycle_id': cycleId,
          'user_id': managerUserId,
          'display_name': managerDisplayName,
          'phone': null,
          'joined_at': nowMs,
          'status': 'Active',
          'role': 'Manager',
          'join_source': 'Direct',
        });

        for (var i = 0; i < managerSharesCount; i++) {
          await txn.insert('Shares', {
            'id': IdGenerator.newUuid(),
            'membership_id': memId,
            'association_id': assocId,
            'cycle_id': cycleId,
            'created_at': nowMs,
            'status': 'Active',
            'creation_batch_id': batchId,
            'initial_group_id': groupId,
          });
        }

        // إنشاء التزام الفترة الأولى للمدير بصفته مشتركاً بالقواعد نفسها
        final firstDueAmount = ContributionCalculator.calculateMemberPeriodicContribution(
          activeShares: managerSharesCount,
          contributionPerShareMinor: contributionPerShareMinor,
        );
        await txn.insert('Contributions', {
          'id': IdGenerator.newUuid(),
          'membership_id': memId,
          'cycle_id': cycleId,
          'period_number': 1,
          'due_date': startDateMs,
          'expected_amount_minor': firstDueAmount,
          'status': 'Due',
        });
      }

      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': assocId,
        'cycle_id': cycleId,
        'actor_user_id': managerUserId,
        'entity_type': 'Association',
        'entity_id': assocId,
        'action': 'CreateAssociation',
        'before_json': null,
        'after_json': jsonEncode({
          'name': cleanName,
          'contribution_per_share': contributionPerShareMinor,
          'interval_days': intervalDays,
          'opening_balance_minor': openingBalanceMinor,
        }),
        'reason': 'إنشاء جمعية جديدة',
        'created_at': nowMs,
      });
    });

    final summary = await getAssociationSummary(
      associationId: assocId,
      userId: managerUserId,
    );
    return summary!;
  }

  @override
  Future<void> createNextCycle({
    required String associationId,
    required String actorUserId,
    required int startDateMs,
    required int contributionPerShareMinor,
    required int intervalDays,
    required int maxAllowedDelays,
    required int openingBalanceMinor,
  }) async {
    final assocRows = await _db.raw.query(
      'Associations',
      where: 'id = ?',
      whereArgs: [associationId],
      limit: 1,
    );
    if (assocRows.isEmpty) {
      throw const ValidationFailure('الجمعية غير موجودة');
    }
    if (assocRows.first['manager_user_id'] != actorUserId) {
      throw const PermissionFailure('مدير الجمعية فقط يمكنه إنشاء دورة جديدة');
    }

    final lastCycleRows = await _db.raw.query(
      'AssociationCycles',
      where: 'association_id = ?',
      whereArgs: [associationId],
      orderBy: 'cycle_number DESC',
      limit: 1,
    );
    final lastCycle = lastCycleRows.first;
    final lastCycleId = lastCycle['id'] as String;
    final nextCycleNumber = (lastCycle['cycle_number'] as int) + 1;
    final newCycleId = IdGenerator.newUuid();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    await _db.runInTransaction((txn) async {
      await txn.insert('AssociationCycles', {
        'id': newCycleId,
        'association_id': associationId,
        'cycle_number': nextCycleNumber,
        'start_date': startDateMs,
        'contribution_per_share': contributionPerShareMinor,
        'interval_days': intervalDays,
        'max_allowed_delays': maxAllowedDelays,
        'opening_balance_minor': openingBalanceMinor,
        'status': 'DrawPending',
        'created_at': nowMs,
        'completed_at': null,
      });

      await txn.update(
        'Associations',
        {'status': 'DrawPending'},
        where: 'id = ?',
        whereArgs: [associationId],
      );

      if (openingBalanceMinor > 0) {
        await txn.insert('FundTransactions', {
          'id': IdGenerator.newUuid(),
          'association_id': associationId,
          'cycle_id': newCycleId,
          'transaction_type': 'OpeningBalance',
          'direction': 'In',
          'amount_minor': openingBalanceMinor,
          'source_type': 'AssociationCycle',
          'source_id': newCycleId,
          'transaction_date': nowMs,
          'created_by': actorUserId,
          'reversal_of_id': null,
          'reason': 'الرصيد الافتتاحي للدورة رقم $nextCycleNumber',
        });
      }

      // نسخ الأعضاء النشطين وأسهمهم كاقتراح للدورة الجديدة دون نقل أرصدة سابقة
      final oldMembers = await txn.query(
        'Memberships',
        where: "cycle_id = ? AND status = 'Active'",
        whereArgs: [lastCycleId],
      );

      for (final mem in oldMembers) {
        final newMemId = IdGenerator.newUuid();
        await txn.insert('Memberships', {
          'id': newMemId,
          'association_id': associationId,
          'cycle_id': newCycleId,
          'user_id': mem['user_id'],
          'display_name': mem['display_name'],
          'phone': mem['phone'],
          'joined_at': nowMs,
          'status': 'Active',
          'role': mem['role'],
          'join_source': 'Direct',
        });

        final oldShares = await txn.query(
          'Shares',
          where: "membership_id = ? AND status = 'Active'",
          whereArgs: [mem['id']],
        );
        if (oldShares.isNotEmpty) {
          final batchId = IdGenerator.newUuid();
          final groupId = oldShares.length > 1 ? IdGenerator.newUuid() : null;
          for (var i = 0; i < oldShares.length; i++) {
            await txn.insert('Shares', {
              'id': IdGenerator.newUuid(),
              'membership_id': newMemId,
              'association_id': associationId,
              'cycle_id': newCycleId,
              'created_at': nowMs,
              'status': 'Active',
              'creation_batch_id': batchId,
              'initial_group_id': groupId,
            });
          }

          final dueAmount = ContributionCalculator.calculateMemberPeriodicContribution(
            activeShares: oldShares.length,
            contributionPerShareMinor: contributionPerShareMinor,
          );
          await txn.insert('Contributions', {
            'id': IdGenerator.newUuid(),
            'membership_id': newMemId,
            'cycle_id': newCycleId,
            'period_number': 1,
            'due_date': startDateMs,
            'expected_amount_minor': dueAmount,
            'status': 'Due',
          });
        }
      }

      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': newCycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'AssociationCycle',
        'entity_id': newCycleId,
        'action': 'CreateNextCycle',
        'before_json': jsonEncode({'previous_cycle_id': lastCycleId}),
        'after_json': jsonEncode({'cycle_number': nextCycleNumber}),
        'reason': 'إنشاء دورة جديدة من دورة سابقة',
        'created_at': nowMs,
      });
    });
  }

  @override
  Future<void> archiveAssociation({
    required String associationId,
    required String actorUserId,
  }) async {
    final assocRows = await _db.raw.query(
      'Associations',
      where: 'id = ?',
      whereArgs: [associationId],
      limit: 1,
    );
    if (assocRows.isEmpty) return;
    if (assocRows.first['manager_user_id'] != actorUserId) {
      throw const PermissionFailure('مدير الجمعية فقط يمكنه أرشفة الجمعية');
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.runInTransaction((txn) async {
      await txn.update(
        'Associations',
        {'status': 'Archived'},
        where: 'id = ?',
        whereArgs: [associationId],
      );
      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': null,
        'actor_user_id': actorUserId,
        'entity_type': 'Association',
        'entity_id': associationId,
        'action': 'ArchiveAssociation',
        'before_json': jsonEncode({'status': assocRows.first['status']}),
        'after_json': jsonEncode({'status': 'Archived'}),
        'reason': 'أرشفة الجمعية للقراءة فقط',
        'created_at': nowMs,
      });
    });
  }
}
