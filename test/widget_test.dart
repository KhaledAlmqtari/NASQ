import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:finance_departments/core/design_system/components/app_bottom_nav_bar.dart';
import 'package:finance_departments/core/design_system/components/app_money_text.dart';
import 'package:finance_departments/core/design_system/theme/app_theme.dart';
import 'package:finance_departments/core/localization/translations/app_translations.dart';

/// اختبارات واجهات نظام التصميم وشريط التنقل السفلي وتنسيق المبالغ.
void main() {
  testWidgets('شريط التنقل السفلي يعرض العناصر الخمسة بالترتيب وزر QR في المنتصف',
      (tester) async {
    var tappedTab = -1;
    var qrPressed = false;

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        translations: AppTranslations(),
        locale: const Locale('ar'),
        home: ShowCaseWidget(
          builder: (_) => Scaffold(
            bottomNavigationBar: AppBottomNavBar(
              currentIndex: 0,
              onTabSelected: (i) => tappedTab = i,
              onQrPressed: () => qrPressed = true,
              labels: const [
                'الرئيسية',
                'الأعضاء',
                'ماسح QR',
                'العمليات',
                'التقارير',
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('الأعضاء'), findsOneWidget);
    expect(find.text('ماسح QR'), findsOneWidget);
    expect(find.text('العمليات'), findsOneWidget);
    expect(find.text('التقارير'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded));
    await tester.pump();
    expect(qrPressed, isTrue);

    await tester.tap(find.text('العمليات'));
    await tester.pump();
    expect(tappedTab, 3);
  });

  testWidgets('مكون AppMoneyText ينسق المبالغ الصحيحة بالريال اليمني دون كسور',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: Center(
            child: AppMoneyText(amountMinor: 245000, currencyCode: 'YER'),
          ),
        ),
      ),
    );

    expect(find.text('245,000 ر.ي'), findsOneWidget);
  });
}
