import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/core/design_system/components/app_money_text.dart';
import 'package:finance_departments/core/design_system/components/app_state_view.dart';
import 'package:finance_departments/core/design_system/components/app_status_badge.dart';
import 'package:finance_departments/features/associations/presentation/controllers/association_workspace_controller.dart';

/// شاشة القرعة وجدول الاستلام (إجراء القرعة، تعديل الترتيب قبل الاعتماد، الاعتماد).
///
/// لا تعرض أرقام/معرفات الأسهم الداخلية للمستخدم التزاماً بالجزء الثامن من المواصفات.
class DrawSchedulePage extends StatefulWidget {
  const DrawSchedulePage({super.key});

  @override
  State<DrawSchedulePage> createState() => _DrawSchedulePageState();
}

class _DrawSchedulePageState extends State<DrawSchedulePage> {
  int? _selectedPosForSwap;

  @override
  Widget build(BuildContext context) {
    final ws = Get.find<AssociationWorkspaceController>();

    return Scaffold(
      appBar: AppBar(
        title: Text('draw_title'.tr),
        actions: [
          Obx(() {
            final assoc = ws.selectedAssociation.value;
            final draw = ws.drawState.value;
            if (assoc == null || !assoc.isCurrentUserManager || assoc.isArchived) {
              return const SizedBox.shrink();
            }
            if (draw != null && draw.isApproved) {
              return const SizedBox.shrink();
            }
            return TextButton.icon(
              onPressed: ws.runRandomDraw,
              icon: const Icon(Icons.shuffle_rounded),
              label: Text('run_draw'.tr),
            );
          }),
        ],
      ),
      body: Obx(() {
        final assoc = ws.selectedAssociation.value;
        final draw = ws.drawState.value;
        if (assoc == null || draw == null) {
          return AppStateView(
            type: AppViewStateType.loading,
            title: 'loading'.tr,
          );
        }

        if (draw.items.isEmpty) {
          return AppStateView(
            type: AppViewStateType.empty,
            title: 'draw_pending'.tr,
            message: 'أضف الأعضاء والأسهم ثم قم بإجراء القرعة العشوائية.',
            actionLabel: assoc.isCurrentUserManager ? 'run_draw'.tr : null,
            onAction: assoc.isCurrentUserManager ? ws.runRandomDraw : null,
          );
        }

        return Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.semanticColors.surfaceVariant,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppStatusBadge(
                    label: draw.isApproved ? 'draw_approved'.tr : 'مسودة قابلة للتعديل',
                    tone: draw.isApproved ? AppBadgeTone.success : AppBadgeTone.warning,
                  ),
                  if (draw.isDraft && assoc.isCurrentUserManager)
                    FilledButton(
                      onPressed: () {
                        Get.dialog<void>(
                          AlertDialog(
                            title: Text('approve_draw'.tr),
                            content: const Text(
                              'سيتم إقفال ترتيب القرعة وإنشاء استحقاقات التسليم. هل تريد المتابعة؟',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Get.back<void>(),
                                child: Text('cancel'.tr),
                              ),
                              FilledButton(
                                onPressed: () async {
                                  Get.back<void>();
                                  await ws.approveDraw();
                                },
                                child: Text('confirm'.tr),
                              ),
                            ],
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(120, 40),
                      ),
                      child: Text('approve_draw'.tr),
                    ),
                ],
              ),
            ),
            if ((draw.isDraft || draw.isApproved) && assoc.isCurrentUserManager && !assoc.isArchived)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(
                  _selectedPosForSwap == null
                      ? (draw.isApproved
                          ? 'تصحيح استثنائي: اضغط على دورين غير منفذين لتبديلهما مع تسجيل السبب'
                          : 'اضغط على دورين متتاليين لتبديل ترتيبهما قبل الاعتماد')
                      : 'اختر الدور الثاني للتبديل مع الدور رقم $_selectedPosForSwap',
                  style: context.textTheme.bodySmall,
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: draw.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final item = draw.items[i];
                  final isSelectedForSwap = _selectedPosForSwap == item.position;
                  final date = DateTime.fromMillisecondsSinceEpoch(item.scheduledDateMs);
                  final dateStr =
                      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: isSelectedForSwap
                            ? context.colorScheme.primary
                            : context.semanticColors.border,
                        width: isSelectedForSwap ? 2 : 1,
                      ),
                    ),
                    child: ListTile(
                      onTap: ((draw.isDraft || draw.isApproved) &&
                              assoc.isCurrentUserManager &&
                              !assoc.isArchived &&
                              item.status != 'Paid')
                          ? () async {
                              if (_selectedPosForSwap == null) {
                                setState(() => _selectedPosForSwap = item.position);
                              } else {
                                final first = _selectedPosForSwap!;
                                setState(() => _selectedPosForSwap = null);
                                if (draw.isDraft) {
                                  await ws.swapDrawPositions(first, item.position);
                                } else {
                                  _showExceptionalSwapDialog(
                                    context,
                                    ws,
                                    first,
                                    item.position,
                                  );
                                }
                              }
                            }
                          : null,
                      leading: CircleAvatar(
                        backgroundColor: context.colorScheme.primary,
                        child: Text(
                          '${item.position}',
                          style: TextStyle(
                            color: context.colorScheme.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      title: Text(item.memberName),
                      subtitle: Text('تاريخ الاستلام: $dateStr • ${item.status}'),
                      trailing: AppMoneyText(
                        amountMinor: item.amountMinor,
                        currencyCode: assoc.currencyCode,
                        style: context.textTheme.titleSmall,
                      ),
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

  void _showExceptionalSwapDialog(
    BuildContext context,
    AssociationWorkspaceController ws,
    int firstPos,
    int secondPos,
  ) {
    final reasonCtrl = TextEditingController();
    Get.dialog<void>(
      AlertDialog(
        title: const Text('تصحيح استثنائي بعد الاعتماد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('تبديل الدور #$firstPos مع الدور #$secondPos'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'السبب الإلزامي للتصحيح (يُحفظ في التدقيق)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: Text('cancel'.tr)),
          FilledButton(
            onPressed: () async {
              final ok = await ws.exceptionalSwapAfterApproval(
                firstPosition: firstPos,
                secondPosition: secondPos,
                reason: reasonCtrl.text,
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
