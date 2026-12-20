import 'package:finance_departments/features/membership/domain/entities/member_overview.dart';

/// عقد مستودع الأعضاء والعضويات والأسهم وطلبات الانضمام ونقل الإدارة (Domain Contract).
abstract interface class MembershipRepository {
  /// جلب قائمة الأعضاء في دورة محددة
  Future<List<MemberOverview>> getMembersForCycle(String cycleId);

  /// إضافة عضو مباشرة من قبل المدير مع عدد أسهمه واحتساب أي التزامات سابقة
  Future<void> addMemberDirectly({
    required String associationId,
    required String cycleId,
    required String actorUserId,
    required String displayName,
    required int sharesCount,
    String? phone,
    int elapsedPeriods = 0,
  });

  /// تعديل عدد أسهم عضو قبل أول تسليم فعلي
  Future<void> adjustSharesBeforeFirstPayout({
    required String membershipId,
    required String actorUserId,
    required int newSharesCount,
  });

  /// إقصاء أو انسحاب عضو مع احتساب التسوية وإعادة جدولة المستقبل فقط
  Future<void> excludeOrWithdrawMember({
    required String membershipId,
    required String actorUserId,
    required bool isWithdrawal,
    required String reason,
  });

  /// حذف عضو لم يدفع ولم يستلم بعد
  Future<void> deleteMemberBeforePayment({
    required String membershipId,
    required String actorUserId,
    required String reason,
  });

  /// إنشاء رمز دعوة للانضمام
  Future<String> createInvitationCode({
    required String associationId,
    required String actorUserId,
    required int expiresInDays,
  });

  /// تقديم طلب انضمام باستخدام رمز دعوة
  Future<void> submitJoinRequest({
    required String invitationCode,
    required String requesterUserId,
    required int requestedShares,
  });

  /// جلب طلبات الانضمام المعلقة للجمعية
  Future<List<JoinRequestEntity>> getPendingJoinRequests(String associationId);

  /// قبول أو رفض طلب انضمام
  Future<void> reviewJoinRequest({
    required String requestId,
    required String actorUserId,
    required bool approve,
    String? rejectionReason,
  });

  /// نقل إدارة الجمعية لعضو نشط آخر بموافقة الطرفين
  Future<void> transferManagement({
    required String associationId,
    required String currentManagerUserId,
    required String targetMembershipId,
  });
}
