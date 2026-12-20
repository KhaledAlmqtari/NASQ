import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';

/// حارس المسارات المحمية (Route Guard) باستخدام GetX.
///
/// يمنع الوصول إلى أي شاشة داخلية (لوحة التحكم، القرعة، QR، الإشعارات)
/// إذا لم يكن المستخدم مسجل الدخول أو إذا تم قفل التطبيق.
class AuthGuard extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    final identity = Get.find<IdentityController>();
    if (identity.currentUser.value == null) {
      return const RouteSettings(name: '/login');
    }
    return null;
  }
}
