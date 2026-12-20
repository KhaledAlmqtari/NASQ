/// كيان عرض بيانات العضو داخل الجمعية والدورة (Domain Entity).
class MemberOverview {
  const MemberOverview({
    required this.membershipId,
    required this.associationId,
    required this.cycleId,
    required this.displayName,
    required this.status,
    required this.role,
    required this.joinedAtMs,
    required this.activeSharesCount,
    required this.totalPaidMinor,
    required this.totalDueMinor,
    required this.delaysCount,
    this.userId,
    this.phone,
  });

  final String membershipId;
  final String associationId;
  final String cycleId;
  final String? userId;
  final String displayName;
  final String? phone;
  final String status;
  final String role;
  final int joinedAtMs;
  final int activeSharesCount;
  final int totalPaidMinor;
  final int totalDueMinor;
  final int delaysCount;

  bool get isManager => role == 'Manager';
  bool get isActive => status == 'Active';
}

/// كيان طلب الانضمام عبر رمز الدعوة.
class JoinRequestEntity {
  const JoinRequestEntity({
    required this.id,
    required this.invitationId,
    required this.requesterUserId,
    required this.requesterName,
    required this.associationId,
    required this.requestedShares,
    required this.status,
  });

  final String id;
  final String invitationId;
  final String requesterUserId;
  final String requesterName;
  final String associationId;
  final int requestedShares;
  final String status;
}
