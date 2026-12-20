import 'package:flutter/material.dart';

/// نظام الخطوط الموحد لتطبيق «جمعيتنا».
///
/// يراعي وضوح النصوص العربية والإنجليزية مع استخدام أرقام متساوية العرض
/// (`tabularFigures`) لعرض المبالغ المالية والتواريخ دون اهتزاز بصري.
abstract final class AppTypography {
  /// ميزة الأرقام المتساوية العرض لعرض المبالغ المالية بوضوح
  static const List<FontFeature> tabularNumbers = [FontFeature.tabularFigures()];

  /// بناء [TextTheme] متناسق بناءً على لون النص الأساسي والثانوي.
  static TextTheme buildTextTheme({
    required Color primaryTextColor,
    required Color secondaryTextColor,
  }) {
    return TextTheme(
      // الأرقام المالية الكبيرة في لوحة التحكم
      displaySmall: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: primaryTextColor,
        fontFeatures: tabularNumbers,
      ),
      // عناوين الشاشات الرئيسية
      headlineMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: primaryTextColor,
      ),
      // عناوين الأقسام والبطاقات البارزة
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.35,
        color: primaryTextColor,
      ),
      // عناوين البطاقات الفرعية وعناصر القوائم
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: primaryTextColor,
      ),
      // العناوين الصغيرة والتسميات
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: primaryTextColor,
      ),
      // النصوص الأساسية
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: primaryTextColor,
      ),
      // النصوص الثانوية وتفاصيل العمليات
      bodyMedium: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: secondaryTextColor,
      ),
      // نصوص الملاحظات والتواريخ والشارات
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: secondaryTextColor,
      ),
      // نصوص الأزرار والتبويبات
      labelLarge: TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: primaryTextColor,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: secondaryTextColor,
      ),
    );
  }
}
