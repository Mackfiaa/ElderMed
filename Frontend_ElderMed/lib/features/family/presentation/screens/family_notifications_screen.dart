import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/notification_item.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';
import '../providers/family_controller.dart';

enum _FamilyNotifFilter {
  all('Semua'),
  silentReminder('Pengingat Senyap'),
  missed('Dosis Terlewat'),
  link('Koneksi Kode/QR'),
  interaction('Interaksi Obat');

  const _FamilyNotifFilter(this.label);
  final String label;

  bool matches(NotificationType type) {
    return switch (this) {
      _FamilyNotifFilter.all => true,
      _FamilyNotifFilter.silentReminder =>
        type == NotificationType.doseReminder ||
            type == NotificationType.doseTaken,
      _FamilyNotifFilter.missed => type == NotificationType.doseMissed,
      _FamilyNotifFilter.link =>
        type == NotificationType.linkApproved ||
            type == NotificationType.linkRequest,
      _FamilyNotifFilter.interaction =>
        type == NotificationType.dangerousInteraction,
    };
  }
}

/// Role Anak Notification Screen (12_Anak_Notifikasi).
/// Highlights the "Notifikasi Pengingat Sekali yang Tidak Berisik" (silent,
/// non-intrusive single reminder) concept + missed doses, QR/code links, and interaction alerts.
class FamilyNotificationsScreen extends ConsumerStatefulWidget {
  const FamilyNotificationsScreen({super.key});

  @override
  ConsumerState<FamilyNotificationsScreen> createState() =>
      _FamilyNotificationsScreenState();
}

class _FamilyNotificationsScreenState
    extends ConsumerState<FamilyNotificationsScreen> {
  _FamilyNotifFilter _selectedFilter = _FamilyNotifFilter.all;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () =>
          ref.read(notificationControllerProvider.notifier).loadNotifications(),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24 && dt.day == now.day) {
      return 'Hari ini, ${DateFormat("HH:mm").format(dt)} WIB';
    }
    return '${DateFormat("d MMM").format(dt)} • ${DateFormat("HH:mm").format(dt)} WIB';
  }

  ClinicalTone _toneFor(NotificationType type) {
    return switch (type) {
      NotificationType.doseTaken || NotificationType.linkApproved =>
        ClinicalTone.safe,
      NotificationType.doseReminder || NotificationType.linkRequest =>
        ClinicalTone.info,
      NotificationType.doseMissed || NotificationType.dangerousInteraction =>
        ClinicalTone.danger,
      _ => ClinicalTone.unknown,
    };
  }

  void _showRemindParentSheet(BuildContext context, NotificationItem item) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.call_rounded, color: AppColors.primary),
            SizedBox(width: 10),
            Expanded(child: Text('Ingatkan Orang Tua')),
          ],
        ),
        content: Text(
          'Pengingat lembut telah dicatat. Anda dapat menghubungi Orang Tua via telepon/WhatsApp untuk memastikan obat diminum dalam batas waktu 15 menit.\n\nDetail: ${item.body}',
          style: const TextStyle(fontSize: 14.5, height: 1.5),
        ),
        actions: [
          ElderMedButton(
            label: 'Tutup',
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifState = ref.watch(notificationControllerProvider);
    final familyState = ref.watch(familyControllerProvider);
    final filtered = notifState.items
        .where((n) => _selectedFilter.matches(n.type))
        .toList();

    return Column(
      children: [
        ElderMedHeader(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Notifikasi Pendamping',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notifState.unreadCount > 0
                          ? '${notifState.unreadCount} belum dibaca'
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
                key: const Key('family_mark_all_read_button'),
                onPressed: notifState.unreadCount == 0
                    ? null
                    : () => ref
                        .read(notificationControllerProvider.notifier)
                        .markAllAsRead(),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  disabledForegroundColor:
                      Colors.white.withValues(alpha: 0.45),
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                ),
                child: const Text(
                  'Tandai Dibaca',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),

        // Silent / Non-Intrusive Single Reminder Banner
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.softBlueBg,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(color: AppColors.primaryBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.notifications_paused_outlined,
                    color: AppColors.primaryDark,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Notifikasi Pengingat Sekali • Tidak Berisik',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Pengingat senyap (non-intrusive) dikirim 1x saat jadwal Orang Tua tiba tanpa suara alarm keras, agar Anda dapat mengingatkan dengan tenang.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: familyState.silentReminderEnabled,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) => ref
                      .read(familyControllerProvider.notifier)
                      .toggleSilentReminder(v),
                ),
              ],
            ),
          ),
        ),

        // Category Filter Chips
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: _FamilyNotifFilter.values.map((f) {
                final selected = f == _selectedFilter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f.label),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.cardBg,
                    side: BorderSide(
                      color: selected ? AppColors.primary : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.textPrimary,
                    ),
                    onSelected: (_) => setState(() => _selectedFilter = f),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        // Notifications List
        Expanded(
          child: notifState.isLoading
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? const Center(
                      child: Text('Belum ada notifikasi pada kategori ini.'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.xxl,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final tone = _toneFor(item.type);
                        final isSilentReminder =
                            item.type == NotificationType.doseReminder;

                        return InkWell(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusLg),
                          onTap: () {
                            if (!item.isRead) {
                              ref
                                  .read(notificationControllerProvider.notifier)
                                  .markAsRead(item.id);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: item.isRead
                                  ? AppColors.cardBg
                                  : AppColors.softBlueBg,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusLg),
                              border: Border.all(
                                color: item.isRead
                                    ? AppColors.border
                                    : AppColors.primaryBorder,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: item.isRead
                                              ? FontWeight.w600
                                              : FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    if (!item.isRead)
                                      Container(
                                        width: 9,
                                        height: 9,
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
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.45,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Flexible(
                                      child: ClinicalStatusBadge(
                                        label: isSilentReminder
                                            ? 'Pengingat Senyap 1x'
                                            : item.type.label,
                                        tone: tone,
                                        compact: true,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _formatTime(item.createdAt),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                if (isSilentReminder ||
                                    item.type ==
                                        NotificationType.doseMissed) ...[
                                  const SizedBox(height: 10),
                                  ElderMedButton(
                                    label: 'Ingatkan Orang Tua',
                                    icon: Icons.call_outlined,
                                    variant: ElderMedButtonVariant.secondary,
                                    height: 44,
                                    onPressed: () {
                                      ref
                                          .read(
                                            notificationControllerProvider
                                                .notifier,
                                          )
                                          .markAsRead(item.id);
                                      _showRemindParentSheet(context, item);
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
