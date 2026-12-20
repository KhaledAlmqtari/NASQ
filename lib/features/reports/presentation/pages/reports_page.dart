import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/core/design_system/components/app_money_text.dart';
import 'package:finance_departments/core/design_system/components/app_state_view.dart';
import 'package:finance_departments/features/associations/presentation/controllers/association_workspace_controller.dart';
import 'package:finance_departments/features/backup_restore/presentation/widgets/backup_restore_dialog.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';

/// شاشة مركز التقارير والنسخ الاحتياطي المشفر وسجل التدقيق والإعدادات.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  void _showBackupDialog(BuildContext context) {
    final passCtrl = TextEditingController();
    Get.dialog<void>(
      AlertDialog(
        title: Text('create_backup'.tr),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'كلمة مرور النسخة الاحتياطية (6 أحرف فأكثر)',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: Text('cancel'.tr)),
          FilledButton(
            onPressed: () async {
              final ws = Get.find<AssociationWorkspaceController>();
              final file = await ws.createEncryptedBackup(passCtrl.text);
              if (file != null) {
                Get.back<void>();
                Get.snackbar(
                  'backup_title'.tr,
                  'تم إنشاء النسخة المشفرة: ${file.path}',
                  snackPosition: SnackPosition.BOTTOM,
                );
              }
            },
            child: Text('confirm'.tr),
          ),
        ],
      ),
    );
  }

  Future<void> _generateQr(BuildContext context) async {
    final ws = Get.find<AssociationWorkspaceController>();
    final pkg = await ws.generateQrUpdate();
    if (pkg == null || !context.mounted) return;
    Get.dialog<void>(
      AlertDialog(
        title: Text('qr_generate'.tr),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(10),
              child: QrImageView(data: pkg.qrPayloadJson, size: 190),
            ),
            const SizedBox(height: 10),
            Text('الإصدار #${pkg.version}'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: Text('close'.tr)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ws = Get.find<AssociationWorkspaceController>();
    final identity = Get.find<IdentityController>();

    return Scaffold(
      appBar: AppBar(title: Text('reports_title'.tr)),
      body: Obx(() {
        final assoc = ws.selectedAssociation.value;
        if (assoc == null) {
          return const AppStateView(
            type: AppViewStateType.empty,
            title: 'لا توجد بيانات تقارير بعد',
          );
        }

        final collected = assoc.totalCollectedMinor;
        final due = assoc.totalDueMinor;
        final total = (collected + due) == 0 ? 1 : (collected + due);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // رسم بياني بسيط وواضح للتحصيل مقابل المستحقات
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ملخص التحصيل', style: context.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: collected / total,
                        minHeight: 14,
                        color: context.semanticColors.success,
                        backgroundColor:
                            context.semanticColors.warning.withValues(alpha: 0.25),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppMoneyText(
                          amountMinor: collected,
                          currencyCode: assoc.currencyCode,
                          prefix: 'التحصيل: ',
                        ),
                        AppMoneyText(
                          amountMinor: due,
                          currencyCode: assoc.currencyCode,
                          prefix: 'المستحق: ',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // أزرار تصدير التقارير الفعلية
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: ws.sharePdfReport,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text('export_pdf'.tr),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final file = await ws.exportExcelReport();
                      if (file != null) {
                        Get.snackbar(
                          'reports_title'.tr,
                          'تم حفظ ملف Excel: ${file.path}',
                          snackPosition: SnackPosition.BOTTOM,
                        );
                      }
                    },
                    icon: const Icon(Icons.table_chart_outlined),
                    label: Text('export_excel'.tr),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // المزامنة والنسخ الاحتياطي والإعدادات
            Card(
              child: Column(
                children: [
                  if (ws.members.isNotEmpty)
                    ListTile(
                      leading: const Icon(Icons.person_search_outlined),
                      title: const Text('كشف حساب عضو (PDF)'),
                      subtitle: const Text('اختر عضواً لتصدير كشفه المالي'),
                      onTap: () => _showMemberStatementPicker(context, ws),
                    ),
                  if (assoc.isCurrentUserManager)
                    ListTile(
                      leading: const Icon(Icons.qr_code_2_rounded),
                      title: Text('qr_generate'.tr),
                      subtitle: Text('سجل الإصدارات: ${ws.updateHistory.length}'),
                      onTap: () => _generateQr(context),
                      trailing: ws.updateHistory.any((u) => !u.isRevoked)
                          ? TextButton(
                              onPressed: () {
                                final latest = ws.updateHistory
                                    .firstWhere((u) => !u.isRevoked);
                                ws.revokeQrPackage(latest.snapshotId);
                              },
                              child: const Text('إبطال'),
                            )
                          : null,
                    ),
                  ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: Text('create_backup'.tr),
                    subtitle: const Text('نسخة مشفرة بكلمة مرور مستقلة'),
                    onTap: () => _showBackupDialog(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.restore_rounded),
                    title: Text('restore_backup'.tr),
                    subtitle: const Text('استعادة من ملف مشفر (.jambak)'),
                    onTap: () => BackupRestoreDialog.show(
                      onRestored: ws.loadWorkspace,
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.translate_rounded),
                    title: Text('language'.tr),
                    subtitle: Obx(
                      () => Text(
                        identity.currentLocale.value.languageCode == 'ar'
                            ? 'العربية'
                            : 'English',
                      ),
                    ),
                    onTap: identity.toggleLanguage,
                  ),
                  ListTile(
                    leading: const Icon(Icons.brightness_6_outlined),
                    title: Text('theme_mode'.tr),
                    onTap: () {
                      final isDark = Theme.of(context).brightness == Brightness.dark;
                      identity.setThemeMode(
                        isDark ? ThemeMode.light : ThemeMode.dark,
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.slideshow_rounded),
                    title: Text('replay_onboarding'.tr),
                    onTap: () => Get.toNamed(
                      '/onboarding',
                      arguments: {'fromSettings': true},
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // سجل التدقيق غير القابل للتعديل
            Text('audit_log'.tr, style: context.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (ws.auditLogs.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('لا توجد أحداث تدقيق مسجلة بعد.'),
                ),
              )
            else
              ...ws.auditLogs.take(15).map(
                    (log) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Card(
                        child: ListTile(
                          dense: true,
                          leading: const Icon(Icons.history_edu_rounded, size: 20),
                          title: Text('${log.action} (${log.entityType})'),
                          subtitle: Text(log.reason ?? ''),
                        ),
                      ),
                    ),
                  ),
          ],
        );
      }),
    );
  }

  void _showMemberStatementPicker(
    BuildContext context,
    AssociationWorkspaceController ws,
  ) {
    Get.bottomSheet<void>(
      SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: BoxDecoration(
            color: context.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('اختر العضو لتصدير كشفه', style: context.textTheme.titleLarge),
              const SizedBox(height: 12),
              ...ws.members.map(
                (m) => ListTile(
                  title: Text(m.displayName),
                  subtitle: Text('${m.activeSharesCount} سهم'),
                  trailing: const Icon(Icons.picture_as_pdf_outlined),
                  onTap: () {
                    Get.back<void>();
                    ws.shareMemberStatementPdf(m);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
