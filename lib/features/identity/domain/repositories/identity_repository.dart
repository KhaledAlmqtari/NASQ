import 'package:finance_departments/features/identity/domain/entities/user_account.dart';

/// عقد مستودع الهوية والمصادقة وتفضيلات الجهاز المحلية (Domain Contract).
abstract interface class IdentityRepository {
  /// التحقق من وجود حساب محلي مسجل مسبقاً
  Future<bool> hasAnyLocalAccount();

  /// إنشاء حساب محلي جديد برمز PIN مكوّن من 4 أرقام
  Future<UserAccount> registerAccount({
    required String fullName,
    required String username,
    required String pin,
    String? phone,
  });

  /// تسجيل الدخول باسم المستخدم ورمز PIN مع حماية ضد المحاولات المتكررة
  Future<UserAccount> loginWithPin({
    required String username,
    required String pin,
  });

  /// جلب المستخدم الحالي إن وجد
  Future<UserAccount?> getUserById(String userId);

  /// جلب تفضيلات الجهاز المحلية للمستخدم
  Future<LocalPreferencesEntity> getOrCreatePreferences(String userId);

  /// تحديث اللغة أو المظهر أو إتمام الجولة التعريفية (Showcase)
  Future<void> updatePreferences({
    required String userId,
    String? language,
    String? themeMode,
    bool? biometricEnabled,
    bool? onboardingCompleted,
  });
}
