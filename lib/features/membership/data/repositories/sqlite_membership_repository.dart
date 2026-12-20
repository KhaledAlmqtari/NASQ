import 'dart:convert';
import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/core/utils/id_generator.dart';
import 'package:finance_departments/features/contributions/domain/rules/contribution_calculator.dart';
import 'package:finance_departments/features/draw/domain/services/draw_engine.dart';
import 'package:finance_departments/features/membership/domain/entities/member_overview.dart';
import 'package:finance_departments/features/membership/domain/repositories/membership_repository.dart';
import 'package:finance_departments/features/settlements/domain/rules/settlement_calculator.dart';

/// التنفيذ المحلي لمستودع العضويات والأسهم ونقل الإدارة في SQLite.
class SqliteMembershipRepository implements MembershipRepository {
  SqliteMembershipRepository({required AppDatabase database}) : _db = database;

  final AppDatabase _db;

  @override
  Future<List<MemberOverview>> getMembersForCycle(String cycleId) async {
    final rows = await _db.raw.rawQuery('''
      SELECT
        m.id,
        m.association_id,
        m.cycle_id,
        m.user_id,
        m.display_name,
        m.phone,
        m.status,
        m.role,
        m.joined_at,
        (SELECT COUNT(*) FROM Shares s WHERE s.membership_id = m.id AND s.status = 'Active') AS active_shares,
        (SELECT COALESCE(SUM(p.amount_minor), 0) FROM Payments p WHERE p.membership_id = m.id AND p.status = 'Confirmed') AS total_paid,
        (SELECT COALESCE(SUM(c.expected_amount_minor), 0) FROM Contributions c WHERE c.membership_id = m.id AND c.status = 'Due') AS total_due,
        (SELECT COUNT(*) FROM Delays d WHERE d.membership_id = m.id) AS delays_count
      FROM Memberships m
      WHERE m.cycle_id = ? AND m.status != 'DeletedBeforePayment'
      ORDER BY m.joined_at ASC
    ''', [cycleId]);

    return rows
        .map(
          (r) => MemberOverview(
            membershipId: r['id'] as String,
            associationId: r['association_id'] as String,
            cycleId: r['cycle_id'] as String,
            userId: r['user_id'] as String?,
            displayName: r['display_name'] as String,
            phone: r['phone'] as String?,
            status: r['status'] as String,
            role: r['role'] as String,
            joinedAtMs: r['joined_at'] as int,
            activeSharesCount: (r['active_shares'] as int?) ?? 0,
            totalPaidMinor: (r['total_paid'] as int?) ?? 0,
            totalDueMinor: (r['total_due'] as int?) ?? 0,
            delaysCount: (r['delays_count'] as int?) ?? 0,
          ),
        )
        .toList();
  }

  Future<void> _assertNotArchivedAndIsManager({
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
      throw const PermissionFailure('هذه العملية متاحة لمدير الجمعية فقط');
    }
  }

  Future<bool> _hasAnyExecutedPayout(String cycleId) async {
    final rows = await _db.raw.rawQuery(
      "SELECT COUNT(*) AS cnt FROM PayoutTransactions WHERE status = 'Confirmed' AND payout_id IN (SELECT id FROM Payouts WHERE cycle_id = ?)",
      [cycleId],
    );
    return ((rows.first['cnt'] as int?) ?? 0) > 0;
  }

  @override
  Future<void> addMemberDirectly({
    required String associationId,
    required String cycleId,
    required String actorUserId,
    required String displayName,
    required int sharesCount,
    String? phone,
    int elapsedPeriods = 0,
  }) async {
    await _assertNotArchivedAndIsManager(
      associationId: associationId,
      actorUserId: actorUserId,
    );
    if (displayName.trim().isEmpty) {
      throw const ValidationFailure('اسم العضو مطلوب');
    }
    if (sharesCount <= 0) {
      throw const ValidationFailure('يجب تحديد سهم واحد على الأقل للعضو');
    }
    if (await _hasAnyExecutedPayout(cycleId)) {
      throw const FinancialInvariantFailure(
        'لا يُسمح بإضافة أعضاء جدد بعد تنفيذ أول تسليم فعلي في الدورة',
      );
    }

    final cycleRows = await _db.raw.query(
      'AssociationCycles',
      where: 'id = ?',
      whereArgs: [cycleId],
      limit: 1,
    );
    if (cycleRows.isEmpty) throw const ValidationFailure('الدورة غير موجودة');
    final cycle = cycleRows.first;
    final perShare = cycle['contribution_per_share'] as int;
    final startMs = cycle['start_date'] as int;
    final intervalMs = Duration(days: cycle['interval_days'] as int).inMilliseconds;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final memId = IdGenerator.newUuid();
    final batchId = IdGenerator.newUuid();
    final groupId = sharesCount > 1 ? IdGenerator.newUuid() : null;

    await _db.runInTransaction((txn) async {
      await txn.insert('Memberships', {
        'id': memId,
        'association_id': associationId,
        'cycle_id': cycleId,
        'user_id': null,
        'display_name': displayName.trim(),
        'phone': phone?.trim(),
        'joined_at': nowMs,
        'status': 'Active',
        'role': 'Member',
        'join_source': 'Direct',
      });

      for (var i = 0; i < sharesCount; i++) {
        await txn.insert('Shares', {
          'id': IdGenerator.newUuid(),
          'membership_id': memId,
          'association_id': associationId,
          'cycle_id': cycleId,
          'created_at': nowMs,
          'status': 'Active',
          'creation_batch_id': batchId,
          'initial_group_id': groupId,
        });
      }

      // تسجيل الالتزامات السابقة إذا انضم بعد انقضاء دورات + التزام الفترة الحالية
      final totalPeriods = elapsedPeriods + 1;
      final obligations = ContributionCalculator.calculateLateJoinerPastObligations(
        activeShares: sharesCount,
        contributionPerShareMinor: perShare,
        elapsedPeriods: totalPeriods,
      );
      for (var p = 1; p <= obligations.length; p++) {
        await txn.insert('Contributions', {
          'id': IdGenerator.newUuid(),
          'membership_id': memId,
          'cycle_id': cycleId,
          'period_number': p,
          'due_date': startMs + ((p - 1) * intervalMs),
          'expected_amount_minor': obligations[p - 1],
          'status': 'Due',
        });
      }

      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'Membership',
        'entity_id': memId,
        'action': 'AddMember',
        'before_json': null,
        'after_json': jsonEncode({
          'display_name': displayName.trim(),
          'shares_count': sharesCount,
          'elapsed_periods': elapsedPeriods,
        }),
        'reason': 'إضافة عضو جديد',
        'created_at': nowMs,
      });
    });
  }

  @override
  Future<void> adjustSharesBeforeFirstPayout({
    required String membershipId,
    required String actorUserId,
    required int newSharesCount,
  }) async {
    if (newSharesCount <= 0) {
      throw const ValidationFailure('يجب أن يبقى سهم واحد على الأقل؛ استخدم الإقصاء أو الانسحاب للإلغاء الكامل');
    }

    final memRows = await _db.raw.query(
      'Memberships',
      where: 'id = ?',
      whereArgs: [membershipId],
      limit: 1,
    );
    if (memRows.isEmpty) throw const ValidationFailure('العضوية غير موجودة');
    final mem = memRows.first;
    final associationId = mem['association_id'] as String;
    final cycleId = mem['cycle_id'] as String;

    await _assertNotArchivedAndIsManager(
      associationId: associationId,
      actorUserId: actorUserId,
    );
    if (await _hasAnyExecutedPayout(cycleId)) {
      throw const FinancialInvariantFailure(
        'لا يُسمح بتعديل الأسهم بعد تنفيذ أول تسليم فعلي',
      );
    }

    final currentShares = await _db.raw.query(
      'Shares',
      where: "membership_id = ? AND status = 'Active'",
      whereArgs: [membershipId],
      orderBy: 'created_at ASC',
    );
    final currentCount = currentShares.length;
    if (currentCount == newSharesCount) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final cycleRows = await _db.raw.query(
      'AssociationCycles',
      where: 'id = ?',
      whereArgs: [cycleId],
      limit: 1,
    );
    final perShare = cycleRows.first['contribution_per_share'] as int;

    await _db.runInTransaction((txn) async {
      if (newSharesCount > currentCount) {
        final diff = newSharesCount - currentCount;
        final batchId = IdGenerator.newUuid();
        for (var i = 0; i < diff; i++) {
          await txn.insert('Shares', {
            'id': IdGenerator.newUuid(),
            'membership_id': membershipId,
            'association_id': associationId,
            'cycle_id': cycleId,
            'created_at': nowMs,
            'status': 'Active',
            'creation_batch_id': batchId,
            'initial_group_id': null,
          });
        }
      } else {
        // إلغاء الأسهم الزائدة من نهاية أسهم العضو
        final toCancelCount = currentCount - newSharesCount;
        final toCancel = currentShares.reversed.take(toCancelCount);
        for (final share in toCancel) {
          await txn.update(
            'Shares',
            {'status': 'Cancelled'},
            where: 'id = ?',
            whereArgs: [share['id']],
          );
          await txn.update(
            'DrawResults',
            {'status': 'Cancelled'},
            where: "share_id = ? AND status IN ('Scheduled', 'Due')",
            whereArgs: [share['id']],
          );
        }
      }

      // تحديث قيمة المساهمة المستقبلية غير المدفوعة للعضو
      final newExpected = ContributionCalculator.calculateMemberPeriodicContribution(
        activeShares: newSharesCount,
        contributionPerShareMinor: perShare,
      );
      await txn.update(
        'Contributions',
        {'expected_amount_minor': newExpected},
        where: "membership_id = ? AND status = 'Due'",
        whereArgs: [membershipId],
      );

      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'Shares',
        'entity_id': membershipId,
        'action': 'AdjustShares',
        'before_json': jsonEncode({'shares': currentCount}),
        'after_json': jsonEncode({'shares': newSharesCount}),
        'reason': 'تعديل عدد الأسهم قبل أول تسليم',
        'created_at': nowMs,
      });
    });
  }

  @override
  Future<void> excludeOrWithdrawMember({
    required String membershipId,
    required String actorUserId,
    required bool isWithdrawal,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw const ValidationFailure('يجب توضيح سبب الإقصاء أو الانسحاب');
    }

    final memRows = await _db.raw.query(
      'Memberships',
      where: 'id = ?',
      whereArgs: [membershipId],
      limit: 1,
    );
    if (memRows.isEmpty) throw const ValidationFailure('العضوية غير موجودة');
    final mem = memRows.first;
    final associationId = mem['association_id'] as String;
    final cycleId = mem['cycle_id'] as String;

    await _assertNotArchivedAndIsManager(
      associationId: associationId,
      actorUserId: actorUserId,
    );

    final paidRow = await _db.raw.rawQuery(
      "SELECT COALESCE(SUM(amount_minor), 0) AS total FROM Payments WHERE membership_id = ? AND status = 'Confirmed'",
      [membershipId],
    );
    final totalPaid = (paidRow.first['total'] as int?) ?? 0;

    final receivedRow = await _db.raw.rawQuery('''
      SELECT COALESCE(SUM(pt.amount_minor), 0) AS total
      FROM PayoutTransactions pt
      JOIN Payouts p ON p.id = pt.payout_id
      WHERE p.membership_id = ? AND pt.status = 'Confirmed'
    ''', [membershipId]);
    final totalReceived = (receivedRow.first['total'] as int?) ?? 0;

    final settlement = SettlementCalculator.calculate(
      totalConfirmedPaidMinor: totalPaid,
      totalConfirmedPayoutsReceivedMinor: totalReceived,
    );

    // تحديد موعد التسوية = أول دور للعضو أو التاريخ الحالي
    final firstPayoutRows = await _db.raw.query(
      'Payouts',
      where: 'membership_id = ?',
      whereArgs: [membershipId],
      orderBy: 'due_date ASC',
      limit: 1,
    );
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final scheduledSettlementDate = firstPayoutRows.isNotEmpty
        ? (firstPayoutRows.first['due_date'] as int)
        : nowMs;

    final cycleRows = await _db.raw.query(
      'AssociationCycles',
      where: 'id = ?',
      whereArgs: [cycleId],
      limit: 1,
    );
    final perShare = cycleRows.first['contribution_per_share'] as int;
    final intervalDays = cycleRows.first['interval_days'] as int;

    await _db.runInTransaction((txn) async {
      await txn.update(
        'Memberships',
        {'status': isWithdrawal ? 'Withdrawn' : 'Excluded'},
        where: 'id = ?',
        whereArgs: [membershipId],
      );

      await txn.update(
        'Shares',
        {'status': 'RemovedByExclusion'},
        where: "membership_id = ? AND status = 'Active'",
        whereArgs: [membershipId],
      );

      await txn.update(
        'Contributions',
        {'status': 'Cancelled'},
        where: "membership_id = ? AND status = 'Due'",
        whereArgs: [membershipId],
      );

      await txn.update(
        'Payouts',
        {'status': 'Cancelled'},
        where: "membership_id = ? AND status IN ('Scheduled', 'Due')",
        whereArgs: [membershipId],
      );

      // إعادة جدولة الأدوار المستقبلية للبقية إذا كانت هناك قرعة معتمدة
      final approvedDraws = await txn.query(
        'Draws',
        where: "cycle_id = ? AND status = 'Approved'",
        whereArgs: [cycleId],
        limit: 1,
      );
      if (approvedDraws.isNotEmpty) {
        final drawId = approvedDraws.first['id'] as String;
        final drRows = await txn.rawQuery('''
          SELECT dr.*, s.membership_id
          FROM DrawResults dr
          JOIN Shares s ON s.id = dr.share_id
          WHERE dr.draw_id = ?
          ORDER BY dr.position ASC
        ''', [drawId]);

        final scheduleItems = drRows
            .map(
              (r) => DrawTurnScheduleItem(
                shareId: r['share_id'] as String,
                membershipId: r['membership_id'] as String,
                position: r['position'] as int,
                scheduledDateMs: r['scheduled_date'] as int,
                amountMinor: r['amount_minor'] as int,
                isExecuted: r['status'] == 'Paid',
                isCancelled: r['status'] == 'Cancelled',
              ),
            )
            .toList();

        final recalculated = DrawEngine.recalculateFutureAfterExclusion(
          currentSchedule: scheduleItems,
          excludedMembershipId: membershipId,
          contributionPerShareMinor: perShare,
          intervalDays: intervalDays,
        );

        for (final item in recalculated) {
          if (!item.isExecuted) {
            await txn.update(
              'DrawResults',
              {
                'scheduled_date': item.scheduledDateMs,
                'amount_minor': item.amountMinor,
                'status': item.isCancelled ? 'Cancelled' : 'Scheduled',
              },
              where: 'draw_id = ? AND share_id = ?',
              whereArgs: [drawId, item.shareId],
            );
            if (!item.isCancelled) {
              await txn.rawUpdate('''
                UPDATE Payouts
                SET due_date = ?, expected_amount_minor = ?
                WHERE draw_result_id IN (
                  SELECT id FROM DrawResults WHERE draw_id = ? AND share_id = ?
                ) AND status IN ('Scheduled', 'Due')
              ''', [item.scheduledDateMs, item.amountMinor, drawId, item.shareId]);
            }
          }
        }
      }

      // إنشاء سجل التسوية
      await txn.insert('Settlements', {
        'id': IdGenerator.newUuid(),
        'membership_id': membershipId,
        'cycle_id': cycleId,
        'settlement_type': isWithdrawal ? 'Withdrawal' : 'Exclusion',
        'scheduled_date': scheduledSettlementDate,
        'amount_due_minor': settlement.refundableToMemberMinor,
        'amount_paid_minor': 0,
        'amount_returned_minor': 0,
        'status': settlement.requiresReturnFirst ? 'AwaitingReturn' : 'Pending',
        'reason': reason.trim(),
      });

      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'Membership',
        'entity_id': membershipId,
        'action': isWithdrawal ? 'WithdrawMember' : 'ExcludeMember',
        'before_json': jsonEncode({'status': mem['status']}),
        'after_json': jsonEncode({
          'status': isWithdrawal ? 'Withdrawn' : 'Excluded',
          'must_return': settlement.mustReturnBeforeRefundMinor,
          'refundable': settlement.refundableToMemberMinor,
        }),
        'reason': reason.trim(),
        'created_at': nowMs,
      });
    });
  }

  @override
  Future<void> deleteMemberBeforePayment({
    required String membershipId,
    required String actorUserId,
    required String reason,
  }) async {
    final memRows = await _db.raw.query(
      'Memberships',
      where: 'id = ?',
      whereArgs: [membershipId],
      limit: 1,
    );
    if (memRows.isEmpty) return;
    final mem = memRows.first;
    final associationId = mem['association_id'] as String;
    final cycleId = mem['cycle_id'] as String;

    await _assertNotArchivedAndIsManager(
      associationId: associationId,
      actorUserId: actorUserId,
    );

    final paidRow = await _db.raw.rawQuery(
      "SELECT COUNT(*) AS cnt FROM Payments WHERE membership_id = ? AND status = 'Confirmed'",
      [membershipId],
    );
    if (((paidRow.first['cnt'] as int?) ?? 0) > 0) {
      throw const FinancialInvariantFailure(
        'لا يمكن حذف عضو لديه دفعات مسجلة؛ استخدم الإقصاء أو الانسحاب مع التسوية',
      );
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.runInTransaction((txn) async {
      await txn.update(
        'Memberships',
        {'status': 'DeletedBeforePayment'},
        where: 'id = ?',
        whereArgs: [membershipId],
      );
      await txn.update(
        'Shares',
        {'status': 'Cancelled'},
        where: 'membership_id = ?',
        whereArgs: [membershipId],
      );
      await txn.update(
        'Contributions',
        {'status': 'Cancelled'},
        where: 'membership_id = ?',
        whereArgs: [membershipId],
      );
      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'Membership',
        'entity_id': membershipId,
        'action': 'DeleteMemberBeforePayment',
        'before_json': jsonEncode({'status': mem['status']}),
        'after_json': jsonEncode({'status': 'DeletedBeforePayment'}),
        'reason': reason.trim().isEmpty ? 'حذف قبل السداد' : reason.trim(),
        'created_at': nowMs,
      });
    });
  }

  @override
  Future<String> createInvitationCode({
    required String associationId,
    required String actorUserId,
    required int expiresInDays,
  }) async {
    await _assertNotArchivedAndIsManager(
      associationId: associationId,
      actorUserId: actorUserId,
    );
    final code = IdGenerator.newShortCode(prefix: 'INV', length: 6);
    final expiresAt = DateTime.now()
        .add(Duration(days: expiresInDays <= 0 ? 7 : expiresInDays))
        .millisecondsSinceEpoch;

    await _db.raw.insert('Invitations', {
      'id': IdGenerator.newUuid(),
      'association_id': associationId,
      'invitation_code': code,
      'created_by': actorUserId,
      'expires_at': expiresAt,
      'status': 'Active',
    });
    return code;
  }

  @override
  Future<void> submitJoinRequest({
    required String invitationCode,
    required String requesterUserId,
    required int requestedShares,
  }) async {
    if (requestedShares <= 0) {
      throw const ValidationFailure('عدد الأسهم المطلوب يجب أن يكون أكبر من صفر');
    }
    final invRows = await _db.raw.query(
      'Invitations',
      where: "invitation_code = ? AND status = 'Active'",
      whereArgs: [invitationCode.trim().toUpperCase()],
      limit: 1,
    );
    if (invRows.isEmpty) {
      throw const ValidationFailure('رمز الدعوة غير صالح أو منتهي الصلاحية');
    }
    final inv = invRows.first;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if ((inv['expires_at'] as int) < nowMs) {
      throw const ValidationFailure('انتهت صلاحية رمز الدعوة');
    }

    await _db.raw.insert('JoinRequests', {
      'id': IdGenerator.newUuid(),
      'invitation_id': inv['id'],
      'requester_user_id': requesterUserId,
      'association_id': inv['association_id'],
      'requested_shares': requestedShares,
      'status': 'Pending',
      'reviewed_by': null,
      'reviewed_at': null,
      'rejection_reason': null,
    });
  }

  @override
  Future<List<JoinRequestEntity>> getPendingJoinRequests(String associationId) async {
    final rows = await _db.raw.rawQuery('''
      SELECT jr.*, COALESCE(u.full_name, u.username, 'مستخدم') AS requester_name
      FROM JoinRequests jr
      LEFT JOIN Users u ON u.id = jr.requester_user_id
      WHERE jr.association_id = ? AND jr.status = 'Pending'
    ''', [associationId]);

    return rows
        .map(
          (r) => JoinRequestEntity(
            id: r['id'] as String,
            invitationId: r['invitation_id'] as String,
            requesterUserId: r['requester_user_id'] as String,
            requesterName: r['requester_name'] as String,
            associationId: r['association_id'] as String,
            requestedShares: r['requested_shares'] as int,
            status: r['status'] as String,
          ),
        )
        .toList();
  }

  @override
  Future<void> reviewJoinRequest({
    required String requestId,
    required String actorUserId,
    required bool approve,
    String? rejectionReason,
  }) async {
    final reqRows = await _db.raw.query(
      'JoinRequests',
      where: 'id = ?',
      whereArgs: [requestId],
      limit: 1,
    );
    if (reqRows.isEmpty) throw const ValidationFailure('طلب الانضمام غير موجود');
    final req = reqRows.first;
    final associationId = req['association_id'] as String;

    await _assertNotArchivedAndIsManager(
      associationId: associationId,
      actorUserId: actorUserId,
    );

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (!approve) {
      await _db.raw.update(
        'JoinRequests',
        {
          'status': 'Rejected',
          'reviewed_by': actorUserId,
          'reviewed_at': nowMs,
          'rejection_reason': rejectionReason?.trim(),
        },
        where: 'id = ?',
        whereArgs: [requestId],
      );
      return;
    }

    final cycleRows = await _db.raw.query(
      'AssociationCycles',
      where: 'association_id = ?',
      whereArgs: [associationId],
      orderBy: 'cycle_number DESC',
      limit: 1,
    );
    final cycle = cycleRows.first;
    final cycleId = cycle['id'] as String;
    final userRows = await _db.raw.query(
      'Users',
      where: 'id = ?',
      whereArgs: [req['requester_user_id']],
      limit: 1,
    );
    final displayName = userRows.isNotEmpty
        ? (userRows.first['full_name'] as String)
        : 'مشترك جديد';

    await addMemberDirectly(
      associationId: associationId,
      cycleId: cycleId,
      actorUserId: actorUserId,
      displayName: displayName,
      sharesCount: req['requested_shares'] as int,
    );

    await _db.raw.update(
      'JoinRequests',
      {
        'status': 'Approved',
        'reviewed_by': actorUserId,
        'reviewed_at': nowMs,
      },
      where: 'id = ?',
      whereArgs: [requestId],
    );
  }

  @override
  Future<void> transferManagement({
    required String associationId,
    required String currentManagerUserId,
    required String targetMembershipId,
  }) async {
    await _assertNotArchivedAndIsManager(
      associationId: associationId,
      actorUserId: currentManagerUserId,
    );
    final targetRows = await _db.raw.query(
      'Memberships',
      where: "id = ? AND association_id = ? AND status = 'Active'",
      whereArgs: [targetMembershipId, associationId],
      limit: 1,
    );
    if (targetRows.isEmpty) {
      throw const ValidationFailure('العضو المستلم غير نشط أو غير موجود');
    }
    final targetUserId = targetRows.first['user_id'] as String?;
    if (targetUserId == null || targetUserId.isEmpty) {
      throw const ValidationFailure('يجب أن يمتلك العضو المستلم حساباً محلياً مفعلاً لنقل الإدارة');
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.runInTransaction((txn) async {
      await txn.update(
        'Associations',
        {'manager_user_id': targetUserId},
        where: 'id = ?',
        whereArgs: [associationId],
      );
      await txn.update(
        'Memberships',
        {'role': 'Member'},
        where: 'association_id = ? AND user_id = ?',
        whereArgs: [associationId, currentManagerUserId],
      );
      await txn.update(
        'Memberships',
        {'role': 'Manager'},
        where: 'id = ?',
        whereArgs: [targetMembershipId],
      );
      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': targetRows.first['cycle_id'],
        'actor_user_id': currentManagerUserId,
        'entity_type': 'Association',
        'entity_id': associationId,
        'action': 'TransferManagement',
        'before_json': jsonEncode({'manager_user_id': currentManagerUserId}),
        'after_json': jsonEncode({'manager_user_id': targetUserId}),
        'reason': 'نقل إدارة الجمعية بموافقة الطرفين',
        'created_at': nowMs,
      });
    });
  }
}
