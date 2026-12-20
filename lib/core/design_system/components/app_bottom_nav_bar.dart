import 'package:flutter/material.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/core/design_system/components/app_showcase_wrapper.dart';

/// شريط التنقل السفلي المعتمد لتطبيق «جمعيتنا» المكوّن من 5 عناصر:
/// 1. الرئيسية
/// 2. الأعضاء
/// 3. ماسح QR (في المنتصف تماماً ومرتفع قليلاً بلون Primary)
/// 4. العمليات
/// 5. التقارير
///
/// صُمم بحيث لا يغطي محتوى الشاشة مع مساحة لمس مريحة لكل عنصر.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onQrPressed,
    required this.labels,
    this.qrShowcaseKey,
    this.qrShowcaseTitle,
    this.qrShowcaseDescription,
  });

  /// الفهرس النشط حالياً (0: الرئيسية، 1: الأعضاء، 3: العمليات، 4: التقارير)
  final int currentIndex;

  /// دالة التبديل بين الأقسام الأربعة
  final ValueChanged<int> onTabSelected;

  /// دالة فتح شاشة ماسح QR الفعلية
  final VoidCallback onQrPressed;

  /// تسميات العناصر الخمسة بالترتيب
  final List<String> labels;

  /// مفتاح الشرح التفاعلي (Showcase) لزر ماسح QR المركزي
  final GlobalKey? qrShowcaseKey;
  final String? qrShowcaseTitle;
  final String? qrShowcaseDescription;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: 76,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // الشريط الأساسي
            Container(
              height: 64,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  top: BorderSide(color: semantic.border, width: 1),
                ),
              ),
              child: Row(
                children: [
                  _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: labels[0],
                    isSelected: currentIndex == 0,
                    onTap: () => onTabSelected(0),
                  ),
                  _NavItem(
                    icon: Icons.group_outlined,
                    activeIcon: Icons.group_rounded,
                    label: labels[1],
                    isSelected: currentIndex == 1,
                    onTap: () => onTabSelected(1),
                  ),
                  // مساحة مخصصة لزر ماسح QR المرتفع في المنتصف
                  const SizedBox(width: 76),
                  _NavItem(
                    icon: Icons.swap_horiz_rounded,
                    activeIcon: Icons.account_balance_wallet_rounded,
                    label: labels[3],
                    isSelected: currentIndex == 3,
                    onTap: () => onTabSelected(3),
                  ),
                  _NavItem(
                    icon: Icons.bar_chart_outlined,
                    activeIcon: Icons.bar_chart_rounded,
                    label: labels[4],
                    isSelected: currentIndex == 4,
                    onTap: () => onTabSelected(4),
                  ),
                ],
              ),
            ),

            // زر ماسح QR المركزي المرتفع قليلاً عن مستوى بقية الأزرار
            Positioned(
              top: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppShowcaseWrapper(
                    showcaseKey: qrShowcaseKey,
                    title: qrShowcaseTitle ?? labels[2],
                    description: qrShowcaseDescription ?? '',
                    child: Material(
                      color: colorScheme.primary,
                      elevation: 3,
                      shadowColor: colorScheme.primary.withValues(alpha: 0.32),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: colorScheme.surface,
                          width: 3,
                        ),
                      ),
                      child: InkWell(
                        onTap: onQrPressed,
                        borderRadius: BorderRadius.circular(18),
                        child: SizedBox(
                          width: 56,
                          height: 56,
                          child: Icon(
                            Icons.qr_code_scanner_rounded,
                            color: colorScheme.onPrimary,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    labels[2],
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final color = isSelected ? colorScheme.primary : semantic.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                color: color,
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
