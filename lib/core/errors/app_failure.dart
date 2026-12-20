/// تصنيف الأخطاء المعتمد في طبقة المجال والبيانات لتطبيق «جمعيتنا».
///
/// يمنع ابتلاع الاستثناءات بصمت ويحول أخطاء قاعدة البيانات أو التحقق
/// إلى رسائل واضحة مفهومة للمستخدم دون كشف بيانات حساسة.
sealed class AppFailure implements Exception {
  const AppFailure(this.message, {this.code});

  /// رسالة الخطأ الواضحة
  final String message;

  /// رمز خطأ اختياري للتشخيص
  final String? code;

  @override
  String toString() => 'AppFailure($code): $message';
}

/// خطأ في التحقق من صحة المدخلات
final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {super.code});
}

/// خطأ ناتج عن انتهاك قاعدة مالية أو قيد تناسق
final class FinancialInvariantFailure extends AppFailure {
  const FinancialInvariantFailure(super.message, {super.code});
}

/// خطأ في المصادقة أو قفل المحاولات المتكررة
final class AuthenticationFailure extends AppFailure {
  const AuthenticationFailure(super.message, {super.code, this.lockedUntilMs});

  final int? lockedUntilMs;
}

/// خطأ في الصلاحيات (مثل محاولة مشترك تنفيذ عملية للمدير)
final class PermissionFailure extends AppFailure {
  const PermissionFailure(super.message, {super.code});
}

/// خطأ في قاعدة البيانات أو المعاملة الذرية
final class DatabaseFailure extends AppFailure {
  const DatabaseFailure(super.message, {super.code});
}

/// خطأ في التشفير أو المزامنة عبر QR أو النسخ الاحتياطي
final class SecurityOrSyncFailure extends AppFailure {
  const SecurityOrSyncFailure(super.message, {super.code});
}
