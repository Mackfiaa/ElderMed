import '../models/notification_item.dart';

/// Abstract repository for `GET /notifications` and read-state management.
abstract class NotificationRepository {
  Future<List<NotificationItem>> getNotifications(String recipientId);

  Future<NotificationItem> addNotification(NotificationItem item);

  Future<void> markAsRead(String notificationId);

  Future<void> markAllAsRead(String recipientId);
}
