import 'package:flutter/material.dart';

/// الإعدادات المركزية الثابتة لتطبيق «NASQ — نَسَق».
///
/// تجمع ثوابت التشغيل والأمان والعملة الافتراضية واللغات المعتمدة
/// في مكان واحد لتجنب تكرار القيم الثابتة داخل الشاشات والخدمات.
abstract final class AppConfig {
  static const String appNameAr = 'NASQ — نَسَق';
  static const String appNameEn = 'NASQ — نَسَق';

  /// العملة الأساسية المعتمدة في الإصدار الأول (الريال اليمني)
  static const String defaultCurrencyCode = 'YER';

  /// طول رمز الدخول الشخصي (4 أرقام وفق الملحق التنفيذي للواجهات)
  static const int pinLength = 4;

  /// الحد الأقصى لمحاولات الدخول الفاشلة قبل القفل المؤقت
  static const int maxFailedLoginAttempts = 5;

  /// مدة القفل التلقائي الافتراضية عند الخمول (بالدقائق)
  static const int defaultAutoLockMinutes = 5;

  /// مدة صلاحية رمز التحديث QR الافتراضية (بالساعات)
  static const int defaultQrValidityHours = 48;

  /// اللغات المدعومة فقط في الإصدار الأول
  static const List<Locale> supportedLocales = [
    Locale('ar'),
    Locale('en'),
  ];
}
