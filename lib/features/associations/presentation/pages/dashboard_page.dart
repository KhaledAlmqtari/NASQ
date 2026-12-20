import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:finance_departments/app/router/routes/app_routes.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/core/design_system/components/app_money_text.dart';
import 'package:finance_departments/core/design_system/components/app_showcase_wrapper.dart';
import 'package:finance_departments/core/design_system/components/app_state_view.dart';
import 'package:finance_departments/core/design_system/components/app_status_badge.dart';
import 'package:finance_departments/features/associations/presentation/controllers/association_workspace_controller.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';

/// لوحة التحكم الرئيسية الذكية لتطبيق «جمعيتنا».
///
/// تعرض المعلومات المهمة فقط وفق دور المستخدم (مدير أم مشترك) بتسلسل بصري هادئ
/// وتدعم إنشاء جمعية جديدة، التبديل بين الجمعيات، وإعادة تشغيل الجولة التعريفية.
class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.balanceShowcaseKey,
    required this.onReplayTour,
  });

  final GlobalKey balanceShowcaseKey;
  final VoidCallback onReplayTour;

  void _showCreateAssociationSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final contribCtrl = TextEditingController(text: '5000');
    final intervalCtrl = TextEditingController(text: '30');
    final maxDelaysCtrl = TextEditingController(text: '2');
    final openingCtrl = TextEditingController(text: '0');
    final sharesCtrl = TextEditingController(text: '1');
    final formKey = GlobalKey<FormState>();

    Get.bottomSheet<void>(
      SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: BoxDecoration(
            color: context.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('create_association'.tr, style: context.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(labelText: 'association_name'.tr),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'اسم الجمعية مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: contribCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(
                            labelText: 'contribution_per_share'.tr,
                          ),
                          validator: (v) =>
                              (int.tryParse(v ?? '') ?? 0) <= 0 ? 'مبلغ غير صالح' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: intervalCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(labelText: 'interval_days'.tr),
                          validator: (v) =>
                              (int.tryParse(v ?? '') ?? 0) <= 0 ? 'قيمة غير صالحة' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: sharesCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(labelText: 'my_shares'.tr),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: maxDelaysCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(labelText: 'max_delays'.tr),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: openingCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: 'opening_balance'.tr),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final ok = await Get.find<AssociationWorkspaceController>()
                          .createAssociation(
                        name: nameCtrl.text,
                        startDateMs: DateTime.now().millisecondsSinceEpoch,
                        contributionPerShareMinor: int.parse(contribCtrl.text),
                        intervalDays: int.parse(intervalCtrl.text),
                        maxAllowedDelays: int.tryParse(maxDelaysCtrl.text) ?? 2,
                        openingBalanceMinor: int.tryParse(openingCtrl.text) ?? 0,
                        managerSharesCount: int.tryParse(sharesCtrl.text) ?? 1,
                      );
                      if (ok) Get.back<void>();
                    },
                    child: Text('save'.tr),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ws = Get.find<AssociationWorkspaceController>();
    final identity = Get.find<IdentityController>();
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;

    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final assoc = ws.selectedAssociation.value;
          return Text(assoc?.name ?? 'app_name'.tr);
        }),
        actions: [
          Obx(() {
            final unread = ws.unreadNotificationsCount;
            return IconButton(
              tooltip: 'notifications'.tr,
              onPressed: () => Get.toNamed(AppRoutes.notifications),
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(Icons.notifications_outlined),
              ),
            );
          }),
          IconButton(
            tooltip: 'إدارة الجمعية والانضمام',
            onPressed: () => _showAssociationActionsSheet(context),
            icon: const Icon(Icons.tune_rounded),
          ),
          IconButton(
            tooltip: 'tour_tour_restart'.tr,
            onPressed: onReplayTour,
            icon: const Icon(Icons.help_outline_rounded),
          ),
          IconButton(
            tooltip: 'create_association'.tr,
            onPressed: () => _showCreateAssociationSheet(context),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          IconButton(
            tooltip: 'قفل التطبيق',
            onPressed: () {
              identity.lockApp();
              Get.offAllNamed(AppRoutes.login);
            },
            icon: const Icon(Icons.lock_outline_rounded),
          ),
        ],
      ),
      body: Obx(() {
        if (ws.isLoading.value && ws.associations.isEmpty) {
          return AppStateView(
            type: AppViewStateType.loading,
            title: 'loading'.tr,
          );
        }

        if (ws.errorMessage.value != null && ws.associations.isEmpty) {
          return AppStateView(
            type: AppViewStateType.error,
            title: 'تعذر تحميل البيانات',
            message: ws.errorMessage.value,
            actionLabel: 'retry'.tr,
            onAction: ws.loadWorkspace,
          );
        }

        final assoc = ws.selectedAssociation.value;
        if (assoc == null) {
          return AppStateView(
            type: AppViewStateType.empty,
            title: 'لا توجد جمعيات بعد',
            message: 'ابدأ بإنشاء جمعية جديدة أو امسح رمز QR للانضمام والتحديث.',
            actionLabel: 'create_association'.tr,
            onAction: () => _showCreateAssociationSheet(context),
          );
        }

        return RefreshIndicator(
          onRefresh: ws.loadWorkspace,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              // مبدل الجمعيات عند وجود أكثر من جمعية
              if (ws.associations.length > 1)
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: ws.associations.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final item = ws.associations[i];
                      final selected = item.associationId == assoc.associationId;
                      return ChoiceChip(
                        label: Text(item.name),
                        selected: selected,
                        onSelected: (_) => ws.selectAssociation(item),
                      );
                    },
                  ),
                ),
              if (ws.associations.length > 1) const SizedBox(height: 12),

              // تنبيه الأرشفة للقراءة فقط
              if (assoc.isArchived) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: semantic.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.archive_outlined, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text('archived_readonly'.tr)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // البطاقة الرئيسية البارزة للرصيد الفعلي للصندوق (مربوطة بالشرح التفاعلي)
              AppShowcaseWrapper(
                showcaseKey: balanceShowcaseKey,
                title: 'tour_balance_title'.tr,
                description: 'tour_balance_desc'.tr,
                targetBorderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            assoc.isCurrentUserManager
                                ? 'actual_fund_balance'.tr
                                : 'my_obligations'.tr,
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onPrimary.withValues(alpha: 0.85),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: semantic.accent.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              assoc.isCurrentUserManager
                                  ? 'role_manager'.tr
                                  : 'role_member'.tr,
                              style: context.textTheme.bodySmall?.copyWith(
                                color: semantic.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AppMoneyText(
                        amountMinor: assoc.isCurrentUserManager
                            ? assoc.actualFundBalanceMinor
                            : assoc.myDueMinor,
                        currencyCode: assoc.currencyCode,
                        style: context.textTheme.displaySmall?.copyWith(
                          color: colorScheme.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${assoc.associationCode} • الدورة ${assoc.cycleNumber} • ${assoc.status}',
                        style: context.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onPrimary.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // بطاقتا المؤشرات السريعة (التحصيل والمستحقات أو أسهمي ومدفوعاتي)
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      title: assoc.isCurrentUserManager
                          ? 'total_collected'.tr
                          : 'المدفوع',
                      amountMinor: assoc.isCurrentUserManager
                          ? assoc.totalCollectedMinor
                          : assoc.myPaidMinor,
                      currencyCode: assoc.currencyCode,
                      badgeTone: AppBadgeTone.success,
                      badgeLabel: 'مؤكد',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      title: assoc.isCurrentUserManager
                          ? 'total_due'.tr
                          : 'my_shares'.tr,
                      amountMinor: assoc.isCurrentUserManager
                          ? assoc.totalDueMinor
                          : assoc.mySharesCount,
                      currencyCode:
                          assoc.isCurrentUserManager ? assoc.currencyCode : 'سهم',
                      badgeTone: AppBadgeTone.warning,
                      badgeLabel: assoc.isCurrentUserManager ? 'مستحق' : 'نشط',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // بطاقة أقرب موعد تسليم وعدد الأعضاء والأسهم
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.event_available_rounded,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text('next_payout'.tr, style: context.textTheme.titleSmall),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        assoc.nextPayoutDateMs != null
                            ? '${assoc.nextPayoutMemberName ?? '-'} • ${_formatDate(assoc.nextPayoutDateMs!)}'
                            : 'بانتظار إجراء واعتماد القرعة',
                        style: context.textTheme.bodyLarge,
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'members_and_shares'.tr,
                            style: context.textTheme.bodyMedium,
                          ),
                          Text(
                            '${assoc.activeMembersCount} عضو • ${assoc.activeSharesCount} سهم',
                            style: context.textTheme.titleSmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // أحدث العمليات
              Text('recent_operations'.tr, style: context.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (ws.payments.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'لا توجد دفعات مسجلة في هذه الدورة بعد.',
                      style: context.textTheme.bodyMedium,
                    ),
                  ),
                )
              else
                ...ws.payments.take(4).map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: semantic.success.withValues(alpha: 0.12),
                              child: Icon(
                                Icons.arrow_downward_rounded,
                                color: semantic.success,
                                size: 20,
                              ),
                            ),
                            title: Text(p.memberName),
                            subtitle: Text(
                              '${p.receiptNumber} • ${_formatDate(p.paidAtMs)}',
                            ),
                            trailing: AppMoneyText(
                              amountMinor: p.amountMinor,
                              currencyCode: assoc.currencyCode,
                              prefix: '+',
                              style: context.textTheme.titleSmall?.copyWith(
                                color: semantic.success,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ],
          ),
        );
      }),
    );
  }

  static String _formatDate(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  void _showAssociationActionsSheet(BuildContext context) {
    final ws = Get.find<AssociationWorkspaceController>();
    final assoc = ws.selectedAssociation.value;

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
              ListTile(
                leading: const Icon(Icons.group_add_outlined),
                title: Text('join_association'.tr),
                subtitle: const Text('تقديم طلب انضمام عبر رمز الدعوة'),
                onTap: () {
                  Get.back<void>();
                  _showJoinByCodeDialog(context);
                },
              ),
              if (assoc != null && assoc.isCurrentUserManager && !assoc.isArchived) ...[
                ListTile(
                  leading: const Icon(Icons.autorenew_rounded),
                  title: const Text('إنشاء دورة جديدة من الدورة الحالية'),
                  subtitle: const Text('نسخ الأعضاء كاقتراح وحفظ الدورة السابقة'),
                  onTap: () {
                    Get.back<void>();
                    _showNextCycleDialog(context, assoc.contributionPerShareMinor,
                        assoc.intervalDays, assoc.maxAllowedDelays);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.archive_outlined, color: context.colorScheme.error),
                  title: const Text('أرشفة الجمعية (للقراءة فقط)'),
                  onTap: () {
                    Get.back<void>();
                    Get.dialog<void>(
                      AlertDialog(
                        title: const Text('تأكيد الأرشفة'),
                        content: const Text(
                          'ستتحول الجمعية إلى وضع القراءة فقط ولن يمكن تعديلها. هل أنت متأكد؟',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Get.back<void>(),
                            child: Text('cancel'.tr),
                          ),
                          FilledButton(
                            onPressed: () async {
                              Get.back<void>();
                              await ws.archiveAssociation();
                            },
                            child: Text('confirm'.tr),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showJoinByCodeDialog(BuildContext context) {
    final codeCtrl = TextEditingController();
    final sharesCtrl = TextEditingController(text: '1');
    Get.dialog<void>(
      AlertDialog(
        title: Text('join_association'.tr),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'رمز الدعوة'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: sharesCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: 'shares_count'.tr),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: Text('cancel'.tr)),
          FilledButton(
            onPressed: () async {
              final ok = await Get.find<AssociationWorkspaceController>().submitJoinRequest(
                invitationCode: codeCtrl.text,
                requestedShares: int.tryParse(sharesCtrl.text) ?? 1,
              );
              if (ok) Get.back<void>();
            },
            child: Text('confirm'.tr),
          ),
        ],
      ),
    );
  }

  void _showNextCycleDialog(
    BuildContext context,
    int defaultContrib,
    int defaultInterval,
    int defaultMaxDelays,
  ) {
    final contribCtrl = TextEditingController(text: '$defaultContrib');
    final intervalCtrl = TextEditingController(text: '$defaultInterval');
    final delaysCtrl = TextEditingController(text: '$defaultMaxDelays');
    final openingCtrl = TextEditingController(text: '0');

    Get.dialog<void>(
      AlertDialog(
        title: const Text('إنشاء دورة جديدة'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: contribCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: 'contribution_per_share'.tr),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: intervalCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: 'interval_days'.tr),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: delaysCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: 'max_delays'.tr),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: openingCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: 'opening_balance'.tr),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: Text('cancel'.tr)),
          FilledButton(
            onPressed: () async {
              final ok = await Get.find<AssociationWorkspaceController>().createNextCycle(
                contributionPerShareMinor: int.tryParse(contribCtrl.text) ?? defaultContrib,
                intervalDays: int.tryParse(intervalCtrl.text) ?? defaultInterval,
                maxAllowedDelays: int.tryParse(delaysCtrl.text) ?? defaultMaxDelays,
                openingBalanceMinor: int.tryParse(openingCtrl.text) ?? 0,
              );
              if (ok) Get.back<void>();
            },
            child: Text('confirm'.tr),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.amountMinor,
    required this.currencyCode,
    required this.badgeTone,
    required this.badgeLabel,
  });

  final String title;
  final int amountMinor;
  final String currencyCode;
  final AppBadgeTone badgeTone;
  final String badgeLabel;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppStatusBadge(label: badgeLabel, tone: badgeTone),
            const SizedBox(height: 10),
            Text(title, style: context.textTheme.bodyMedium),
            const SizedBox(height: 4),
            AppMoneyText(
              amountMinor: amountMinor,
              currencyCode: currencyCode,
              style: context.textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
