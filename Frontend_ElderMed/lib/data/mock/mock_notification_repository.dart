import '../../domain/models/notification_item.dart';
import '../../domain/repositories/notification_repository.dart';
import 'mock_seed_data.dart';

class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository()
      : _items = List<NotificationItem>.from(MockSeedData.notifications);

  final List<NotificationItem> _items;

  @override
  Future<List<NotificationItem>> getNotifications(String recipientId) async {
    return _items.where((n) => n.recipientId == recipientId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<NotificationItem> addNotification(NotificationItem item) async {
    _items.insert(0, item);
    return item;
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final idx = _items.indexWhere((n) => n.id == notificationId);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(isRead: true);
    }
  }

  @override
  Future<void> markAllAsRead(String recipientId) async {
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].recipientId == recipientId && !_items[i].isRead) {
        _items[i] = _items[i].copyWith(isRead: true);
      }
    }
  }
}
