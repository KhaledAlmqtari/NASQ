import 'package:get/get.dart';
import 'package:finance_departments/app/router/guards/auth_guard.dart';
import 'package:finance_departments/app/router/routes/app_shell_page.dart';
import 'package:finance_departments/features/draw/presentation/pages/draw_schedule_page.dart';
import 'package:finance_departments/features/identity/presentation/pages/login_page.dart';
import 'package:finance_departments/features/identity/presentation/pages/onboarding_page.dart';
import 'package:finance_departments/features/identity/presentation/pages/splash_page.dart';
import 'package:finance_departments/features/notifications/presentation/pages/notifications_page.dart';
import 'package:finance_departments/features/sync_qr/presentation/pages/qr_scanner_page.dart';

/// مسارات التنقل المركزية لتطبيق «NASQ — نَسَق» (GetX Named Routes).
///
/// يتحكم هذا الملف في جميع مسارات التطبيق ويربط الشاشات المحمية بحارس [AuthGuard].
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String shell = '/shell';
  static const String drawSchedule = '/draw-schedule';
  static const String qrScanner = '/qr-scanner';
  static const String notifications = '/notifications';

  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: splash,
      page: () => const SplashPage(),
    ),
    GetPage(
      name: onboarding,
      page: () {
        final args = Get.arguments;
        if (args is Map<String, dynamic>) {
          return OnboardingPage(
            initialRegisterMode: (args['register'] as bool?) ?? false,
            fromSettings: (args['fromSettings'] as bool?) ?? false,
          );
        }
        return OnboardingPage(
          initialRegisterMode: (args as bool?) ?? false,
        );
      },
    ),
    GetPage(
      name: login,
      page: () => LoginPage(
        initialRegisterMode: (Get.arguments as bool?) ?? false,
      ),
    ),
    GetPage(
      name: shell,
      page: () => const AppShellPage(),
      middlewares: [AuthGuard()],
    ),
    GetPage(
      name: drawSchedule,
      page: () => const DrawSchedulePage(),
      middlewares: [AuthGuard()],
    ),
    GetPage(
      name: qrScanner,
      page: () => const QrScannerPage(),
      middlewares: [AuthGuard()],
    ),
    GetPage(
      name: notifications,
      page: () => const NotificationsPage(),
      middlewares: [AuthGuard()],
    ),
  ];
}
