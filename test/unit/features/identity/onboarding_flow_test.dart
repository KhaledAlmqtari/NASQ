import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:finance_departments/core/design_system/theme/app_theme.dart';
import 'package:finance_departments/core/localization/translations/app_translations.dart';
import 'package:finance_departments/features/identity/data/services/onboarding_state_service.dart';
import 'package:finance_departments/features/identity/domain/entities/user_account.dart';
import 'package:finance_departments/features/identity/domain/repositories/identity_repository.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';
import 'package:finance_departments/features/identity/presentation/pages/onboarding_page.dart';

class _FakeIdentityRepository implements IdentityRepository {
  @override
  Future<LocalPreferencesEntity> getOrCreatePreferences(String userId) {
    throw UnimplementedError();
  }

  @override
  Future<UserAccount?> getUserById(String userId) async => null;

  @override
  Future<bool> hasAnyLocalAccount() async => false;

  @override
  Future<UserAccount> loginWithPin({
    required String username,
    required String pin,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<UserAccount> registerAccount({
    required String fullName,
    required String username,
    required String pin,
    String? phone,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> updatePreferences({
    required String userId,
    String? language,
    String? themeMode,
    bool? biometricEnabled,
    bool? onboardingCompleted,
  }) async {}
}

class _FakeOnboardingStateService extends OnboardingStateService {
  bool saved = false;

  @override
  Future<bool> hasSeenIntro() async => saved;

  @override
  Future<void> markIntroSeen() async {
    saved = true;
  }
}

void main() {
  setUp(() {
    Get.reset();
    Get.put<IdentityController>(
      IdentityController(repository: _FakeIdentityRepository()),
    );
  });

  tearDown(Get.reset);

  testWidgets(
      'صفحات التعريف الثلاث لـ NASQ — نَسَق تدعم التنقل بالسهم وتتحول إلى ابدأ الآن',
      (tester) async {
    final fakeOnboarding = _FakeOnboardingStateService();

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        translations: AppTranslations(),
        locale: const Locale('ar'),
        home: OnboardingPage(
          fromSettings: true,
          onboardingService: fakeOnboarding,
        ),
      ),
    );

    // الصفحة الأولى
    expect(find.text('جمعيتك، أكثر تنظيماً'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);

    // الانتقال للصفحة الثانية عبر السهم
    await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
    await tester.pumpAndSettle();
    expect(find.text('كل مساهمة في مكانها'), findsOneWidget);

    // الانتقال للصفحة الثالثة
    await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
    await tester.pumpAndSettle();
    expect(find.text('قرعة ومواعيد واضحة'), findsOneWidget);
    expect(find.text('ابدأ الآن'), findsOneWidget);
    expect(find.text('تخطي'), findsNothing);

    // الضغط على ابدأ الآن يحفظ حالة الإكمال
    await tester.tap(find.text('ابدأ الآن'));
    await tester.pumpAndSettle();
    expect(fakeOnboarding.saved, isTrue);
  });
}
