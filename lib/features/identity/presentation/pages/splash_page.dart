import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:finance_departments/app/router/routes/app_routes.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/features/identity/data/services/onboarding_state_service.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';

/// شاشة البداية المتحركة (Animated Splash Screen) لعلامة «NASQ — نَسَق».
///
/// تعتمد على Flutter Animation APIs المدمجة فقط (دون مكتبات خارجية):
/// 1. خلفية هادئة متوافقة مع الوضعين الفاتح والداكن.
/// 2. دخول ناعم للشعار بتأثير Fade In + Scale Animation.
/// 3. ظهور اسم العلامة التجارية «NASQ — نَسَق» والعبارة التعريفية بتدرج انسيابي.
/// 4. انتقال سلس إلى صفحات التعريف (عند أول تشغيل) أو شاشة تسجيل الدخول.
class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    this.onboardingService,
    this.animationDuration = const Duration(milliseconds: 2200),
  });

  final OnboardingStateService? onboardingService;
  final Duration animationDuration;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );

    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.50, curve: Curves.easeOutCubic),
      ),
    );

    _titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.32, 0.72, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.32, 0.72, curve: Curves.easeOutCubic),
      ),
    );

    _taglineFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.58, 0.92, curve: Curves.easeOut),
    );

    _boot();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    _controller.forward();
    final identity = Get.find<IdentityController>();
    final onboardingService =
        widget.onboardingService ?? OnboardingStateService();

    final results = await Future.wait<Object?>([
      identity.initializeSession(),
      onboardingService.hasSeenIntro(),
      Future<void>.delayed(widget.animationDuration + const Duration(milliseconds: 250)),
    ]);

    if (!mounted) return;
    final hasSeenIntro = results[1] as bool? ?? false;

    if (!hasSeenIntro) {
      Get.offNamed(
        AppRoutes.onboarding,
        arguments: !identity.hasLocalAccount.value,
      );
      return;
    }

    Get.offNamed(
      AppRoutes.login,
      arguments: !identity.hasLocalAccount.value,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FadeTransition(
                  opacity: _logoFade,
                  child: ScaleTransition(
                    scale: _logoScale,
                    child: Container(
                      width: 112,
                      height: 112,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: semantic.border,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.primary.withValues(alpha: 0.08),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/nasq_logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.layers_rounded,
                          size: 52,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FadeTransition(
                  opacity: _titleFade,
                  child: SlideTransition(
                    position: _titleSlide,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      textDirection: TextDirection.ltr,
                      children: [
                        Text(
                          'app_brand_en'.tr,
                          style: textTheme.headlineMedium?.copyWith(
                            color: colorScheme.primary,
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: semantic.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Text(
                          'app_brand_ar'.tr,
                          style: textTheme.headlineMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FadeTransition(
                  opacity: _taglineFade,
                  child: Text(
                    'app_tagline'.tr,
                    style: textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
