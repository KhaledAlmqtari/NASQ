import 'package:finance_departments/app/bootstrap/app_bootstrap.dart';

/// نقطة الدخول الرئيسية لتطبيق «جمعيتنا».
///
/// تفوّض التشغيل إلى [AppBootstrap] لإبقاء ملف الدخول نظيفاً ومركزياً.
Future<void> main() async {
  await AppBootstrap.run();
}
