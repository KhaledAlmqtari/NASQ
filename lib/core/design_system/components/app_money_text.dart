import 'package:flutter/material.dart';
import 'package:finance_departments/core/design_system/typography/app_typography.dart';

/// مكون مخصص لعرض المبالغ المالية المخزنة كوحدات نقدية صغرى (`int`)
/// بتنسيق مقروء وأرقام متساوية العرض (`tabularFigures`) دون استخدام `double`.
class AppMoneyText extends StatelessWidget {
  const AppMoneyText({
    super.key,
    required this.amountMinor,
    required this.currencyCode,
    this.style,
    this.prefix = '',
    this.maxLines = 1,
  });

  /// المبلغ بالوحدات النقدية الصغرى (عدد صحيح)
  final int amountMinor;

  /// رمز العملة (مثل YER)
  final String currencyCode;

  /// نمط النص الاختياري
  final TextStyle? style;

  /// بادئة اختيارية مثل + أو -
  final String prefix;

  final int maxLines;

  /// تنسيق العدد الصحيح بفواصل الآلاف دون عمليات عشرية
  static String formatMinorAmount(int amountMinor, String currencyCode) {
    final isNegative = amountMinor < 0;
    final absDigits = amountMinor.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < absDigits.length; i++) {
      final remaining = absDigits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(absDigits[i]);
    }
    final formatted = isNegative ? '-${buffer.toString()}' : buffer.toString();
    final label = currencyCode == 'YER' ? 'ر.ي' : currencyCode;
    return '$formatted $label';
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? Theme.of(context).textTheme.titleMedium;
    return Text(
      '$prefix${formatMinorAmount(amountMinor, currencyCode)}',
      style: baseStyle?.copyWith(fontFeatures: AppTypography.tabularNumbers),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
