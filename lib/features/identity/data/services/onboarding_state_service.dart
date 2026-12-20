import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// خدمة محلية لحفظ حالة إتمام/تخطي صفحات التعريف (Onboarding) على مستوى الجهاز.
///
/// تعمل بشكل مستقل عن حالة تسجيل الدخول؛ حتى عند تسجيل الخروج أو قفل التطبيق
/// لا تُعرض صفحات التعريف مجدداً، مع إمكانية إعادة عرضها من الإعدادات.
class OnboardingStateService {
  OnboardingStateService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _key = 'nasq_onboarding_intro_seen_v1';
  final FlutterSecureStorage _storage;

  /// التحقق مما إذا كان المستخدم قد شاهد أو تخطى صفحات التعريف مسبقاً
  Future<bool> hasSeenIntro() async {
    try {
      final value = await _storage.read(key: _key);
      return value == '1';
    } catch (_) {
      return false;
    }
  }

  /// حفظ إتمام أو تخطي صفحات التعريف محلياً
  Future<void> markIntroSeen() async {
    try {
      await _storage.write(key: _key, value: '1');
    } catch (_) {
      // تجاهل أخطاء التخزين المؤقتة في بيئات الاختبار غير المدعومة
    }
  }
}
