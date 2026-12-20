/// ملخص الجمعية والدورة النشطة للعرض في لوحة التحكم وقائمة الجمعيات (Domain Entity).
class AssociationSummary {
  const AssociationSummary({
    required this.associationId,
    required this.name,
    required this.associationCode,
    required this.currencyCode,
    required this.managerUserId,
    required this.status,
    required this.activeCycleId,
    required this.cycleNumber,
    required this.startDateMs,
    required this.contributionPerShareMinor,
    required this.intervalDays,
    required this.maxAllowedDelays,
    required this.openingBalanceMinor,
    required this.activeMembersCount,
    required this.activeSharesCount,
    required this.actualFundBalanceMinor,
    required this.totalCollectedMinor,
    required this.totalDueMinor,
    required this.isCurrentUserManager,
    this.nextPayoutDateMs,
    this.nextPayoutMemberName,
    this.mySharesCount = 0,
    this.myDueMinor = 0,
    this.myPaidMinor = 0,
    this.myNextPayoutDateMs,
  });

  final String associationId;
  final String name;
  final String associationCode;
  final String currencyCode;
  final String managerUserId;
  final String status;
  final String activeCycleId;
  final int cycleNumber;
  final int startDateMs;
  final int contributionPerShareMinor;
  final int intervalDays;
  final int maxAllowedDelays;
  final int openingBalanceMinor;
  final int activeMembersCount;
  final int activeSharesCount;
  final int actualFundBalanceMinor;
  final int totalCollectedMinor;
  final int totalDueMinor;
  final bool isCurrentUserManager;
  final int? nextPayoutDateMs;
  final String? nextPayoutMemberName;
  final int mySharesCount;
  final int myDueMinor;
  final int myPaidMinor;
  final int? myNextPayoutDateMs;

  bool get isArchived => status == 'Archived';
}
