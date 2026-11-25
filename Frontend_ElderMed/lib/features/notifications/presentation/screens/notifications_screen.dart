import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/notification_item.dart';
import '../providers/notification_controller.dart';

/// Complete Notification Center screen with category filters, unread badges,
/// detail view, and "Tandai Semua Dibaca" button.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () =>
          ref.read(notificationControllerProvider.notifier).loadNotifications(),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    final timeStr = DateFormat('HH:mm').format(dt);

    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24 && dt.day == now.day) return 'Hari ini, $timeStr WIB';
    if (diff.inDays == 1 || (now.day - dt.day == 1 && now.month == dt.month)) {
      return 'Kemarin, $timeStr WIB';
    }
    return '${DateFormat('d MMM yyyy').format(dt)} • $timeStr WIB';
  }

  void _openDetail(NotificationItem item) {
    if (!item.isRead) {
      ref.read(notificationControllerProvider.notifier).markAsRead(item.id);
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClinicalStatusBadge(
                  label: item.type.label,
                  tone: _toneForItem(item),
                  icon: _iconForType(item.type),
                  compact: true,
                ),
                const SizedBox(height: 12),
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  _formatTimestamp(item.createdAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Text(
                  item.body,
                  style: const TextStyle(
                    fontSize: 15.5,
                    height: 1.55,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Status Pengiriman: ${item.deliveryStatus.label}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ElderMedButton(
                  label: 'Tutup',
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  ClinicalTone _toneForItem(NotificationItem item) {
    return switch (item.type) {
      NotificationType.doseTaken ||
      NotificationType.linkApproved => ClinicalTone.safe,
      NotificationType.doseReminder ||
      NotificationType.linkRequest => ClinicalTone.caution,
      NotificationType.doseMissed ||
      NotificationType.dangerousInteraction => ClinicalTone.danger,
      NotificationType.prescriptionUpdated => ClinicalTone.info,
      NotificationType.system => ClinicalTone.unknown,
    };
  }

  IconData _iconForType(NotificationType type) {
    return switch (type) {
      NotificationType.doseReminder => Icons.alarm_rounded,
      NotificationType.doseTaken => Icons.check_circle_outline_rounded,
      NotificationType.doseMissed => Icons.alarm_off_rounded,
      NotificationType.dangerousInteraction => Icons.warning_rounded,
      NotificationType.linkRequest ||
      NotificationType.linkApproved => Icons.qr_code_2_rounded,
      NotificationType.prescriptionUpdated => Icons.medical_services_outlined,
      NotificationType.system => Icons.shield_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationControllerProvider);
    final items = state.filteredItems;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Column(
        children: [
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(12, 8, 16, 18),
            child: Row(
              children: [
                if (context.canPop())
                  IconButton(
                    tooltip: 'Kembali',
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.minTouchTarget,
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    onPressed: () => context.pop(),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                    ),
                  )
                else
                  const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pusat Notifikasi',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        state.unreadCount > 0
                            ? '${state.unreadCount} notifikasi belum dibaca'
                            : 'Semua notifikasi sudah dibaca',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('mark_all_read_button'),
                  onPressed: state.unreadCount == 0
                      ? null
                      : () async {
                          await ref
                              .read(notificationControllerProvider.notifier)
                              .markAllAsRead();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: AppColors.safeAccent,
                              content: Text(
                                'Semua notifikasi telah ditandai dibaca.',
                              ),
                            ),
                          );
                        },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white.withValues(
                      alpha: 0.45,
                    ),
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                  ),
                  child: const Text(
                    'Tandai Semua Dibaca',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Category Filter Chips
          Container(
            color: AppColors.cardBg,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: NotificationCategoryFilter.values.map((filter) {
                  final selected = filter == state.selectedFilter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter.label),
                      selected: selected,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.scaffoldBg,
                      side: BorderSide(
                        color: selected ? AppColors.primary : AppColors.border,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      onSelected: (_) {
                        ref
                            .read(notificationControllerProvider.notifier)
                            .setFilter(filter);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1),

          // Notification List
          Expanded(
            child: state.loadError != null
                ? Center(
                    child: TextButton(
                      onPressed: () => ref
                          .read(notificationControllerProvider.notifier)
                          .loadNotifications(),
                      child: Text("${state.loadError} · Coba lagi"),
                    ),
                  )
                : state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.notifications_none_rounded,
                            size: 58,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Belum ada notifikasi pada kategori ini',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final tone = _toneForItem(item);
                      final (iconBg, iconColor) = switch (tone) {
                        ClinicalTone.safe => (
                          AppColors.safeBg,
                          AppColors.safeAccent,
                        ),
                        ClinicalTone.caution => (
                          AppColors.cautionBg,
                          AppColors.cautionAccent,
                        ),
                        ClinicalTone.danger => (
                          AppColors.dangerBg,
                          AppColors.dangerAccent,
                        ),
                        ClinicalTone.info => (
                          AppColors.softBlueBg,
                          AppColors.primary,
                        ),
                        ClinicalTone.unknown => (
                          AppColors.unknownBg,
                          AppColors.unknownAccent,
                        ),
                      };

                      return Material(
                        color: item.isRead
                            ? AppColors.cardBg
                            : AppColors.softBlueBg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusLg,
                          ),
                          onTap: () => _openDetail(item),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusLg,
                              ),
                              border: Border.all(
                                color: item.isRead
                                    ? AppColors.border
                                    : AppColors.primaryBorder,
                                width: item.isRead ? 1 : 1.5,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: iconBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    _iconForType(item.type),
                                    color: iconColor,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              style: TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: item.isRead
                                                    ? FontWeight.w600
                                                    : FontWeight.w800,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                          if (!item.isRead)
                                            Container(
                                              width: 10,
                                              height: 10,
                                              margin: const EdgeInsets.only(
                                                left: 8,
                                                top: 5,
                                              ),
                                              decoration: const BoxDecoration(
                                                color: AppColors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        item.body,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          height: 1.45,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Flexible(
                                            child: ClinicalStatusBadge(
                                              label: item.type.label,
                                              tone: tone,
                                              compact: true,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _formatTimestamp(item.createdAt),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
