import 'package:finance_departments/features/associations/domain/entities/association_summary.dart';

/// عقد مستودع الجمعيات والدورات (Domain Contract).
abstract interface class AssociationRepository {
  /// جلب جميع الجمعيات التي ينتمي إليها المستخدم أو يديرها
  Future<List<AssociationSummary>> getAssociationsForUser(String userId);

  /// جلب ملخص جمعية محددة للمستخدم الحالي
  Future<AssociationSummary?> getAssociationSummary({
    required String associationId,
    required String userId,
  });

  /// إنشاء جمعية جديدة مع دورتها الأولى وعضوية المدير وأسهمه داخل معاملة ذرية
  Future<AssociationSummary> createAssociation({
    required String name,
    required String managerUserId,
    required String managerDisplayName,
    required int startDateMs,
    required int contributionPerShareMinor,
    required int intervalDays,
    required int maxAllowedDelays,
    required int openingBalanceMinor,
    required int managerSharesCount,
    String currencyCode = 'YER',
  });

  /// إنشاء دورة جديدة من دورة سابقة مع الحفاظ على الدورة القديمة دون تغيير
  Future<void> createNextCycle({
    required String associationId,
    required String actorUserId,
    required int startDateMs,
    required int contributionPerShareMinor,
    required int intervalDays,
    required int maxAllowedDelays,
    required int openingBalanceMinor,
  });

  /// أرشفة الجمعية (تحويلها إلى وضع القراءة فقط)
  Future<void> archiveAssociation({
    required String associationId,
    required String actorUserId,
  });
}
