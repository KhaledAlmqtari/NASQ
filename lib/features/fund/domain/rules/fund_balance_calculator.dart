import 'package:finance_departments/core/errors/app_failure.dart';

/// ملخص حالة الصندوق المالي (الرصيد الفعلي منفصل تماماً عن الرصيد المتوقع).
class FundSummary {
  const FundSummary({
    required this.openingBalanceMinor,
    required this.totalConfirmedInMinor,
    required this.totalConfirmedOutMinor,
    required this.actualBalanceMinor,
    required this.pendingObligationsMinor,
    required this.pendingPayoutsMinor,
    required this.pendingSettlementsMinor,
    required this.expectedBalanceMinor,
    required this.deficitMinor,
  });

  final int openingBalanceMinor;
  final int totalConfirmedInMinor;
  final int totalConfirmedOutMinor;

  /// الرصيد الفعلي = الافتتاحي + المقبوضات الفعلية - المصروفات الفعلية
  final int actualBalanceMinor;

  /// الالتزامات غير المدفوعة بعد
  final int pendingObligationsMinor;

  /// التسليمات المستحقة غير المدفوعة
  final int pendingPayoutsMinor;

  /// التسويات المستحقة غير المدفوعة
  final int pendingSettlementsMinor;

  /// الرصيد المتوقع (تقديري منفصل لا يُعد نقداً فعلياً)
  final int expectedBalanceMinor;

  /// العجز الفعلي إن كان النقد المتوفر أقل من الاستحقاقات المستحقة حالياً
  final int deficitMinor;
}

/// قواعد حسابات الصندوق المالي والتحقق من كفاية الرصيد قبل أي صرف.
abstract final class FundBalanceCalculator {
  /// حساب ملخص الصندوق الفعلي والمتوقع بدقة الأعداد الصحيحة
  static FundSummary calculate({
    required int openingBalanceMinor,
    required int totalConfirmedInMinor,
    required int totalConfirmedOutMinor,
    required int pendingObligationsMinor,
    required int pendingPayoutsMinor,
    required int pendingSettlementsMinor,
  }) {
    if (openingBalanceMinor < 0 ||
        totalConfirmedInMinor < 0 ||
        totalConfirmedOutMinor < 0) {
      throw const FinancialInvariantFailure('قيم حركات الصندوق لا يمكن أن تكون سالبة');
    }

    final actualBalance =
        openingBalanceMinor + totalConfirmedInMinor - totalConfirmedOutMinor;

    final immediateLiabilities = pendingPayoutsMinor + pendingSettlementsMinor;
    final deficit =
        immediateLiabilities > actualBalance ? immediateLiabilities - actualBalance : 0;

    final expectedBalance =
        actualBalance + pendingObligationsMinor - immediateLiabilities;

    return FundSummary(
      openingBalanceMinor: openingBalanceMinor,
      totalConfirmedInMinor: totalConfirmedInMinor,
      totalConfirmedOutMinor: totalConfirmedOutMinor,
      actualBalanceMinor: actualBalance,
      pendingObligationsMinor: pendingObligationsMinor,
      pendingPayoutsMinor: pendingPayoutsMinor,
      pendingSettlementsMinor: pendingSettlementsMinor,
      expectedBalanceMinor: expectedBalance,
      deficitMinor: deficit,
    );
  }

  /// التحقق من كفاية الرصيد الفعلي قبل تنفيذ أي تسليم أو استرداد تسوية
  static void assertSufficientCash({
    required int actualBalanceMinor,
    required int requiredDisbursementMinor,
  }) {
    if (requiredDisbursementMinor <= 0) {
      throw const FinancialInvariantFailure('مبلغ الصرف يجب أن يكون أكبر من صفر');
    }
    if (actualBalanceMinor < requiredDisbursementMinor) {
      throw const FinancialInvariantFailure(
        'رصيد الصندوق الفعلي غير كافٍ لتنفيذ الصرف؛ يبقى الاستحقاق غير مدفوع ويُسجل العجز',
        code: 'INSUFFICIENT_FUND_BALANCE',
      );
    }
  }
}
