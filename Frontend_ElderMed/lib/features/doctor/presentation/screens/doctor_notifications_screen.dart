import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';
import '../providers/doctor_controller.dart';

enum _DoctorNotifFilter {
  all('Semua'),
  dangerous('Alert DANGEROUS'),
  newPatient('Pasien Baru (QR/Kode)'),
  lowAdherence('Kepatuhan Rendah');

  const _DoctorNotifFilter(this.label);
  final String label;

  bool matches(NotificationType type) {
    return switch (this) {
      _DoctorNotifFilter.all => true,
      _DoctorNotifFilter.dangerous =>
        type == NotificationType.dangerousInteraction,
      _DoctorNotifFilter.newPatient =>
        type == NotificationType.linkApproved ||
            type == NotificationType.linkRequest,
      _DoctorNotifFilter.lowAdherence => type == NotificationType.doseMissed,
    };
  }
}

/// Role Dokter Notifications Screen:
/// - Live Low-Adherence Patients Summary (< 75%)
/// - DANGEROUS drug interaction alerts
/// - Newly linked patients via single-use Code/QR
class DoctorNotificationsScreen extends ConsumerStatefulWidget {
  const DoctorNotificationsScreen({super.key});

  @override
  ConsumerState<DoctorNotificationsScreen> createState() =>
      _DoctorNotificationsScreenState();
}

class _DoctorNotificationsScreenState
    extends ConsumerState<DoctorNotificationsScreen> {
  _DoctorNotifFilter _filter = _DoctorNotifFilter.all;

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

  @override
  Widget build(BuildContext context) {
    final notifState = ref.watch(notificationControllerProvider);
    final doctorState = ref.watch(doctorControllerProvider);
    final lowAdherence = doctorState.lowAdherencePatients;
    final items =
        notifState.items.where((n) => _filter.matches(n.type)).toList();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Column(
        children: [
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            child: Row(
              children: [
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
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Notifikasi Dokter',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notifState.unreadCount > 0
                            ? '${notifState.unreadCount} peringatan belum dibaca'
                            : 'Semua notifikasi klinis sudah dibaca',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('doctor_mark_all_read_button'),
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
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                  ),
                  child: const Text(
                    'Tandai Dibaca',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Live Low-Adherence Patient Attention Card
          if (lowAdherence.isNotEmpty)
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
                  color: AppColors.cautionBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  border: Border.all(
                    color: AppColors.cautionAccent.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.trending_down_rounded,
                          color: AppColors.cautionAccent,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Ringkasan Pasien Kepatuhan Rendah (< 75%)',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.cautionText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...lowAdherence.map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${p.patientName} — ${p.adherenceStats.percentage.round()}% patuh (${p.adherenceStats.numerator}/${p.adherenceStats.denominator} dosis)',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.cautionText,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(doctorControllerProvider.notifier)
                                    .openPatientOnTab(p.patientId, 3);
                                context.pop();
                              },
                              child: const Text('Grafik'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Filter Chips
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: _DoctorNotifFilter.values.map((f) {
                  final selected = f == _filter;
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
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          Expanded(
            child: notifState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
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
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final tone = switch (item.type) {
                            NotificationType.dangerousInteraction =>
                              ClinicalTone.danger,
                            NotificationType.doseMissed => ClinicalTone.caution,
                            NotificationType.linkApproved => ClinicalTone.safe,
                            _ => ClinicalTone.info,
                          };

                          return InkWell(
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusLg),
                            onTap: () {
                              if (!item.isRead) {
                                ref
                                    .read(
                                      notificationControllerProvider.notifier,
                                    )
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
                                  color: item.type ==
                                          NotificationType.dangerousInteraction
                                      ? AppColors.dangerAccent
                                          .withValues(alpha: 0.45)
                                      : item.isRead
                                          ? AppColors.border
                                          : AppColors.primaryBorder,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                          label: item.type.label,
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
                                ],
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
