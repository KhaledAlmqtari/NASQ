import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:finance_departments/app/router/routes/app_routes.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/features/identity/data/services/onboarding_state_service.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';

/// نموذج بيانات صفحة تعريف واحدة في Onboarding.
class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.imageAsset,
    required this.titleKey,
    required this.descKey,
    required this.fallbackIcon,
  });

  final String imageAsset;
  final String titleKey;
  final String descKey;
  final IconData fallbackIcon;
}

/// صفحات التعريف الثلاث لتطبيق «NASQ — نَسَق» (Onboarding).
///
/// تدعم:
/// - السحب الأفقي والانتقال الناعم عبر [PageView].
/// - نقاط المؤشر التفاعلية القابلة للنقر للانتقال المباشر.
/// - زر السهم للانتقال، ويتحول في الصفحة الأخيرة إلى زر «ابدأ الآن».
/// - خيار «تخطي» وحفظ حالة الإكمال محلياً بشكل مستقل عن تسجيل الدخول.
/// - اللغتين العربية والإنجليزية (RTL/LTR) والوضعين الفاتح والداكن.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    this.initialRegisterMode = false,
    this.fromSettings = false,
    this.onboardingService,
  });

  final bool initialRegisterMode;
  final bool fromSettings;
  final OnboardingStateService? onboardingService;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      imageAsset: 'assets/images/onboarding_association.png',
      titleKey: 'onboarding_1_title',
      descKey: 'onboarding_1_desc',
      fallbackIcon: Icons.groups_rounded,
    ),
    _OnboardingSlideData(
      imageAsset: 'assets/images/onboarding_payments.png',
      titleKey: 'onboarding_2_title',
      descKey: 'onboarding_2_desc',
      fallbackIcon: Icons.receipt_long_rounded,
    ),
    _OnboardingSlideData(
      imageAsset: 'assets/images/onboarding_draw_schedule.png',
      titleKey: 'onboarding_3_title',
      descKey: 'onboarding_3_desc',
      fallbackIcon: Icons.event_repeat_rounded,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeAndContinue() async {
    final service = widget.onboardingService ?? OnboardingStateService();
    await service.markIntroSeen();
    if (!mounted) return;
    if (widget.fromSettings) {
      Get.back<void>();
      return;
    }
    Get.offNamed(
      AppRoutes.login,
      arguments: widget.initialRegisterMode,
    );
  }

  void _goToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = Theme.of(context).textTheme;
    final identity = Get.find<IdentityController>();
    final isLastPage = _currentIndex == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // شريط علوي: اسم العلامة + اللغة + تخطي
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/images/nasq_logo.png',
                          width: 28,
                          height: 28,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.layers_rounded,
                            size: 24,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'app_name'.tr,
                        style: textTheme.titleSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'language'.tr,
                        onPressed: identity.toggleLanguage,
                        icon: const Icon(Icons.translate_rounded, size: 20),
                      ),
                      if (!isLastPage)
                        TextButton(
                          onPressed: _completeAndContinue,
                          child: Text(
                            'skip'.tr,
                            style: textTheme.labelLarge?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // محتوى الصفحات الثلاث
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentIndex = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        Expanded(
                          flex: 6,
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: semantic.surfaceVariant,
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(color: semantic.border),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              slide.imageAsset,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Center(
                                child: Icon(
                                  slide.fallbackIcon,
                                  size: 88,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          slide.titleKey.tr,
                          style: textTheme.headlineMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          slide.descKey.tr,
                          style: textTheme.bodyLarge?.copyWith(
                            color: semantic.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const Spacer(),
                      ],
                    ),
                  );
                },
              ),
            ),

            // شريط التنقل السفلي: النقاط التفاعلية + السهم / زر ابدأ الآن
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // مؤشرات الصفحات القابلة للنقر
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(_slides.length, (i) {
                      final active = i == _currentIndex;
                      return GestureDetector(
                        onTap: () => _goToPage(i),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            width: active ? 28 : 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: active
                                  ? colorScheme.primary
                                  : colorScheme.secondary.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),

                  // زر السهم أو زر «ابدأ الآن» في الصفحة الأخيرة
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    child: isLastPage
                        ? SizedBox(
                            key: const ValueKey('get_started_btn'),
                            width: 156,
                            height: 52,
                            child: FilledButton.icon(
                              onPressed: _completeAndContinue,
                              icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                              label: Text('get_started'.tr),
                            ),
                          )
                        : Material(
                            key: const ValueKey('next_arrow_btn'),
                            color: colorScheme.primary,
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              onTap: () => _goToPage(_currentIndex + 1),
                              borderRadius: BorderRadius.circular(18),
                              child: SizedBox(
                                width: 56,
                                height: 56,
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  color: colorScheme.onPrimary,
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
