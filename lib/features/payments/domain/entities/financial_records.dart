/// عنصر التزام مساهمة دورية للعضو (Domain Entity).
class ContributionItem {
  const ContributionItem({
    required this.id,
    required this.membershipId,
    required this.memberName,
    required this.cycleId,
    required this.periodNumber,
    required this.dueDateMs,
    required this.expectedAmountMinor,
    required this.status,
  });

  final String id;
  final String membershipId;
  final String memberName;
  final String cycleId;
  final int periodNumber;
  final int dueDateMs;
  final int expectedAmountMinor;
  final String status;
}

/// عنصر دفعة مؤكدة وإيصالها (Domain Entity).
class PaymentRecordItem {
  const PaymentRecordItem({
    required this.id,
    required this.membershipId,
    required this.memberName,
    required this.contributionId,
    required this.amountMinor,
    required this.paidAtMs,
    required this.paymentMethod,
    required this.status,
    required this.receiptNumber,
    this.notes,
  });

  final String id;
  final String membershipId;
  final String memberName;
  final String contributionId;
  final int amountMinor;
  final int paidAtMs;
  final String paymentMethod;
  final String status;
  final String receiptNumber;
  final String? notes;
}

/// عنصر استحقاق تسليم (Domain Entity).
class PayoutItem {
  const PayoutItem({
    required this.id,
    required this.membershipId,
    required this.memberName,
    required this.dueDateMs,
    required this.expectedAmountMinor,
    required this.status,
  });

  final String id;
  final String membershipId;
  final String memberName;
  final int dueDateMs;
  final int expectedAmountMinor;
  final String status;
}

/// عنصر حركة صندوق مالية (Domain Entity).
class FundTransactionItem {
  const FundTransactionItem({
    required this.id,
    required this.transactionType,
    required this.direction,
    required this.amountMinor,
    required this.transactionDateMs,
    this.reason,
  });

  final String id;
  final String transactionType;
  final String direction;
  final int amountMinor;
  final int transactionDateMs;
  final String? reason;
}

/// عنصر تسوية عضو منسحب أو مقصى (Domain Entity).
class SettlementItem {
  const SettlementItem({
    required this.id,
    required this.membershipId,
    required this.memberName,
    required this.settlementType,
    required this.scheduledDateMs,
    required this.amountDueMinor,
    required this.amountPaidMinor,
    required this.amountReturnedMinor,
    required this.status,
    required this.reason,
  });

  final String id;
  final String membershipId;
  final String memberName;
  final String settlementType;
  final int scheduledDateMs;
  final int amountDueMinor;
  final int amountPaidMinor;
  final int amountReturnedMinor;
  final String status;
  final String reason;
}

/// عنصر سجل التدقيق (Domain Entity - للقراءة فقط).
class AuditLogItem {
  const AuditLogItem({
    required this.id,
    required this.actorUserId,
    required this.entityType,
    required this.action,
    required this.createdAtMs,
    this.reason,
  });

  final String id;
  final String actorUserId;
  final String entityType;
  final String action;
  final int createdAtMs;
  final String? reason;
}
