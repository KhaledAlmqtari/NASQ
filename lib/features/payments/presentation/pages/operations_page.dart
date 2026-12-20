import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/core/design_system/components/app_money_text.dart';
import 'package:finance_departments/core/design_system/components/app_state_view.dart';
import 'package:finance_departments/core/design_system/components/app_status_badge.dart';
import 'package:finance_departments/features/associations/presentation/controllers/association_workspace_controller.dart';
import 'package:finance_departments/features/payments/domain/entities/financial_records.dart';

/// شاشة العمليات المالية الموحدة (التحصيل والدفعات، التسليمات، الصندوق والتسويات).
class OperationsPage extends StatelessWidget {
  const OperationsPage({super.key});

  void _showRecordPaymentDialog(
    BuildContext context,
    ContributionItem contribution,
    String currencyCode,
  ) {
    final amountCtrl = TextEditingController(
      text: '${contribution.expectedAmountMinor}',
    );
    final notesCtrl = TextEditingController();
    var method = 'Cash';

    Get.dialog<void>(
      StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('record_payment'.tr),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${contribution.memberName} • الفترة ${contribution.periodNumber}'),
                const SizedBox(height: 4),
                Text(
                  'full_payment_only'.tr,
                  style: context.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'المبلغ ($currencyCode)',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  items: [
                    DropdownMenuItem(value: 'Cash', child: Text('payment_method_cash'.tr)),
                    DropdownMenuItem(
                      value: 'BankTransfer',
                      child: Text('payment_method_bank'.tr),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => method = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'ملاحظات اختيارية'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Get.back<void>(), child: Text('cancel'.tr)),
            FilledButton(
              onPressed: () async {
                final entered = int.tryParse(amountCtrl.text) ?? 0;
                final ok = await Get.find<AssociationWorkspaceController>().recordPayment(
                  contributionId: contribution.id,
                  enteredAmountMinor: entered,
                  paymentMethod: method,
                  notes: notesCtrl.text,
                );
                if (ok) Get.back<void>();
              },
              child: Text('confirm'.tr),
            ),
          ],
        ),
      ),
    );
  }

  void _showReversePaymentDialog(BuildContext context, PaymentRecordItem payment) {
    final reasonCtrl = TextEditingController();
    var reversalType = 'ErroneousEntry';

    Get.dialog<void>(
      StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('عكس أو إلغاء دفعة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('الإيصال: ${payment.receiptNumber} (${payment.memberName})'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: reversalType,
                items: const [
                  DropdownMenuItem(
                    value: 'ErroneousEntry',
                    child: Text('إلغاء تسجيل خاطئ'),
                  ),
                  DropdownMenuItem(
                    value: 'Refund',
                    child: Text('رد مبلغ مستلم فعلياً'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => reversalType = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'سبب العكس الإلزامي'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Get.back<void>(), child: Text('cancel'.tr)),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.colorScheme.error,
              ),
              onPressed: () async {
                final ok = await Get.find<AssociationWorkspaceController>().reversePayment(
                  paymentId: payment.id,
                  reversalType: reversalType,
                  reason: reasonCtrl.text,
                );
                if (ok) Get.back<void>();
              },
              child: Text('confirm'.tr),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ws = Get.find<AssociationWorkspaceController>();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('operations_title'.tr),
          bottom: TabBar(
            tabs: [
              const Tab(text: 'التحصيل'),
              Tab(text: 'payouts_title'.tr),
              Tab(text: 'fund_title'.tr),
            ],
          ),
        ),
        body: Obx(() {
          final assoc = ws.selectedAssociation.value;
          if (assoc == null) {
            return const AppStateView(
              type: AppViewStateType.empty,
              title: 'لا توجد جمعية محددة',
            );
          }

          return TabBarView(
            children: [
              // 1. التبويب الأول: التحصيل والدفعات
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  if (assoc.isCurrentUserManager && !assoc.isArchived)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: ws.generateNextPeriod,
                              icon: const Icon(Icons.add_task_rounded),
                              label: const Text('الفترة التالية'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: ws.evaluateDelays,
                              icon: const Icon(Icons.schedule_rounded),
                              label: const Text('فحص التأخيرات'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text('الالتزامات المستحقة', style: context.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (ws.contributions.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('لا توجد التزامات مسجلة.'),
                      ),
                    )
                  else
                    ...ws.contributions.map((c) {
                      final isDue = c.status == 'Due';
                      final tone = switch (c.status) {
                        'Paid' => AppBadgeTone.success,
                        'PaidLate' => AppBadgeTone.warning,
                        'Due' => AppBadgeTone.info,
                        _ => AppBadgeTone.neutral,
                      };
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            title: Text('${c.memberName} • فترة ${c.periodNumber}'),
                            subtitle: AppMoneyText(
                              amountMinor: c.expectedAmountMinor,
                              currencyCode: assoc.currencyCode,
                            ),
                            trailing: isDue && assoc.isCurrentUserManager && !assoc.isArchived
                                ? FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(86, 36),
                                    ),
                                    onPressed: () => _showRecordPaymentDialog(
                                      context,
                                      c,
                                      assoc.currencyCode,
                                    ),
                                    child: const Text('تحصيل'),
                                  )
                                : AppStatusBadge(label: c.status, tone: tone),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                  Text('سجل الدفعات والإيصالات', style: context.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  ...ws.payments.map(
                    (p) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          onTap: () => _showReceiptDialog(context, p, assoc.name, assoc.currencyCode),
                          title: Text('${p.memberName} • ${p.receiptNumber}'),
                          subtitle: Text('${p.paymentMethod} • ${p.status}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppMoneyText(
                                amountMinor: p.amountMinor,
                                currencyCode: assoc.currencyCode,
                              ),
                              if (p.status == 'Confirmed' &&
                                  assoc.isCurrentUserManager &&
                                  !assoc.isArchived)
                                IconButton(
                                  tooltip: 'عكس الدفعة',
                                  onPressed: () => _showReversePaymentDialog(context, p),
                                  icon: Icon(
                                    Icons.undo_rounded,
                                    color: context.colorScheme.error,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // 2. التبويب الثاني: التسليمات
              ws.payouts.isEmpty
                  ? const AppStateView(
                      type: AppViewStateType.empty,
                      title: 'لا توجد تسليمات بعد',
                      message: 'تُنشأ استحقاقات التسليم تلقائياً بعد اعتماد القرعة.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: ws.payouts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final p = ws.payouts[i];
                        final isPaid = p.status == 'Paid';
                        return Card(
                          child: ListTile(
                            title: Text(p.memberName),
                            subtitle: AppMoneyText(
                              amountMinor: p.expectedAmountMinor,
                              currencyCode: assoc.currencyCode,
                            ),
                            trailing: (!isPaid &&
                                    p.status != 'Cancelled' &&
                                    assoc.isCurrentUserManager &&
                                    !assoc.isArchived)
                                ? FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(110, 36),
                                    ),
                                    onPressed: () => ws.confirmPayout(payoutId: p.id),
                                    child: Text('confirm_payout'.tr),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppStatusBadge(
                                        label: p.status,
                                        tone: isPaid
                                            ? AppBadgeTone.success
                                            : AppBadgeTone.neutral,
                                      ),
                                      if (isPaid &&
                                          assoc.isCurrentUserManager &&
                                          !assoc.isArchived)
                                        IconButton(
                                          tooltip: 'عكس التسليم',
                                          onPressed: () => _showReversePayoutDialog(context, p),
                                          icon: Icon(
                                            Icons.undo_rounded,
                                            color: context.colorScheme.error,
                                          ),
                                        ),
                                    ],
                                  ),
                          ),
                        );
                      },
                    ),

              // 3. التبويب الثالث: الصندوق والتسويات
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  if (ws.fundSummary.value != null) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('actual_fund_balance'.tr,
                                style: context.textTheme.bodyMedium),
                            const SizedBox(height: 4),
                            AppMoneyText(
                              amountMinor: ws.fundSummary.value!.actualBalanceMinor,
                              currencyCode: assoc.currencyCode,
                              style: context.textTheme.headlineMedium,
                            ),
                            const Divider(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('expected_balance'.tr),
                                AppMoneyText(
                                  amountMinor: ws.fundSummary.value!.expectedBalanceMinor,
                                  currencyCode: assoc.currencyCode,
                                ),
                              ],
                            ),
                            if (ws.fundSummary.value!.deficitMinor > 0) ...[
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'العجز الحالي',
                                    style: TextStyle(color: context.colorScheme.error),
                                  ),
                                  AppMoneyText(
                                    amountMinor: ws.fundSummary.value!.deficitMinor,
                                    currencyCode: assoc.currencyCode,
                                    style: TextStyle(color: context.colorScheme.error),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (ws.settlements.isNotEmpty) ...[
                    Text('settlements_title'.tr, style: context.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    ...ws.settlements.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            title: Text('${s.memberName} (${s.settlementType})'),
                            subtitle: Text('${s.reason} • ${s.status}'),
                            trailing: (s.status == 'Pending' &&
                                    assoc.isCurrentUserManager &&
                                    !assoc.isArchived)
                                ? FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(86, 36),
                                    ),
                                    onPressed: () => ws.disburseSettlement(s.id),
                                    child: const Text('صرف'),
                                  )
                                : (s.status == 'AwaitingReturn' &&
                                        assoc.isCurrentUserManager &&
                                        !assoc.isArchived)
                                    ? OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(100, 36),
                                        ),
                                        onPressed: () =>
                                            _showSettlementReturnDialog(context, s),
                                        child: const Text('إعادة مبلغ'),
                                      )
                                    : AppMoneyText(
                                        amountMinor: s.amountDueMinor,
                                        currencyCode: assoc.currencyCode,
                                      ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text('حركة الصندوق', style: context.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  ...ws.fundTransactions.map(
                    (tx) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: Icon(
                            tx.direction == 'In'
                                ? Icons.south_west_rounded
                                : Icons.north_east_rounded,
                            color: tx.direction == 'In'
                                ? context.semanticColors.success
                                : context.colorScheme.error,
                          ),
                          title: Text(tx.transactionType),
                          subtitle: Text(tx.reason ?? ''),
                          trailing: AppMoneyText(
                            amountMinor: tx.amountMinor,
                            currencyCode: assoc.currencyCode,
                            prefix: tx.direction == 'In' ? '+' : '-',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        }),
      ),
    );
  }

  void _showReceiptDialog(
    BuildContext context,
    PaymentRecordItem p,
    String assocName,
    String currencyCode,
  ) {
    final date = DateTime.fromMillisecondsSinceEpoch(p.paidAtMs);
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    Get.dialog<void>(
      AlertDialog(
        title: Text('إيصال رقم ${p.receiptNumber}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الجمعية: $assocName'),
            Text('العضو: ${p.memberName}'),
            Text('المبلغ: ${AppMoneyText.formatMinorAmount(p.amountMinor, currencyCode)}'),
            Text('الوسيلة: ${p.paymentMethod}'),
            Text('التاريخ: $dateStr'),
            Text('الحالة: ${p.status}'),
            if (p.notes != null && p.notes!.isNotEmpty) Text('ملاحظات: ${p.notes}'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: Text('close'.tr)),
        ],
      ),
    );
  }

  void _showReversePayoutDialog(BuildContext context, PayoutItem payout) {
    final reasonCtrl = TextEditingController();
    Get.dialog<void>(
      AlertDialog(
        title: const Text('عكس تسليم'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('العضو: ${payout.memberName}'),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'سبب عكس التسليم'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: Text('cancel'.tr)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.colorScheme.error),
            onPressed: () async {
              final ok = await Get.find<AssociationWorkspaceController>().reversePayout(
                payoutId: payout.id,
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

  void _showSettlementReturnDialog(BuildContext context, SettlementItem settlement) {
    final amountCtrl = TextEditingController();
    Get.dialog<void>(
      AlertDialog(
        title: const Text('إعادة مبلغ مستلم سابقاً'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('العضو: ${settlement.memberName}'),
            const SizedBox(height: 10),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'المبلغ المعاد للصندوق'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: Text('cancel'.tr)),
          FilledButton(
            onPressed: () async {
              final ok = await Get.find<AssociationWorkspaceController>()
                  .recordSettlementReturn(
                settlementId: settlement.id,
                returnedAmountMinor: int.tryParse(amountCtrl.text) ?? 0,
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
