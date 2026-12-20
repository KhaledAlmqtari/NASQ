import 'dart:convert';
import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/core/utils/id_generator.dart';
import 'package:finance_departments/features/contributions/domain/rules/contribution_calculator.dart';
import 'package:finance_departments/features/fund/domain/rules/fund_balance_calculator.dart';
import 'package:finance_departments/features/payments/domain/entities/financial_records.dart';
import 'package:finance_departments/features/payments/domain/repositories/financial_operations_repository.dart';

/// التنفيذ المحلي لمستودع العمليات المالية في SQLite باستخدام المعاملات الذرية.
class SqliteFinancialOperationsRepository
    implements FinancialOperationsRepository {
  SqliteFinancialOperationsRepository({required AppDatabase database})
      : _db = database;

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
      throw const PermissionFailure('هذه العملية متاحة لمدير الجمعية فقط');
    }
  }

  @override
  Future<List<ContributionItem>> getContributionsForCycle(String cycleId) async {
    final rows = await _db.raw.rawQuery('''
      SELECT c.*, m.display_name
      FROM Contributions c
      JOIN Memberships m ON m.id = c.membership_id
      WHERE c.cycle_id = ?
      ORDER BY c.period_number DESC, m.display_name ASC
    ''', [cycleId]);

    return rows
        .map(
          (r) => ContributionItem(
            id: r['id'] as String,
            membershipId: r['membership_id'] as String,
            memberName: r['display_name'] as String,
            cycleId: r['cycle_id'] as String,
            periodNumber: r['period_number'] as int,
            dueDateMs: r['due_date'] as int,
            expectedAmountMinor: r['expected_amount_minor'] as int,
            status: r['status'] as String,
          ),
        )
        .toList();
  }

  @override
  Future<void> generateNextPeriodContributions({
    required String associationId,
    required String cycleId,
    required String actorUserId,
  }) async {
    await _assertManager(associationId: associationId, actorUserId: actorUserId);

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

    final maxPeriodRow = await _db.raw.rawQuery(
      'SELECT COALESCE(MAX(period_number), 0) AS max_p FROM Contributions WHERE cycle_id = ?',
      [cycleId],
    );
    final nextPeriod = ((maxPeriodRow.first['max_p'] as int?) ?? 0) + 1;
    final dueDateMs = startMs + ((nextPeriod - 1) * intervalMs);

    final activeMembers = await _db.raw.query(
      'Memberships',
      where: "cycle_id = ? AND status = 'Active'",
      whereArgs: [cycleId],
    );

    await _db.runInTransaction((txn) async {
      for (final mem in activeMembers) {
        final memId = mem['id'] as String;
        final sharesRow = await txn.rawQuery(
          "SELECT COUNT(*) AS cnt FROM Shares WHERE membership_id = ? AND status = 'Active'",
          [memId],
        );
        final activeShares = (sharesRow.first['cnt'] as int?) ?? 0;
        if (activeShares <= 0) continue;

        final amount = ContributionCalculator.calculateMemberPeriodicContribution(
          activeShares: activeShares,
          contributionPerShareMinor: perShare,
        );
        await txn.insert('Contributions', {
          'id': IdGenerator.newUuid(),
          'membership_id': memId,
          'cycle_id': cycleId,
          'period_number': nextPeriod,
          'due_date': dueDateMs,
          'expected_amount_minor': amount,
          'status': 'Due',
        });
      }
    });
  }

  @override
  Future<PaymentRecordItem> recordFullPayment({
    required String contributionId,
    required String actorUserId,
    required int enteredAmountMinor,
    required String paymentMethod,
    String? notes,
  }) async {
    final contribRows = await _db.raw.rawQuery('''
      SELECT c.*, m.association_id, m.display_name
      FROM Contributions c
      JOIN Memberships m ON m.id = c.membership_id
      WHERE c.id = ?
      LIMIT 1
    ''', [contributionId]);
    if (contribRows.isEmpty) throw const ValidationFailure('الالتزام غير موجود');
    final contrib = contribRows.first;
    final associationId = contrib['association_id'] as String;

    await _assertManager(associationId: associationId, actorUserId: actorUserId);

    if (contrib['status'] != 'Due') {
      throw const FinancialInvariantFailure('هذا الالتزام مسدد مسبقاً أو ملغى');
    }

    final expectedAmount = contrib['expected_amount_minor'] as int;
    ContributionCalculator.validateFullPaymentOnly(
      expectedAmountMinor: expectedAmount,
      enteredAmountMinor: enteredAmountMinor,
    );

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final dueDateMs = contrib['due_date'] as int;
    final dueEndOfDay = DateTime.fromMillisecondsSinceEpoch(dueDateMs);
    final deadlineMs = DateTime(
      dueEndOfDay.year,
      dueEndOfDay.month,
      dueEndOfDay.day,
      23,
      59,
      59,
    ).millisecondsSinceEpoch;
    final isLate = nowMs > deadlineMs;

    final paymentId = IdGenerator.newUuid();
    final receiptNumber = IdGenerator.newShortCode(prefix: 'RCP', length: 8);
    final cycleId = contrib['cycle_id'] as String;
    final membershipId = contrib['membership_id'] as String;

    await _db.runInTransaction((txn) async {
      await txn.insert('Payments', {
        'id': paymentId,
        'membership_id': membershipId,
        'cycle_id': cycleId,
        'contribution_id': contributionId,
        'amount_minor': enteredAmountMinor,
        'paid_at': nowMs,
        'recorded_at': nowMs,
        'received_by': actorUserId,
        'payment_method': paymentMethod,
        'status': 'Confirmed',
        'receipt_number': receiptNumber,
        'notes': notes?.trim(),
      });

      await txn.update(
        'Contributions',
        {'status': isLate ? 'PaidLate' : 'Paid'},
        where: 'id = ?',
        whereArgs: [contributionId],
      );

      if (isLate) {
        final existingDelay = await txn.query(
          'Delays',
          where: 'contribution_id = ?',
          whereArgs: [contributionId],
          limit: 1,
        );
        if (existingDelay.isNotEmpty) {
          await txn.update(
            'Delays',
            {'status': 'PaidLate', 'paid_late_at': nowMs},
            where: 'contribution_id = ?',
            whereArgs: [contributionId],
          );
        } else {
          await txn.insert('Delays', {
            'id': IdGenerator.newUuid(),
            'membership_id': membershipId,
            'contribution_id': contributionId,
            'due_date': dueDateMs,
            'recorded_at': nowMs,
            'status': 'PaidLate',
            'paid_late_at': nowMs,
          });
        }
      }

      await txn.insert('FundTransactions', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'transaction_type': 'ContributionPayment',
        'direction': 'In',
        'amount_minor': enteredAmountMinor,
        'source_type': 'Payment',
        'source_id': paymentId,
        'transaction_date': nowMs,
        'created_by': actorUserId,
        'reversal_of_id': null,
        'reason': 'سداد مساهمة دورية ($receiptNumber)',
      });

      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'Payment',
        'entity_id': paymentId,
        'action': 'RecordPayment',
        'before_json': null,
        'after_json': jsonEncode({
          'amount_minor': enteredAmountMinor,
          'receipt_number': receiptNumber,
          'is_late': isLate,
        }),
        'reason': notes?.trim() ?? 'تسجيل دفعة كاملة',
        'created_at': nowMs,
      });
    });

    return PaymentRecordItem(
      id: paymentId,
      membershipId: membershipId,
      memberName: contrib['display_name'] as String,
      contributionId: contributionId,
      amountMinor: enteredAmountMinor,
      paidAtMs: nowMs,
      paymentMethod: paymentMethod,
      status: 'Confirmed',
      receiptNumber: receiptNumber,
      notes: notes?.trim(),
    );
  }

  @override
  Future<List<PaymentRecordItem>> getPaymentsForCycle(String cycleId) async {
    final rows = await _db.raw.rawQuery('''
      SELECT p.*, m.display_name
      FROM Payments p
      JOIN Memberships m ON m.id = p.membership_id
      WHERE p.cycle_id = ?
      ORDER BY p.recorded_at DESC
    ''', [cycleId]);

    return rows
        .map(
          (r) => PaymentRecordItem(
            id: r['id'] as String,
            membershipId: r['membership_id'] as String,
            memberName: r['display_name'] as String,
            contributionId: r['contribution_id'] as String,
            amountMinor: r['amount_minor'] as int,
            paidAtMs: r['paid_at'] as int,
            paymentMethod: r['payment_method'] as String,
            status: r['status'] as String,
            receiptNumber: r['receipt_number'] as String,
            notes: r['notes'] as String?,
          ),
        )
        .toList();
  }

  @override
  Future<void> reversePayment({
    required String paymentId,
    required String actorUserId,
    required String reversalType,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw const ValidationFailure('يجب كتابة سبب عكس أو إلغاء الدفعة');
    }

    final payRows = await _db.raw.rawQuery('''
      SELECT p.*, m.association_id
      FROM Payments p
      JOIN Memberships m ON m.id = p.membership_id
      WHERE p.id = ?
      LIMIT 1
    ''', [paymentId]);
    if (payRows.isEmpty) throw const ValidationFailure('الدفعة غير موجودة');
    final pay = payRows.first;
    if (pay['status'] != 'Confirmed') {
      throw const FinancialInvariantFailure('الدفعة ملغاة أو معكوسة مسبقاً');
    }

    final associationId = pay['association_id'] as String;
    final cycleId = pay['cycle_id'] as String;
    await _assertManager(associationId: associationId, actorUserId: actorUserId);

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final amount = pay['amount_minor'] as int;

    await _db.runInTransaction((txn) async {
      await txn.update(
        'Payments',
        {'status': reversalType == 'ErroneousEntry' ? 'Cancelled' : 'Reversed'},
        where: 'id = ?',
        whereArgs: [paymentId],
      );

      await txn.update(
        'Contributions',
        {'status': 'Due'},
        where: 'id = ?',
        whereArgs: [pay['contribution_id']],
      );

      await txn.insert('PaymentReversals', {
        'id': IdGenerator.newUuid(),
        'payment_id': paymentId,
        'amount_minor': amount,
        'reversal_type': reversalType,
        'reason': reason.trim(),
        'reversed_at': nowMs,
        'reversed_by': actorUserId,
      });

      final origFund = await txn.query(
        'FundTransactions',
        where: "source_type = 'Payment' AND source_id = ?",
        whereArgs: [paymentId],
        limit: 1,
      );

      await txn.insert('FundTransactions', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'transaction_type': 'PaymentReversal',
        'direction': 'Out',
        'amount_minor': amount,
        'source_type': 'PaymentReversal',
        'source_id': paymentId,
        'transaction_date': nowMs,
        'created_by': actorUserId,
        'reversal_of_id': origFund.isNotEmpty ? origFund.first['id'] : null,
        'reason': reason.trim(),
      });

      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'Payment',
        'entity_id': paymentId,
        'action': 'ReversePayment',
        'before_json': jsonEncode({'status': 'Confirmed'}),
        'after_json': jsonEncode({'status': reversalType}),
        'reason': reason.trim(),
        'created_at': nowMs,
      });
    });
  }

  @override
  Future<int> evaluateAndRecordDelays(String cycleId) async {
    final dueRows = await _db.raw.query(
      'Contributions',
      where: "cycle_id = ? AND status = 'Due'",
      whereArgs: [cycleId],
    );
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    var recorded = 0;

    await _db.runInTransaction((txn) async {
      for (final c in dueRows) {
        final dueDate = DateTime.fromMillisecondsSinceEpoch(c['due_date'] as int);
        final deadlineMs = DateTime(
          dueDate.year,
          dueDate.month,
          dueDate.day,
          23,
          59,
          59,
        ).millisecondsSinceEpoch;

        if (nowMs > deadlineMs) {
          final existing = await txn.query(
            'Delays',
            where: 'contribution_id = ?',
            whereArgs: [c['id']],
            limit: 1,
          );
          if (existing.isEmpty) {
            await txn.insert('Delays', {
              'id': IdGenerator.newUuid(),
              'membership_id': c['membership_id'],
              'contribution_id': c['id'],
              'due_date': c['due_date'],
              'recorded_at': nowMs,
              'status': 'Open',
              'paid_late_at': null,
            });
            recorded++;
          }
        }
      }
    });

    return recorded;
  }

  @override
  Future<List<PayoutItem>> getPayoutsForCycle(String cycleId) async {
    final rows = await _db.raw.rawQuery('''
      SELECT p.*, m.display_name
      FROM Payouts p
      JOIN Memberships m ON m.id = p.membership_id
      WHERE p.cycle_id = ?
      ORDER BY p.due_date ASC
    ''', [cycleId]);

    return rows
        .map(
          (r) => PayoutItem(
            id: r['id'] as String,
            membershipId: r['membership_id'] as String,
            memberName: r['display_name'] as String,
            dueDateMs: r['due_date'] as int,
            expectedAmountMinor: r['expected_amount_minor'] as int,
            status: r['status'] as String,
          ),
        )
        .toList();
  }

  @override
  Future<void> confirmPayout({
    required String payoutId,
    required String actorUserId,
    String? memberNote,
  }) async {
    final pRows = await _db.raw.rawQuery('''
      SELECT p.*, m.association_id
      FROM Payouts p
      JOIN Memberships m ON m.id = p.membership_id
      WHERE p.id = ?
      LIMIT 1
    ''', [payoutId]);
    if (pRows.isEmpty) throw const ValidationFailure('استحقاق التسليم غير موجود');
    final payout = pRows.first;
    final associationId = payout['association_id'] as String;
    final cycleId = payout['cycle_id'] as String;

    await _assertManager(associationId: associationId, actorUserId: actorUserId);
    if (payout['status'] != 'Scheduled' && payout['status'] != 'Due') {
      throw const FinancialInvariantFailure('تم تسليم هذا الدور مسبقاً أو إلغاؤه');
    }

    final summary = await getFundSummary(cycleId);
    final amount = payout['expected_amount_minor'] as int;
    FundBalanceCalculator.assertSufficientCash(
      actualBalanceMinor: summary.actualBalanceMinor,
      requiredDisbursementMinor: amount,
    );

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final txId = IdGenerator.newUuid();

    await _db.runInTransaction((txn) async {
      await txn.insert('PayoutTransactions', {
        'id': txId,
        'payout_id': payoutId,
        'amount_minor': amount,
        'paid_at': nowMs,
        'recorded_at': nowMs,
        'confirmed_by': actorUserId,
        'member_note': memberNote?.trim(),
        'status': 'Confirmed',
      });

      await txn.update(
        'Payouts',
        {'status': 'Paid'},
        where: 'id = ?',
        whereArgs: [payoutId],
      );

      await txn.update(
        'DrawResults',
        {'status': 'Paid'},
        where: 'id = ?',
        whereArgs: [payout['draw_result_id']],
      );

      await txn.insert('FundTransactions', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'transaction_type': 'PayoutDisbursement',
        'direction': 'Out',
        'amount_minor': amount,
        'source_type': 'PayoutTransaction',
        'source_id': txId,
        'transaction_date': nowMs,
        'created_by': actorUserId,
        'reversal_of_id': null,
        'reason': 'تسليم دور استحقاق فعلي',
      });

      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'Payout',
        'entity_id': payoutId,
        'action': 'ConfirmPayout',
        'before_json': jsonEncode({'status': payout['status']}),
        'after_json': jsonEncode({'status': 'Paid', 'amount_minor': amount}),
        'reason': memberNote?.trim() ?? 'اعتماد تسليم الدور',
        'created_at': nowMs,
      });
    });
  }

  @override
  Future<void> reversePayout({
    required String payoutId,
    required String actorUserId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw const ValidationFailure('يجب كتابة سبب عكس التسليم');
    }

    final pRows = await _db.raw.rawQuery('''
      SELECT p.*, m.association_id
      FROM Payouts p
      JOIN Memberships m ON m.id = p.membership_id
      WHERE p.id = ?
      LIMIT 1
    ''', [payoutId]);
    if (pRows.isEmpty) throw const ValidationFailure('التسليم غير موجود');
    final payout = pRows.first;
    final associationId = payout['association_id'] as String;
    final cycleId = payout['cycle_id'] as String;

    await _assertManager(associationId: associationId, actorUserId: actorUserId);
    if (payout['status'] != 'Paid') {
      throw const FinancialInvariantFailure('لا يمكن عكس تسليم غير مدفوع');
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final amount = payout['expected_amount_minor'] as int;

    await _db.runInTransaction((txn) async {
      await txn.update(
        'Payouts',
        {'status': 'Reversed'},
        where: 'id = ?',
        whereArgs: [payoutId],
      );
      await txn.update(
        'PayoutTransactions',
        {'status': 'Reversed'},
        where: 'payout_id = ?',
        whereArgs: [payoutId],
      );
      await txn.insert('FundTransactions', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'transaction_type': 'PayoutReversal',
        'direction': 'In',
        'amount_minor': amount,
        'source_type': 'Payout',
        'source_id': payoutId,
        'transaction_date': nowMs,
        'created_by': actorUserId,
        'reversal_of_id': null,
        'reason': reason.trim(),
      });
      await txn.insert('AuditLogs', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'actor_user_id': actorUserId,
        'entity_type': 'Payout',
        'entity_id': payoutId,
        'action': 'ReversePayout',
        'before_json': jsonEncode({'status': 'Paid'}),
        'after_json': jsonEncode({'status': 'Reversed'}),
        'reason': reason.trim(),
        'created_at': nowMs,
      });
    });
  }

  @override
  Future<FundSummary> getFundSummary(String cycleId) async {
    final cycleRows = await _db.raw.query(
      'AssociationCycles',
      where: 'id = ?',
      whereArgs: [cycleId],
      limit: 1,
    );
    final opening = cycleRows.isNotEmpty
        ? (cycleRows.first['opening_balance_minor'] as int)
        : 0;

    final inRow = await _db.raw.rawQuery(
      "SELECT COALESCE(SUM(amount_minor), 0) AS total FROM FundTransactions WHERE cycle_id = ? AND direction = 'In' AND transaction_type != 'OpeningBalance'",
      [cycleId],
    );
    final outRow = await _db.raw.rawQuery(
      "SELECT COALESCE(SUM(amount_minor), 0) AS total FROM FundTransactions WHERE cycle_id = ? AND direction = 'Out'",
      [cycleId],
    );
    final dueContribRow = await _db.raw.rawQuery(
      "SELECT COALESCE(SUM(expected_amount_minor), 0) AS total FROM Contributions WHERE cycle_id = ? AND status = 'Due'",
      [cycleId],
    );
    final duePayoutsRow = await _db.raw.rawQuery(
      "SELECT COALESCE(SUM(expected_amount_minor), 0) AS total FROM Payouts WHERE cycle_id = ? AND status IN ('Scheduled', 'Due')",
      [cycleId],
    );
    final pendingSettlementRow = await _db.raw.rawQuery(
      "SELECT COALESCE(SUM(amount_due_minor - amount_paid_minor), 0) AS total FROM Settlements WHERE cycle_id = ? AND status != 'Completed'",
      [cycleId],
    );

    return FundBalanceCalculator.calculate(
      openingBalanceMinor: opening,
      totalConfirmedInMinor: (inRow.first['total'] as int?) ?? 0,
      totalConfirmedOutMinor: (outRow.first['total'] as int?) ?? 0,
      pendingObligationsMinor: (dueContribRow.first['total'] as int?) ?? 0,
      pendingPayoutsMinor: (duePayoutsRow.first['total'] as int?) ?? 0,
      pendingSettlementsMinor: (pendingSettlementRow.first['total'] as int?) ?? 0,
    );
  }

  @override
  Future<List<FundTransactionItem>> getFundTransactions(String cycleId) async {
    final rows = await _db.raw.query(
      'FundTransactions',
      where: 'cycle_id = ?',
      whereArgs: [cycleId],
      orderBy: 'transaction_date DESC',
    );
    return rows
        .map(
          (r) => FundTransactionItem(
            id: r['id'] as String,
            transactionType: r['transaction_type'] as String,
            direction: r['direction'] as String,
            amountMinor: r['amount_minor'] as int,
            transactionDateMs: r['transaction_date'] as int,
            reason: r['reason'] as String?,
          ),
        )
        .toList();
  }

  @override
  Future<List<SettlementItem>> getSettlementsForCycle(String cycleId) async {
    final rows = await _db.raw.rawQuery('''
      SELECT s.*, m.display_name
      FROM Settlements s
      JOIN Memberships m ON m.id = s.membership_id
      WHERE s.cycle_id = ?
      ORDER BY s.scheduled_date ASC
    ''', [cycleId]);

    return rows
        .map(
          (r) => SettlementItem(
            id: r['id'] as String,
            membershipId: r['membership_id'] as String,
            memberName: r['display_name'] as String,
            settlementType: r['settlement_type'] as String,
            scheduledDateMs: r['scheduled_date'] as int,
            amountDueMinor: r['amount_due_minor'] as int,
            amountPaidMinor: r['amount_paid_minor'] as int,
            amountReturnedMinor: r['amount_returned_minor'] as int,
            status: r['status'] as String,
            reason: r['reason'] as String,
          ),
        )
        .toList();
  }

  @override
  Future<void> recordSettlementReturn({
    required String settlementId,
    required String actorUserId,
    required int returnedAmountMinor,
  }) async {
    if (returnedAmountMinor <= 0) {
      throw const ValidationFailure('المبلغ المعاد يجب أن يكون أكبر من صفر');
    }
    final sRows = await _db.raw.rawQuery('''
      SELECT s.*, m.association_id
      FROM Settlements s
      JOIN Memberships m ON m.id = s.membership_id
      WHERE s.id = ?
      LIMIT 1
    ''', [settlementId]);
    if (sRows.isEmpty) throw const ValidationFailure('التسوية غير موجودة');
    final s = sRows.first;
    final associationId = s['association_id'] as String;
    final cycleId = s['cycle_id'] as String;
    await _assertManager(associationId: associationId, actorUserId: actorUserId);

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.runInTransaction((txn) async {
      final newReturned = (s['amount_returned_minor'] as int) + returnedAmountMinor;
      await txn.update(
        'Settlements',
        {
          'amount_returned_minor': newReturned,
          'status': 'Pending',
        },
        where: 'id = ?',
        whereArgs: [settlementId],
      );
      await txn.insert('FundTransactions', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'transaction_type': 'SettlementReturn',
        'direction': 'In',
        'amount_minor': returnedAmountMinor,
        'source_type': 'Settlement',
        'source_id': settlementId,
        'transaction_date': nowMs,
        'created_by': actorUserId,
        'reversal_of_id': null,
        'reason': 'إعادة مبلغ مستلم سابقاً ضمن التسوية',
      });
    });
  }

  @override
  Future<void> disburseSettlementRefund({
    required String settlementId,
    required String actorUserId,
  }) async {
    final sRows = await _db.raw.rawQuery('''
      SELECT s.*, m.association_id
      FROM Settlements s
      JOIN Memberships m ON m.id = s.membership_id
      WHERE s.id = ?
      LIMIT 1
    ''', [settlementId]);
    if (sRows.isEmpty) throw const ValidationFailure('التسوية غير موجودة');
    final s = sRows.first;
    if (s['status'] == 'AwaitingReturn') {
      throw const FinancialInvariantFailure(
        'يجب إعادة المبالغ المستلمة سابقاً قبل استرداد المساهمات',
      );
    }

    final associationId = s['association_id'] as String;
    final cycleId = s['cycle_id'] as String;
    await _assertManager(associationId: associationId, actorUserId: actorUserId);

    final due = (s['amount_due_minor'] as int) - (s['amount_paid_minor'] as int);
    if (due <= 0) {
      await _db.raw.update(
        'Settlements',
        {'status': 'Completed'},
        where: 'id = ?',
        whereArgs: [settlementId],
      );
      return;
    }

    final summary = await getFundSummary(cycleId);
    FundBalanceCalculator.assertSufficientCash(
      actualBalanceMinor: summary.actualBalanceMinor,
      requiredDisbursementMinor: due,
    );

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.runInTransaction((txn) async {
      await txn.update(
        'Settlements',
        {
          'amount_paid_minor': s['amount_due_minor'],
          'status': 'Completed',
        },
        where: 'id = ?',
        whereArgs: [settlementId],
      );
      await txn.update(
        'Memberships',
        {'status': 'Settled'},
        where: 'id = ?',
        whereArgs: [s['membership_id']],
      );
      await txn.insert('FundTransactions', {
        'id': IdGenerator.newUuid(),
        'association_id': associationId,
        'cycle_id': cycleId,
        'transaction_type': 'SettlementRefund',
        'direction': 'Out',
        'amount_minor': due,
        'source_type': 'Settlement',
        'source_id': settlementId,
        'transaction_date': nowMs,
        'created_by': actorUserId,
        'reversal_of_id': null,
        'reason': 'صرف استرداد تسوية للعضو',
      });
    });
  }

  @override
  Future<List<AuditLogItem>> getAuditLogs(String associationId) async {
    final rows = await _db.raw.query(
      'AuditLogs',
      where: 'association_id = ?',
      whereArgs: [associationId],
      orderBy: 'created_at DESC',
      limit: 100,
    );
    return rows
        .map(
          (r) => AuditLogItem(
            id: r['id'] as String,
            actorUserId: r['actor_user_id'] as String,
            entityType: r['entity_type'] as String,
            action: r['action'] as String,
            createdAtMs: r['created_at'] as int,
            reason: r['reason'] as String?,
          ),
        )
        .toList();
  }
}
