import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/core/design_system/components/app_state_view.dart';
import 'package:finance_departments/features/associations/presentation/controllers/association_workspace_controller.dart';

/// شاشة مركز الإشعارات والتنبيهات المحلية (تعمل دون إنترنت).
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ws = Get.find<AssociationWorkspaceController>();

    return Scaffold(
      appBar: AppBar(
        title: Text('notifications'.tr),
        actions: [
          TextButton(
            onPressed: ws.markAllNotificationsRead,
            child: const Text('تحديد الكل كمقروء'),
          ),
        ],
      ),
      body: Obx(() {
        if (ws.notifications.isEmpty) {
          return const AppStateView(
            type: AppViewStateType.empty,
            title: 'لا توجد إشعارات بعد',
            message: 'ستظهر هنا تنبيهات الدفعات والقرعة والتأخيرات والتحديثات.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: ws.notifications.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final item = ws.notifications[i];
            final date = DateTime.fromMillisecondsSinceEpoch(item.createdAtMs);
            final dateStr =
                '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

            return Card(
              child: ListTile(
                onTap: () => ws.markNotificationRead(item.id),
                leading: CircleAvatar(
                  backgroundColor: item.isRead
                      ? context.semanticColors.surfaceVariant
                      : context.colorScheme.primary.withValues(alpha: 0.14),
                  child: Icon(
                    item.isRead
                        ? Icons.notifications_none_rounded
                        : Icons.notifications_active_rounded,
                    color: item.isRead
                        ? context.semanticColors.textSecondary
                        : context.colorScheme.primary,
                    size: 20,
                  ),
                ),
                title: Text(
                  item.title,
                  style: TextStyle(
                    fontWeight: item.isRead ? FontWeight.w500 : FontWeight.w700,
                  ),
                ),
                subtitle: Text('${item.body}\n$dateStr'),
                isThreeLine: true,
              ),
            );
          },
        );
      }),
    );
  }
}
