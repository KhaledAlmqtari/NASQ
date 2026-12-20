import 'package:flutter/material.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';

/// نوع الحالة البصرية للشارة؛ يربط اللون بالأيقونة والنص معاً
/// التزاماً بقاعدة عدم الاعتماد على اللون وحده لتمييز الحالة.
enum AppBadgeTone {
  success,
  warning,
  error,
  info,
  neutral,
}

/// شارة حالة موحدة تعرض أيقونة ونصاً واضحاً مع لون دلالي متوازن.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  /// النص الظاهر داخل الشارة
  final String label;

  /// النغمة الدلالية للحالة
  final AppBadgeTone tone;

  /// أيقونة اختيارية (تُختار أيقونة افتراضية مناسبة عند عدم التمرير)
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final colorScheme = context.colorScheme;

    final (Color fg, IconData defaultIcon) = switch (tone) {
      AppBadgeTone.success => (semantic.success, Icons.check_circle_outline_rounded),
      AppBadgeTone.warning => (semantic.warning, Icons.schedule_rounded),
      AppBadgeTone.error => (colorScheme.error, Icons.error_outline_rounded),
      AppBadgeTone.info => (colorScheme.primary, Icons.info_outline_rounded),
      AppBadgeTone.neutral => (semantic.textSecondary, Icons.circle_outlined),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? defaultIcon, size: 14, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
