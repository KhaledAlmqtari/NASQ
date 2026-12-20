import 'package:finance_departments/core/errors/app_failure.dart';

/// نتيجة احتساب تسوية عضو منسحب أو مقصى (Domain Value Object).
class SettlementCalculationResult {
  const SettlementCalculationResult({
    required this.totalPaidByMemberMinor,
    required this.totalReceivedByMemberMinor,
    required this.mustReturnBeforeRefundMinor,
    required this.refundableToMemberMinor,
    required this.requiresReturnFirst,
  });

  /// إجمالي ما دفعه العضو فعلياً
  final int totalPaidByMemberMinor;

  /// إجمالي ما استلمه العضو فعلياً من أدوار سابقة
  final int totalReceivedByMemberMinor;

  /// المبلغ الواجب إعادته للصندوق أولاً إذا كان قد استلم سابقاً
  final int mustReturnBeforeRefundMinor;

  /// المبلغ المستحق استرداده للعضو في موعد أول دور للتسوية
  final int refundableToMemberMinor;

  /// هل يشترط إعادة المبلغ المستلم قبل استكمال الإقصاء/التسوية
  final bool requiresReturnFirst;
}

/// قواعد حساب التسويات عند الإقصاء أو الانسحاب الطوعي (الجزء الثالث عشر).
abstract final class SettlementCalculator {
  /// احتساب مبالغ التسوية المستقلة (المُعاد vs المسترد) دون خلط بينهما
  static SettlementCalculationResult calculate({
    required int totalConfirmedPaidMinor,
    required int totalConfirmedPayoutsReceivedMinor,
  }) {
    if (totalConfirmedPaidMinor < 0 || totalConfirmedPayoutsReceivedMinor < 0) {
      throw const FinancialInvariantFailure('مبالغ التسوية لا يمكن أن تكون سالبة');
    }

    final hasReceived = totalConfirmedPayoutsReceivedMinor > 0;
    return SettlementCalculationResult(
      totalPaidByMemberMinor: totalConfirmedPaidMinor,
      totalReceivedByMemberMinor: totalConfirmedPayoutsReceivedMinor,
      mustReturnBeforeRefundMinor: totalConfirmedPayoutsReceivedMinor,
      refundableToMemberMinor: totalConfirmedPaidMinor,
      requiresReturnFirst: hasReceived,
    );
  }
}
