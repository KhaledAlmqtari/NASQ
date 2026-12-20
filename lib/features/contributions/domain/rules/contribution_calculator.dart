import 'package:finance_departments/core/errors/app_failure.dart';

/// قواعد حساب المساهمات الدورية والتحقق من الدفع الكامل (Domain Layer - نقي).
///
/// يلتزم بقاعدة:
/// - مساهمة العضو = عدد الأسهم النشطة × المساهمة الدورية للسهم الواحد.
/// - يُمنع الدفع الجزئي أو الزيادة غير المبررة منعاً باتاً.
/// - تُستخدم أعداد صحيحة فقط (وحدات نقدية صغرى).
abstract final class ContributionCalculator {
  /// حساب المساهمة الدورية لعضو بناءً على عدد أسهمه النشطة
  static int calculateMemberPeriodicContribution({
    required int activeShares,
    required int contributionPerShareMinor,
  }) {
    if (activeShares < 0) {
      throw const FinancialInvariantFailure('عدد الأسهم لا يمكن أن يكون سالباً');
    }
    if (contributionPerShareMinor <= 0) {
      throw const FinancialInvariantFailure('مساهمة السهم الواحد يجب أن تكون أكبر من صفر');
    }
    return activeShares * contributionPerShareMinor;
  }

  /// حساب الالتزامات السابقة المستقلة لعضو منضم متأخراً بعد انقضاء عدة دورات.
  ///
  /// مثال: انضمام بعد 4 دورات بـ 3 أسهم -> 4 التزامات مستقلة قيمة كل منها (3 × مساهمة السهم).
  static List<int> calculateLateJoinerPastObligations({
    required int activeShares,
    required int contributionPerShareMinor,
    required int elapsedPeriods,
  }) {
    if (activeShares <= 0) {
      throw const FinancialInvariantFailure('يجب أن يمتلك العضو سهماً واحداً على الأقل');
    }
    if (elapsedPeriods < 0) {
      throw const FinancialInvariantFailure('عدد الدورات المنقضية غير صالح');
    }
    final perPeriod = calculateMemberPeriodicContribution(
      activeShares: activeShares,
      contributionPerShareMinor: contributionPerShareMinor,
    );
    return List<int>.filled(elapsedPeriods, perPeriod, growable: false);
  }

  /// التحقق الإلزامي من قاعدة الدفع الكامل فقط (رفض الجزئي والزيادة غير المبررة)
  static void validateFullPaymentOnly({
    required int expectedAmountMinor,
    required int enteredAmountMinor,
  }) {
    if (expectedAmountMinor <= 0) {
      throw const FinancialInvariantFailure('المبلغ المستحق غير صالح');
    }
    if (enteredAmountMinor <= 0) {
      throw const ValidationFailure('يجب إدخال مبلغ أكبر من صفر');
    }
    if (enteredAmountMinor < expectedAmountMinor) {
      throw const FinancialInvariantFailure(
        'لا يُسمح بالدفع الجزئي؛ يجب سداد كامل المبلغ المستحق للدورة',
        code: 'PARTIAL_PAYMENT_FORBIDDEN',
      );
    }
    if (enteredAmountMinor > expectedAmountMinor) {
      throw const FinancialInvariantFailure(
        'المبلغ المدخل يتجاوز المستحق للدورة دون التزام موثق',
        code: 'EXCESS_PAYMENT_FORBIDDEN',
      );
    }
  }
}
