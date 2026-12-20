import 'package:flutter/material.dart';

/// لوحة الألوان المركزية لتطبيق «جمعيتنا».
///
/// جميع الألوان معرّفة هنا فقط ويتم حقنها في [ThemeData] و[ColorScheme]
/// و[AppSemanticColors]؛ يُمنع استخدام قيم ألوان ثابتة داخل الشاشات.
abstract final class AppColors {
  // ---------------------------------------------------------------------------
  // ألوان الوضع الفاتح (Light Mode)
  // ---------------------------------------------------------------------------

  /// اللون الأساسي للعلامة التجارية (أزرق داكن هادئ)
  static const Color lightPrimary = Color(0xFF244A73);

  /// اللون الثانوي المكمل
  static const Color lightSecondary = Color(0xFF527DA8);

  /// خلفية الشاشات العامة في الوضع الفاتح
  static const Color lightBackground = Color(0xFFF7F8FA);

  /// سطح البطاقات والنوافذ في الوضع الفاتح
  static const Color lightSurface = Color(0xFFFFFFFF);

  /// سطح ثانوي خفيف للحقول والعناصر المميزة
  static const Color lightSurfaceVariant = Color(0xFFEEF2F6);

  /// لون النص الأساسي في الوضع الفاتح
  static const Color lightOnSurface = Color(0xFF132030);

  /// لون النص الثانوي في الوضع الفاتح
  static const Color lightTextSecondary = Color(0xFF5C6B7A);

  /// لون الحدود الفاصلة الخفيفة في الوضع الفاتح
  static const Color lightBorder = Color(0xFFE1E7EF);

  // ---------------------------------------------------------------------------
  // ألوان الوضع الداكن (Dark Mode)
  // ---------------------------------------------------------------------------

  /// خلفية الشاشات العامة في الوضع الداكن
  static const Color darkBackground = Color(0xFF111827);

  /// سطح البطاقات والنوافذ في الوضع الداكن
  static const Color darkSurface = Color(0xFF1B2638);

  /// سطح ثانوي في الوضع الداكن
  static const Color darkSurfaceVariant = Color(0xFF243247);

  /// اللون الأساسي في الوضع الداكن (مضبوط التباين)
  static const Color darkPrimary = Color(0xFF8DB5E0);

  /// اللون الثانوي في الوضع الداكن
  static const Color darkSecondary = Color(0xFFA7BCD2);

  /// لون النص الأساسي في الوضع الداكن
  static const Color darkOnSurface = Color(0xFFF1F5F9);

  /// لون النص الثانوي في الوضع الداكن
  static const Color darkTextSecondary = Color(0xFF9FB0C4);

  /// لون الحدود الفاصلة في الوضع الداكن
  static const Color darkBorder = Color(0xFF2B3B52);

  // ---------------------------------------------------------------------------
  // الألوان الدلالية والمساعدة (Semantic & Accent Colors)
  // ---------------------------------------------------------------------------

  /// اللون الذهبي المساعد — يُستخدم باعتدال للتمييز المحدود فقط
  static const Color accentGold = Color(0xFFD5B477);

  /// لون النجاح في الوضع الفاتح والداكن
  static const Color lightSuccess = Color(0xFF249B75);
  static const Color darkSuccess = Color(0xFF34B88D);

  /// لون التحذير / التأخير في الوضع الفاتح والداكن
  static const Color lightWarning = Color(0xFFD99A36);
  static const Color darkWarning = Color(0xFFE6AC4B);

  /// لون الخطأ / العجز في الوضع الفاتح والداكن
  static const Color lightError = Color(0xFFD9534F);
  static const Color darkError = Color(0xFFEB6B67);
}

/// امتداد سمة مخصص للألوان الدلالية غير الموجودة افتراضياً في [ColorScheme].
///
/// يتيح الوصول المركزي لألوان النجاح والتحذير والذهبي المساعد والحدود
/// عبر `Theme.of(context).extension<AppSemanticColors>()`.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.accent,
    required this.border,
    required this.textSecondary,
    required this.surfaceVariant,
  });

  /// لون النجاح (مدفوع / مكتمل / معتمد)
  final Color success;
  final Color onSuccess;

  /// لون التحذير (متأخر / قيد الانتظار)
  final Color warning;
  final Color onWarning;

  /// اللون الذهبي المساعد المحدود الاستخدام
  final Color accent;

  /// لون الحدود الخفيفة للبطاقات
  final Color border;

  /// لون النصوص الفرعية والوصفية
  final Color textSecondary;

  /// لون الخلفية الثانوية الخفيفة
  final Color surfaceVariant;

  /// نسخة الوضع الفاتح
  static const AppSemanticColors light = AppSemanticColors(
    success: AppColors.lightSuccess,
    onSuccess: Colors.white,
    warning: AppColors.lightWarning,
    onWarning: Colors.white,
    accent: AppColors.accentGold,
    border: AppColors.lightBorder,
    textSecondary: AppColors.lightTextSecondary,
    surfaceVariant: AppColors.lightSurfaceVariant,
  );

  /// نسخة الوضع الداكن
  static const AppSemanticColors dark = AppSemanticColors(
    success: AppColors.darkSuccess,
    onSuccess: Color(0xFF0A241B),
    warning: AppColors.darkWarning,
    onWarning: Color(0xFF281A04),
    accent: AppColors.accentGold,
    border: AppColors.darkBorder,
    textSecondary: AppColors.darkTextSecondary,
    surfaceVariant: AppColors.darkSurfaceVariant,
  );

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? accent,
    Color? border,
    Color? textSecondary,
    Color? surfaceVariant,
  }) {
    return AppSemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      accent: accent ?? this.accent,
      border: border ?? this.border,
      textSecondary: textSecondary ?? this.textSecondary,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
    );
  }

  @override
  AppSemanticColors lerp(covariant ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      border: Color.lerp(border, other.border, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
    );
  }
}

/// اختصار مريح للوصول إلى [AppSemanticColors] و[ColorScheme] من سياق البناء.
extension AppThemeContextX on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;

  ColorScheme get colorScheme => Theme.of(this).colorScheme;
}
