import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/core/utils/id_generator.dart';
import 'package:finance_departments/features/notifications/domain/repositories/notifications_repository.dart';

/// التنفيذ المحلي لمستودع الإشعارات في SQLite (يعمل دون إنترنت).
class SqliteNotificationsRepository implements NotificationsRepository {
  SqliteNotificationsRepository({required AppDatabase database}) : _db = database;

  final AppDatabase _db;

  @override
  Future<List<AppNotificationItem>> getNotificationsForUser(String userId) async {
    final rows = await _db.raw.query(
      'Notifications',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
      limit: 100,
    );
    return rows
        .map(
          (r) => AppNotificationItem(
            id: r['id'] as String,
            userId: r['user_id'] as String,
            associationId: r['association_id'] as String?,
            notificationType: r['notification_type'] as String,
            title: r['title'] as String,
            body: r['body'] as String,
            createdAtMs: r['created_at'] as int,
            readAtMs: r['read_at'] as int?,
          ),
        )
        .toList();
  }

  @override
  Future<void> createNotification({
    required String userId,
    required String notificationType,
    required String title,
    required String body,
    String? associationId,
  }) async {
    await _db.raw.insert('Notifications', {
      'id': IdGenerator.newUuid(),
      'user_id': userId,
      'association_id': associationId,
      'notification_type': notificationType,
      'title': title,
      'body': body,
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'read_at': null,
    });
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    await _db.raw.update(
      'Notifications',
      {'read_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [notificationId],
    );
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    await _db.raw.update(
      'Notifications',
      {'read_at': DateTime.now().millisecondsSinceEpoch},
      where: 'user_id = ? AND read_at IS NULL',
      whereArgs: [userId],
    );
  }
}
