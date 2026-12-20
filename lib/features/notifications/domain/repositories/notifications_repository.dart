/// كيان الإشعار المحلي داخل التطبيق (Domain Entity).
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.userId,
    required this.notificationType,
    required this.title,
    required this.body,
    required this.createdAtMs,
    this.associationId,
    this.readAtMs,
  });

  final String id;
  final String userId;
  final String? associationId;
  final String notificationType;
  final String title;
  final String body;
  final int createdAtMs;
  final int? readAtMs;

  bool get isRead => readAtMs != null;
}

/// عقد مستودع الإشعارات المحلية (Domain Contract).
abstract interface class NotificationsRepository {
  Future<List<AppNotificationItem>> getNotificationsForUser(String userId);
  Future<void> createNotification({
    required String userId,
    required String notificationType,
    required String title,
    required String body,
    String? associationId,
  });
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead(String userId);
}
