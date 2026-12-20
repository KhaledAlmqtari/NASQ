import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:finance_departments/app/router/routes/app_routes.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/core/design_system/components/app_money_text.dart';
import 'package:finance_departments/core/design_system/components/app_state_view.dart';
import 'package:finance_departments/core/design_system/components/app_status_badge.dart';
import 'package:finance_departments/features/associations/presentation/controllers/association_workspace_controller.dart';
import 'package:finance_departments/features/membership/domain/entities/member_overview.dart';

/// شاشة إدارة الأعضاء والأسهم والوصول إلى القرعة وجدول الاستلام.
class MembersPage extends StatefulWidget {
  const MembersPage({super.key});

  @override
  State<MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends State<MembersPage> {
  String _searchQuery = '';

  void _showAddMemberSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final sharesCtrl = TextEditingController(text: '1');
    final elapsedCtrl = TextEditingController(text: '0');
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
                  Text('add_member'.tr, style: context.textTheme.titleLarge),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(labelText: 'full_name'.tr),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'اسم العضو مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: 'phone'.tr),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: sharesCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(labelText: 'shares_count'.tr),
                          validator: (v) =>
                              (int.tryParse(v ?? '') ?? 0) <= 0 ? 'سهم واحد على الأقل' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: elapsedCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(
                            labelText: 'دورات منقضية (متأخر)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final ok = await Get.find<AssociationWorkspaceController>()
                          .addMember(
                        displayName: nameCtrl.text,
                        phone: phoneCtrl.text,
                        sharesCount: int.parse(sharesCtrl.text),
                        elapsedPeriods: int.tryParse(elapsedCtrl.text) ?? 0,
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

  void _showMemberActions(
    BuildContext context,
    MemberOverview member,
    bool isManager,
    String currencyCode,
  ) {
    final ws = Get.find<AssociationWorkspaceController>();
    final sharesCtrl = TextEditingController(text: '${member.activeSharesCount}');
    final reasonCtrl = TextEditingController();

    Get.bottomSheet<void>(
      SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: BoxDecoration(
            color: context.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(member.displayName, style: context.textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  '${member.activeSharesCount} سهم • الحالة: ${member.status} • التأخيرات: ${member.delaysCount}',
                  style: context.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppMoneyText(
                        amountMinor: member.totalPaidMinor,
                        currencyCode: currencyCode,
                        prefix: 'المدفوع: ',
                      ),
                    ),
                    Expanded(
                      child: AppMoneyText(
                        amountMinor: member.totalDueMinor,
                        currencyCode: currencyCode,
                        prefix: 'المستحق: ',
                      ),
                    ),
                  ],
                ),
                if (isManager && member.isActive) ...[
                  const Divider(height: 28),
                  Text('تعديل الأسهم (قبل أول تسليم)',
                      style: context.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: sharesCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(labelText: 'shares_count'.tr),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 110,
                        child: FilledButton(
                          onPressed: () async {
                            final count = int.tryParse(sharesCtrl.text) ?? 0;
                            final ok = await ws.adjustMemberShares(
                              membershipId: member.membershipId,
                              newSharesCount: count,
                            );
                            if (ok) Get.back<void>();
                          },
                          child: Text('save'.tr),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  TextField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'سبب الانسحاب أو الإقصاء',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final ok = await ws.excludeOrWithdrawMember(
                              membershipId: member.membershipId,
                              isWithdrawal: true,
                              reason: reasonCtrl.text,
                            );
                            if (ok) Get.back<void>();
                          },
                          child: const Text('انسحاب طوعي'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: context.colorScheme.error,
                          ),
                          onPressed: () async {
                            final ok = await ws.excludeOrWithdrawMember(
                              membershipId: member.membershipId,
                              isWithdrawal: false,
                              reason: reasonCtrl.text,
                            );
                            if (ok) Get.back<void>();
                          },
                          child: const Text('إقصاء العضو'),
                        ),
                      ),
                    ],
                  ),
                  if (member.totalPaidMinor == 0 && !member.isManager) ...[
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () async {
                        final ok = await ws.deleteMemberBeforePayment(
                          membershipId: member.membershipId,
                          reason: reasonCtrl.text.isEmpty
                              ? 'حذف قبل السداد'
                              : reasonCtrl.text,
                        );
                        if (ok) Get.back<void>();
                      },
                      child: Text(
                        'حذف العضو قبل السداد',
                        style: TextStyle(color: context.colorScheme.error),
                      ),
                    ),
                  ],
                  if (member.userId != null && !member.isManager) ...[
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final ok = await ws.transferManagement(member.membershipId);
                        if (ok) Get.back<void>();
                      },
                      icon: const Icon(Icons.admin_panel_settings_outlined),
                      label: const Text('نقل إدارة الجمعية لهذا العضو'),
                    ),
                  ],
                ],
              ],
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

    return Scaffold(
      appBar: AppBar(
        title: Text('members_title'.tr),
        actions: [
          IconButton(
            tooltip: 'draw_title'.tr,
            onPressed: () => Get.toNamed(AppRoutes.drawSchedule),
            icon: const Icon(Icons.casino_outlined),
          ),
          Obx(() {
            final assoc = ws.selectedAssociation.value;
            if (assoc == null || !assoc.isCurrentUserManager || assoc.isArchived) {
              return const SizedBox.shrink();
            }
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'join_requests'.tr,
                  onPressed: () => _showJoinRequestsSheet(context),
                  icon: Badge(
                    isLabelVisible: ws.pendingJoinRequests.isNotEmpty,
                    label: Text('${ws.pendingJoinRequests.length}'),
                    child: const Icon(Icons.mark_email_unread_outlined),
                  ),
                ),
                IconButton(
                  tooltip: 'إنشاء رمز دعوة',
                  onPressed: () async {
                    final code = await ws.createInvitationCode();
                    if (code != null && context.mounted) {
                      await Clipboard.setData(ClipboardData(text: code));
                      Get.dialog<void>(
                        AlertDialog(
                          title: const Text('رمز الدعوة جاهز'),
                          content: SelectableText(
                            'الرمز: $code\nتم نسخه إلى الحافظة (صالح 7 أيام).',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back<void>(),
                              child: Text('close'.tr),
                            ),
                          ],
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.share_outlined),
                ),
                IconButton(
                  tooltip: 'add_member'.tr,
                  onPressed: () => _showAddMemberSheet(context),
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                ),
              ],
            );
          }),
        ],
      ),
      body: Obx(() {
        final assoc = ws.selectedAssociation.value;
        if (assoc == null) {
          return AppStateView(
            type: AppViewStateType.empty,
            title: 'لا توجد جمعية محددة',
            message: 'اختر جمعية أو أنشئ جمعية جديدة من الرئيسية.',
          );
        }

        final filtered = ws.members.where((m) {
          if (_searchQuery.trim().isEmpty) return true;
          return m.displayName.toLowerCase().contains(_searchQuery.trim().toLowerCase());
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'search'.tr,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? AppStateView(
                      type: _searchQuery.isEmpty
                          ? AppViewStateType.empty
                          : AppViewStateType.noSearchResults,
                      title: _searchQuery.isEmpty ? 'لا يوجد أعضاء' : 'no_results'.tr,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final m = filtered[i];
                        final tone = switch (m.status) {
                          'Active' => AppBadgeTone.success,
                          'Excluded' || 'Withdrawn' => AppBadgeTone.error,
                          _ => AppBadgeTone.neutral,
                        };
                        return Card(
                          child: ListTile(
                            onTap: () => _showMemberActions(
                              context,
                              m,
                              assoc.isCurrentUserManager,
                              assoc.currencyCode,
                            ),
                            leading: CircleAvatar(
                              backgroundColor:
                                  context.colorScheme.primary.withValues(alpha: 0.12),
                              child: Text(
                                m.displayName.characters.first,
                                style: TextStyle(
                                  color: context.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            title: Text(m.displayName),
                            subtitle: Text(
                              '${m.activeSharesCount} سهم • ${m.isManager ? 'role_manager'.tr : 'role_member'.tr}',
                            ),
                            trailing: AppStatusBadge(label: m.status, tone: tone),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      }),
    );
  }

  void _showJoinRequestsSheet(BuildContext context) {
    final ws = Get.find<AssociationWorkspaceController>();
    Get.bottomSheet<void>(
      SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: BoxDecoration(
            color: context.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Obx(() {
            if (ws.pendingJoinRequests.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Text('لا توجد طلبات انضمام معلقة.',
                    style: context.textTheme.bodyMedium),
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('join_requests'.tr, style: context.textTheme.titleLarge),
                const SizedBox(height: 12),
                ...ws.pendingJoinRequests.map(
                  (r) => ListTile(
                    title: Text(r.requesterName),
                    subtitle: Text('الأسهم المطلوبة: ${r.requestedShares}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.close, color: context.colorScheme.error),
                          onPressed: () => ws.reviewJoinRequest(
                            requestId: r.id,
                            approve: false,
                            rejectionReason: 'مرفوض من المدير',
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.check, color: context.semanticColors.success),
                          onPressed: () => ws.reviewJoinRequest(
                            requestId: r.id,
                            approve: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
