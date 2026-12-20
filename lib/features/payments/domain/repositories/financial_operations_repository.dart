import 'package:finance_departments/features/fund/domain/rules/fund_balance_calculator.dart';
import 'package:finance_departments/features/payments/domain/entities/financial_records.dart';

/// عقد مستودع العمليات المالية (التحصيل، الدفعات، التسليمات، الصندوق، التسويات، التدقيق).
abstract interface class FinancialOperationsRepository {
  /// جلب المساهمات المستحقة والمدفوعة للدورة
  Future<List<ContributionItem>> getContributionsForCycle(String cycleId);

  /// توليد التزامات الفترة التالية للأعضاء النشطين
  Future<void> generateNextPeriodContributions({
    required String associationId,
    required String cycleId,
    required String actorUserId,
  });

  /// تسجيل دفعة كاملة وإصدار إيصال وتحديث الصندوق داخل معاملة ذرية
  Future<PaymentRecordItem> recordFullPayment({
    required String contributionId,
    required String actorUserId,
    required int enteredAmountMinor,
    required String paymentMethod,
    String? notes,
  });

  /// جلب الدفعات المسجلة في الدورة
  Future<List<PaymentRecordItem>> getPaymentsForCycle(String cycleId);

  /// عكس أو إلغاء دفعة مع سبب موثق وحركة عكسية في الصندوق
  Future<void> reversePayment({
    required String paymentId,
    required String actorUserId,
    required String reversalType, // ErroneousEntry | Refund
    required String reason,
  });

  /// فحص وتسجيل التأخيرات للالتزامات التي تجاوزت يوم الاستحقاق (11:59:59 م)
  Future<int> evaluateAndRecordDelays(String cycleId);

  /// جلب استحقاقات التسليم للدورة
  Future<List<PayoutItem>> getPayoutsForCycle(String cycleId);

  /// تأكيد تسليم المال الفعلي للمستحق بعد التحقق من كفاية الصندوق
  Future<void> confirmPayout({
    required String payoutId,
    required String actorUserId,
    String? memberNote,
  });

  /// عكس تسليم خاطئ مع الحفاظ على السجل الأصلي
  Future<void> reversePayout({
    required String payoutId,
    required String actorUserId,
    required String reason,
  });

  /// حساب ملخص الصندوق الفعلي والمتوقع والعجز
  Future<FundSummary> getFundSummary(String cycleId);

  /// جلب سجل حركات الصندوق
  Future<List<FundTransactionItem>> getFundTransactions(String cycleId);

  /// جلب التسويات في الدورة
  Future<List<SettlementItem>> getSettlementsForCycle(String cycleId);

  /// تسجيل إعادة مبلغ استلمه عضو مقصى سابقاً
  Future<void> recordSettlementReturn({
    required String settlementId,
    required String actorUserId,
    required int returnedAmountMinor,
  });

  /// صرف مستحقات تسوية عضو بعد توفر الرصيد
  Future<void> disburseSettlementRefund({
    required String settlementId,
    required String actorUserId,
  });

  /// جلب سجل التدقيق غير القابل للتعديل
  Future<List<AuditLogItem>> getAuditLogs(String associationId);
}
