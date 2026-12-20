import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/features/fund/domain/rules/fund_balance_calculator.dart';

/// نتيجة فحص أهلية الدورة للانتقال إلى حالة «مكتملة» (Completed).
class CycleCompletionCheckResult {
  const CycleCompletionCheckResult({
    required this.canComplete,
    required this.pendingContributionsCount,
    required this.pendingPayoutsCount,
    required this.pendingSettlementsCount,
    required this.fundDeficitMinor,
  });

  final bool canComplete;
  final int pendingContributionsCount;
  final int pendingPayoutsCount;
  final int pendingSettlementsCount;
  final int fundDeficitMinor;
}

/// منسق التحقق من شروط اكتمال الدورة (Cross-Feature Workflow — القسم 5.3).
///
/// لا تنتقل الجمعية/الدورة إلى مكتملة إلا بعد:
/// - تنفيذ جميع الاستلامات أو تسويتها.
/// - تسديد الالتزامات المستحقة.
/// - معالجة جميع التسويات.
/// - عدم وجود عجز في الصندوق.
class CycleCompletionWorkflow {
  CycleCompletionWorkflow({required AppDatabase database}) : _db = database;

  final AppDatabase _db;

  /// فحص شروط الاكتمال لدورة محددة
  Future<CycleCompletionCheckResult> checkEligibility(String cycleId) async {
    final dueContribRow = await _db.raw.rawQuery(
      "SELECT COUNT(*) AS cnt FROM Contributions WHERE cycle_id = ? AND status = 'Due'",
      [cycleId],
    );
    final pendingPayoutRow = await _db.raw.rawQuery(
      "SELECT COUNT(*) AS cnt FROM Payouts WHERE cycle_id = ? AND status IN ('Scheduled', 'Due')",
      [cycleId],
    );
    final pendingSettlementRow = await _db.raw.rawQuery(
      "SELECT COUNT(*) AS cnt FROM Settlements WHERE cycle_id = ? AND status != 'Completed'",
      [cycleId],
    );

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

    final fundSummary = FundBalanceCalculator.calculate(
      openingBalanceMinor: opening,
      totalConfirmedInMinor: (inRow.first['total'] as int?) ?? 0,
      totalConfirmedOutMinor: (outRow.first['total'] as int?) ?? 0,
      pendingObligationsMinor: 0,
      pendingPayoutsMinor: 0,
      pendingSettlementsMinor: 0,
    );

    final dueContribs = (dueContribRow.first['cnt'] as int?) ?? 0;
    final pendingPayouts = (pendingPayoutRow.first['cnt'] as int?) ?? 0;
    final pendingSettlements = (pendingSettlementRow.first['cnt'] as int?) ?? 0;

    final canComplete = dueContribs == 0 &&
        pendingPayouts == 0 &&
        pendingSettlements == 0 &&
        fundSummary.deficitMinor == 0;

    return CycleCompletionCheckResult(
      canComplete: canComplete,
      pendingContributionsCount: dueContribs,
      pendingPayoutsCount: pendingPayouts,
      pendingSettlementsCount: pendingSettlements,
      fundDeficitMinor: fundSummary.deficitMinor,
    );
  }

  /// إغلاق الدورة وتحويل حالتها إلى Completed داخل معاملة ذرية بعد التحقق
  Future<void> completeCycleIfEligible({
    required String associationId,
    required String cycleId,
  }) async {
    final check = await checkEligibility(cycleId);
    if (!check.canComplete) {
      throw const FinancialInvariantFailure(
        'لا يمكن إكمال الدورة قبل حسم جميع الالتزامات والتسليمات والتسويات',
      );
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.runInTransaction((txn) async {
      await txn.update(
        'AssociationCycles',
        {'status': 'Completed', 'completed_at': nowMs},
        where: 'id = ?',
        whereArgs: [cycleId],
      );
      await txn.update(
        'Associations',
        {'status': 'Completed'},
        where: 'id = ?',
        whereArgs: [associationId],
      );
    });
  }
}
