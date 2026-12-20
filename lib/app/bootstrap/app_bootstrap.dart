import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:finance_departments/app/config/app_config.dart';
import 'package:finance_departments/app/lifecycle/app_lifecycle_observer.dart';
import 'package:finance_departments/app/router/routes/app_routes.dart';
import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/core/dependency_injection/app_binding.dart';
import 'package:finance_departments/core/design_system/theme/app_theme.dart';
import 'package:finance_departments/core/localization/translations/app_translations.dart';

/// مُقلع التطبيق المركزي (Bootstrap) المسؤول عن تهيئة البنية التحتية
/// وقاعدة البيانات المشفرة ومراقب دورة الحياة وإطلاق واجهة التطبيق.
abstract final class AppBootstrap {
  static final AppLifecycleObserver _lifecycleObserver = AppLifecycleObserver();

  /// تهيئة وتشغيل التطبيق بالكامل
  static Future<void> run() async {
    WidgetsFlutterBinding.ensureInitialized();
    final database = await AppDatabase.openEncrypted();
    _lifecycleObserver.start();
    runApp(JamiyatunaApp(database: database));
  }

  /// تحرير المراقب عند إغلاق التطبيق
  static void shutdown() {
    _lifecycleObserver.dispose();
  }
}

/// التطبيق الجذري المربوط بـ GetX ونظام التصميم والمسارات المركزية.
class JamiyatunaApp extends StatelessWidget {
  const JamiyatunaApp({super.key, required this.database});

  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConfig.appNameAr,
      debugShowCheckedModeBanner: false,
      initialBinding: AppBinding(database: database),
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      translations: AppTranslations(),
      locale: const Locale('ar'),
      fallbackLocale: const Locale('ar'),
      supportedLocales: AppConfig.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: AppRoutes.splash,
      getPages: AppRoutes.pages,
    );
  }
}
