import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:finance_departments/app/router/routes/app_routes.dart';
import 'package:finance_departments/core/design_system/components/app_bottom_nav_bar.dart';
import 'package:finance_departments/features/associations/presentation/controllers/association_workspace_controller.dart';
import 'package:finance_departments/features/associations/presentation/pages/dashboard_page.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';
import 'package:finance_departments/features/membership/presentation/pages/members_page.dart';
import 'package:finance_departments/features/payments/presentation/pages/operations_page.dart';
import 'package:finance_departments/features/reports/presentation/pages/reports_page.dart';

/// الهيكل الرئيسي للتطبيق بعد تسجيل الدخول.
///
/// يضم:
/// - شريط التنقل السفلي المكون من 5 عناصر بالترتيب المعتمد (الرئيسية، الأعضاء، ماسح QR، العمليات، التقارير).
/// - دعم [ShowCaseWidget] لإضاءة العناصر المستهدفة وشرحها للمستخدم الجديد.
class AppShellPage extends StatefulWidget {
  const AppShellPage({super.key});

  @override
  State<AppShellPage> createState() => _AppShellPageState();
}

class _AppShellPageState extends State<AppShellPage> {
  int _selectedIndex = 0;

  final GlobalKey _balanceShowcaseKey = GlobalKey();
  final GlobalKey _qrShowcaseKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    Get.find<AssociationWorkspaceController>().loadWorkspace();
  }

  void _startTour(BuildContext showcaseContext) {
    ShowCaseWidget.of(showcaseContext).startShowCase([
      _balanceShowcaseKey,
      _qrShowcaseKey,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final identityController = Get.find<IdentityController>();

    return ShowCaseWidget(
      onFinish: () => identityController.markOnboardingCompleted(),
      builder: (showcaseContext) {
        // تشغيل الجولة التعريفية تلقائياً للمستخدم الجديد عند أول دخول
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final completed =
              identityController.preferences.value?.onboardingCompleted ?? true;
          if (!completed) {
            identityController.markOnboardingCompleted();
            _startTour(showcaseContext);
          }
        });

        final pages = <int, Widget>{
          0: DashboardPage(
            balanceShowcaseKey: _balanceShowcaseKey,
            onReplayTour: () => _startTour(showcaseContext),
          ),
          1: const MembersPage(),
          3: const OperationsPage(),
          4: const ReportsPage(),
        };

        return Scaffold(
          body: IndexedStack(
            index: switch (_selectedIndex) {
              0 => 0,
              1 => 1,
              3 => 2,
              4 => 3,
              _ => 0,
            },
            children: [
              pages[0]!,
              pages[1]!,
              pages[3]!,
              pages[4]!,
            ],
          ),
          bottomNavigationBar: AppBottomNavBar(
            currentIndex: _selectedIndex,
            onTabSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            onQrPressed: () {
              Get.toNamed(AppRoutes.qrScanner);
            },
            labels: [
              'nav_home'.tr,
              'nav_members'.tr,
              'nav_qr'.tr,
              'nav_operations'.tr,
              'nav_reports'.tr,
            ],
            qrShowcaseKey: _qrShowcaseKey,
            qrShowcaseTitle: 'tour_qr_title'.tr,
            qrShowcaseDescription: 'tour_qr_desc'.tr,
          ),
        );
      },
    );
  }
}
