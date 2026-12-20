import 'package:flutter/material.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';

/// غلاف موحد لمكتبة [Showcase] يضيء العنصر المستهدف ويُعتم بقية الشاشة
/// لشرح وظائف التطبيق للمستخدم الجديد بأسلوب بصري هادئ ومتناسق مع الهوية.
///
/// إذا كان [showcaseKey] غير ممرر (`null`)، يتم إرجاع [child] مباشرة دون تغليف.
class AppShowcaseWrapper extends StatelessWidget {
  const AppShowcaseWrapper({
    super.key,
    required this.child,
    this.showcaseKey,
    required this.title,
    required this.description,
    this.targetBorderRadius = const BorderRadius.all(Radius.circular(14)),
  });

  final Widget child;
  final GlobalKey? showcaseKey;
  final String title;
  final String description;
  final BorderRadius targetBorderRadius;

  @override
  Widget build(BuildContext context) {
    final key = showcaseKey;
    if (key == null) return child;

    final colorScheme = context.colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Showcase(
      key: key,
      title: title,
      description: description,
      tooltipBackgroundColor: colorScheme.surface,
      textColor: colorScheme.onSurface,
      titleTextStyle: textTheme.titleMedium?.copyWith(
        color: colorScheme.primary,
        fontWeight: FontWeight.w700,
      ),
      descTextStyle: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface,
      ),
      targetBorderRadius: targetBorderRadius,
      tooltipPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      overlayOpacity: 0.72,
      child: child,
    );
  }
}
