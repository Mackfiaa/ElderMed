import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/notification_item.dart';
import '../../../auth/presentation/providers/auth_controller.dart';

enum NotificationCategoryFilter {
  all('Semua'),
  alarm('Riwayat Alarm'),
  connection('Koneksi Akun'),
  interaction('Interaksi Obat'),
  system('Info Sistem');

  const NotificationCategoryFilter(this.label);
  final String label;

  bool matches(NotificationType type) {
    return switch (this) {
      NotificationCategoryFilter.all => true,
      NotificationCategoryFilter.alarm =>
        type == NotificationType.doseReminder ||
            type == NotificationType.doseTaken ||
            type == NotificationType.doseMissed,
      NotificationCategoryFilter.connection =>
        type == NotificationType.linkRequest ||
            type == NotificationType.linkApproved,
      NotificationCategoryFilter.interaction =>
        type == NotificationType.dangerousInteraction,
      NotificationCategoryFilter.system =>
        type == NotificationType.prescriptionUpdated ||
            type == NotificationType.system,
    };
  }
}

class NotificationState {
  const NotificationState({
    this.items = const [],
    this.selectedFilter = NotificationCategoryFilter.all,
    this.isLoading = false,
    this.loadError,
  });

  final List<NotificationItem> items;
  final NotificationCategoryFilter selectedFilter;
  final bool isLoading;
  final String? loadError;

  int get unreadCount => items.where((n) => !n.isRead).length;

  List<NotificationItem> get filteredItems =>
      items.where((n) => selectedFilter.matches(n.type)).toList();

  NotificationState copyWith({
    List<NotificationItem>? items,
    NotificationCategoryFilter? selectedFilter,
    bool? isLoading,
    String? loadError,
    bool clearError = false,
  }) {
    return NotificationState(
      items: items ?? this.items,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      isLoading: isLoading ?? this.isLoading,
      loadError: clearError ? null : loadError ?? this.loadError,
    );
  }
}

class NotificationController extends Notifier<NotificationState> {
  int _loadVersion = 0;

  @override
  NotificationState build() {
    ref.onDispose(() => _loadVersion++);
    final user = ref.watch(authControllerProvider).user;
    if (user != null) {
      Future<void>.microtask(() => loadNotifications(user.id));
    }
    return const NotificationState(isLoading: true);
  }

  String get _recipientId =>
      ref.read(authControllerProvider).user?.id ?? 'usr-elderly-01';

  Future<void> loadNotifications([String? recipientId]) async {
    final targetId = recipientId ?? _recipientId;
    final version = ++_loadVersion;
    final owner = ref.read(authControllerProvider).user?.id;
    if (owner == null) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(notificationRepositoryProvider);
      final list = await repo.getNotifications(targetId);
      if (version != _loadVersion ||
          ref.read(authControllerProvider).user?.id != owner) {
        return;
      }
      state = state.copyWith(items: list, isLoading: false);
    } catch (e) {
      if (version == _loadVersion &&
          ref.read(authControllerProvider).user?.id == owner) {
        state = NotificationState(loadError: e.toString());
      }
    }
  }

  void setFilter(NotificationCategoryFilter filter) {
    state = state.copyWith(selectedFilter: filter);
  }

  Future<void> markAsRead(String notificationId) async {
    final repo = ref.read(notificationRepositoryProvider);
    await repo.markAsRead(notificationId);
    final updated = state.items
        .map((n) => n.id == notificationId ? n.copyWith(isRead: true) : n)
        .toList();
    state = state.copyWith(items: updated);
  }

  Future<void> markAllAsRead() async {
    final repo = ref.read(notificationRepositoryProvider);
    await repo.markAllAsRead(_recipientId);
    final updated = state.items.map((n) => n.copyWith(isRead: true)).toList();
    state = state.copyWith(items: updated);
  }

  Future<void> addAndRefresh(NotificationItem item) async {
    final repo = ref.read(notificationRepositoryProvider);
    await repo.addNotification(item);
    await loadNotifications(_recipientId);
  }
}

final notificationControllerProvider =
    NotifierProvider<NotificationController, NotificationState>(
      NotificationController.new,
    );
