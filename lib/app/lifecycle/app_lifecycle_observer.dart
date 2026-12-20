import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:finance_departments/app/config/app_config.dart';
import 'package:finance_departments/app/router/routes/app_routes.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';

/// مراقب دورة حياة التطبيق (Lifecycle Observer) لتنفيذ القفل التلقائي الأمني.
///
/// عند ذهاب التطبيق للخلفية لمدة تتجاوز مدة الخمول المحددة في تفضيلات المستخدم،
/// يتم قفل الجلسة تلقائياً وإعادة التوجيه إلى شاشة تسجيل الدخول برمز PIN.
class AppLifecycleObserver with WidgetsBindingObserver {
  DateTime? _pausedAt;

  /// بدء مراقبة حالة التطبيق
  void start() {
    WidgetsBinding.instance.addObserver(this);
  }

  /// إيقاف المراقبة وتحرير الموارد
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _pausedAt ??= DateTime.now();
      return;
    }

    if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      _pausedAt = null;
      if (pausedAt == null) return;

      final identity = Get.find<IdentityController>();
      if (identity.currentUser.value == null) return;

      final autoLockMinutes =
          identity.preferences.value?.autoLockMinutes ??
              AppConfig.defaultAutoLockMinutes;
      final elapsed = DateTime.now().difference(pausedAt);
      if (elapsed.inMinutes >= autoLockMinutes) {
        identity.lockApp();
        Get.offAllNamed(AppRoutes.login);
      }
    }
  }
}
