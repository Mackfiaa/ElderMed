import '../widgets/link_consent_panel.dart';
import '../../../../data/providers/repository_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_logo.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/schedule.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../hospitals/presentation/widgets/partner_hospital_card.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';
import '../providers/elderly_controller.dart';
import '../widgets/single_use_link_card.dart';

/// Elderly Home Screen (05_OrangTua_Beranda) supporting both:
/// - Empty State: Partner Hospital (RS Mitra) Recommendations from MockHospitalRepository
/// - Active State: Daily schedule (Pagi 08:00, Siang 12:00, Malam 20:00) with
///   clear Resep Dokter (read-only) vs Jadwal Mandiri (edit/delete) distinction
///   plus RS Mitra access.
class ElderlyHomeScreen extends ConsumerWidget {
  const ElderlyHomeScreen({super.key});

  String _periodLabel(String localTime) {
    final hour = int.tryParse(localTime.split(':').first) ?? 8;
    if (hour < 11) return 'Pagi';
    if (hour < 15) return 'Siang';
    if (hour < 18) return 'Sore';
    return 'Malam';
  }

  void _showDoctorReadOnlyInfo(BuildContext context, Schedule schedule) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.lock_outline_rounded, color: AppColors.primary),
            SizedBox(width: 10),
            Expanded(child: Text('Jadwal Resep Dokter')),
          ],
        ),
        content: Text(
          'Jadwal ${schedule.drugName ?? "obat ini"} disusun oleh '
          '${schedule.doctorName ?? "Dokter Penanggung Jawab"} dan bersifat '
          'hanya-baca (read-only) untuk melindungi keselamatan terapi Anda. '
          'Hubungi dokter jika memerlukan penyesuaian dosis.',
          style: const TextStyle(
            fontSize: 15,
            height: 1.5,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          ElderMedButton(
            label: 'Saya Mengerti',
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteManual(
    BuildContext context,
    WidgetRef ref,
    Schedule schedule,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Jadwal Mandiri?'),
        content: Text(
          'Jadwal mandiri "${schedule.drugName ?? "Obat"}" akan dihapus dari pengingat harian Anda.',
          style: const TextStyle(fontSize: 15, height: 1.5),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: ElderMedButton(
                  label: 'Batal',
                  variant: ElderMedButtonVariant.outline,
                  height: 48,
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElderMedButton(
                  label: 'Hapus',
                  variant: ElderMedButtonVariant.danger,
                  height: 48,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref
          .read(elderlyControllerProvider.notifier)
          .deleteManualSchedule(schedule.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.primaryDark,
          content: Text('Jadwal mandiri berhasil dihapus.'),
        ),
      );
    }
  }

  void _openAccountMenu(
    BuildContext context,
    WidgetRef ref,
    ElderlyDashboardState state,
  ) {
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Pengaturan Akun Orang Tua',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                if (ref.read(offlineDemoProvider))
                  ElderMedButton(
                    label: state.previewEmptyState
                        ? 'Kembali ke Active State (Jadwal)'
                        : 'Simulasikan Empty State (User Baru)',
                    icon: Icons.swap_horiz_rounded,
                    variant: ElderMedButtonVariant.secondary,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      ref
                          .read(elderlyControllerProvider.notifier)
                          .toggleEmptyStatePreview();
                    },
                  ),
                const SizedBox(height: 10),
                ElderMedButton(
                  label: 'Syarat, Privasi (UU PDP) & Disclaimer',
                  icon: Icons.policy_outlined,
                  variant: ElderMedButtonVariant.outline,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    context.push('${AppRoutes.terms}?viewOnly=true');
                  },
                ),
                const SizedBox(height: 10),
                ElderMedButton(
                  label: 'Keluar dari Akun',
                  icon: Icons.logout_rounded,
                  variant: ElderMedButtonVariant.danger,
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await ref.read(authControllerProvider.notifier).logout();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final state = ref.watch(elderlyControllerProvider);
    final notifState = ref.watch(notificationControllerProvider);
    final controller = ref.read(elderlyControllerProvider.notifier);

    return RefreshIndicator(
      onRefresh: () async {
        if (user != null && !ref.read(offlineDemoProvider)) {
          ref.invalidate(patientLinksProvider(user.id));
        }
        await controller.loadAll();
        await ref
            .read(notificationControllerProvider.notifier)
            .loadNotifications();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            // Curved Healthcare Blue Header
            ElderMedHeader(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              child: Row(
                children: [
                  const ElderMedLogo(size: 50, onDarkHeader: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profil Orang Tua',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.name ?? 'Orang Tua ElderMed',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Notification Bell with live unread badge
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        key: const Key('elderly_notification_bell'),
                        tooltip: 'Pusat Notifikasi',
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.minTouchTarget,
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                        ),
                        onPressed: () => context.push(AppRoutes.notifications),
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      if (notifState.unreadCount > 0)
                        Positioned(
                          right: 2,
                          top: 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.dangerAccent,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              '${notifState.unreadCount}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    key: const Key('elderly_account_menu'),
                    tooltip: 'Menu Akun',
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.minTouchTarget,
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                    ),
                    onPressed: () => _openAccountMenu(context, ref, state),
                    icon: const Icon(
                      Icons.more_vert_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!ref.watch(offlineDemoProvider) && user != null)
                    LinkConsentPanel(patientId: user.id),
                  // 1. Single-Use Account Connection Card (6-Digit Code + QR)
                  SingleUseLinkCard(
                    token: state.latestToken,
                    onGenerateNew: () async {
                      await controller.generateNewSingleUseToken();
                    },
                    onSimulateUsed: !ref.watch(offlineDemoProvider)
                        ? null
                        : () async {
                            await controller.simulateTokenUsed();
                          },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 2. Quick 4-Button Elderly Navigation Bar (matches Figma 05)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _QuickActionTile(
                        icon: Icons.qr_code_scanner_rounded,
                        label: 'Scan Obat',
                        onTap: () => context.push(AppRoutes.scanMedicine),
                      ),
                      _QuickActionTile(
                        icon: Icons.add_circle_outline_rounded,
                        label: 'Jadwal',
                        onTap: () => context.push(AppRoutes.manualScheduleForm),
                      ),
                      _QuickActionTile(
                        icon: Icons.alarm_rounded,
                        label: 'Pengingat',
                        onTap: () => controller.setTabIndex(2),
                      ),
                      _QuickActionTile(
                        icon: Icons.history_rounded,
                        label: 'Riwayat',
                        onTap: () => controller.setTabIndex(3),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  if (state.isLoading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.isEmptyState) ...[
                    // ==================== EMPTY STATE ====================
                    _EmptyScheduleBanner(
                      hasHiddenDemoSchedules: state.schedules.isNotEmpty,
                      onScanTap: () => context.push(AppRoutes.scanMedicine),
                      onAddScheduleTap: () =>
                          context.push(AppRoutes.manualScheduleForm),
                      onRestoreActiveDemo: controller.toggleEmptyStatePreview,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rekomendasi Rumah Sakit Mitra',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Fasilitas kesehatan terverifikasi dengan layanan ramah lansia',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ...state.hospitals.map(
                      (hospital) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PartnerHospitalCard(hospital: hospital),
                      ),
                    ),
                  ] else ...[
                    // ==================== ACTIVE STATE ====================
                    _NextDoseHeroCard(
                      nextOccurrence: state.nextActionableOccurrence,
                      onScanTap: () => context.push(AppRoutes.scanMedicine),
                      onOpenReminderTap: () => controller.setTabIndex(2),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Daily Schedule Header + Add Manual CTA + Quick Empty-State toggle
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Jadwal Obat Hari Ini',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                '${state.schedules.length} jadwal aktif tersinkronisasi',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          key: const Key('add_manual_schedule_button'),
                          onPressed: () =>
                              context.push(AppRoutes.manualScheduleForm),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Mandiri'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Daily Schedule Cards (Resep Dokter read-only vs Jadwal Mandiri edit/delete)
                    ...state.schedules.map((schedule) {
                      final primaryTime = schedule.times.isNotEmpty
                          ? schedule.times.first.localTime
                          : '08:00';
                      final allTimesLabel = schedule.times
                          .map(
                            (t) =>
                                '${_periodLabel(t.localTime)} ${t.localTime}',
                          )
                          .join(' • ');
                      final isDoctor = schedule.source == ScheduleSource.doctor;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusLg,
                          ),
                          border: Border.all(
                            color: isDoctor
                                ? AppColors.primaryBorder
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.softBlueBg,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusPill,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.access_time_rounded,
                                        size: 15,
                                        color: AppColors.primaryDark,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        '${_periodLabel(primaryTime)} • $primaryTime',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                ClinicalStatusBadge(
                                  label: isDoctor
                                      ? 'Resep Dokter'
                                      : 'Jadwal Mandiri',
                                  tone: isDoctor
                                      ? ClinicalTone.info
                                      : ClinicalTone.safe,
                                  icon: isDoctor
                                      ? Icons.lock_outline_rounded
                                      : Icons.edit_calendar_outlined,
                                  compact: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              schedule.drugName ?? schedule.drugId,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${schedule.dose} • ${schedule.mealRule.label}',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (schedule.times.length > 1) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Jam minum: $allTimesLabel',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (schedule.notes != null &&
                                schedule.notes!.trim().isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                schedule.notes!,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.4,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            if (isDoctor)
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () =>
                                    _showDoctorReadOnlyInfo(context, schedule),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.scaffoldBg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.lock_outline_rounded,
                                        size: 16,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Read-only • Resep oleh ${schedule.doctorName ?? "Dokter"}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.info_outline_rounded,
                                        size: 17,
                                        color: AppColors.primaryDark,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              Row(
                                children: [
                                  Expanded(
                                    child: ElderMedButton(
                                      label: 'Edit',
                                      icon: Icons.edit_outlined,
                                      variant: ElderMedButtonVariant.secondary,
                                      height: 46,
                                      onPressed: () {
                                        context.push(
                                          AppRoutes.manualScheduleForm,
                                          extra: {'existingSchedule': schedule},
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElderMedButton(
                                      label: 'Hapus',
                                      icon: Icons.delete_outline_rounded,
                                      variant: ElderMedButtonVariant.danger,
                                      height: 46,
                                      onPressed: () => _confirmDeleteManual(
                                        context,
                                        ref,
                                        schedule,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      );
                    }),

                    const SizedBox(height: AppSpacing.md),

                    // Access Card to Partner Hospitals (RS Mitra) from Active State
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.softBlueBg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.local_hospital_rounded,
                                color: AppColors.primary,
                                size: 24,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Rekomendasi Rumah Sakit Mitra',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tersedia ${state.hospitals.length} rumah sakit mitra terverifikasi dengan layanan Poli Geriatri dan nomor IGD 24 jam.',
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElderMedButton(
                            key: const Key('view_partner_hospitals_button'),
                            label: 'Lihat Daftar RS Mitra',
                            icon: Icons.arrow_forward_rounded,
                            height: 48,
                            onPressed: () =>
                                context.push(AppRoutes.partnerHospitals),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (ref.watch(offlineDemoProvider))
                      Center(
                        child: TextButton.icon(
                          key: const Key('toggle_empty_state_preview'),
                          onPressed: controller.toggleEmptyStatePreview,
                          icon: const Icon(Icons.visibility_outlined, size: 17),
                          label: const Text(
                            'Pratinjau Empty State (User Baru + RS Mitra)',
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Material(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.softBlueBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: AppColors.primaryDark, size: 22),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NextDoseHeroCard extends StatelessWidget {
  const _NextDoseHeroCard({
    required this.nextOccurrence,
    required this.onScanTap,
    required this.onOpenReminderTap,
  });

  final dynamic nextOccurrence;
  final VoidCallback onScanTap;
  final VoidCallback onOpenReminderTap;

  @override
  Widget build(BuildContext context) {
    final drugLabel = nextOccurrence?.drugName as String? ?? 'Obat Harian Anda';
    final doseLabel = nextOccurrence?.dose as String? ?? '1 tablet';
    final mealLabel =
        (nextOccurrence?.mealRule as MealRule?)?.label ?? 'Sesudah Makan';

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        gradient: AppColors.primaryHeaderGradient,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lupa Kemasan Obat yang Akan Diminum?',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFFE0F2FE),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.medication_rounded,
                    color: AppColors.primaryDark,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        drugLabel,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$doseLabel • $mealLabel',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: onScanTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                    label: const Text(
                      'Scan Obat',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: onOpenReminderTap,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.alarm_rounded, size: 20),
                    label: const Text(
                      'Pengingat',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyScheduleBanner extends StatelessWidget {
  const _EmptyScheduleBanner({
    required this.hasHiddenDemoSchedules,
    required this.onScanTap,
    required this.onAddScheduleTap,
    required this.onRestoreActiveDemo,
  });

  final bool hasHiddenDemoSchedules;
  final VoidCallback onScanTap;
  final VoidCallback onAddScheduleTap;
  final VoidCallback onRestoreActiveDemo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ClinicalStatusBadge(
            label: 'Belum Ada Jadwal Obat',
            tone: ClinicalTone.info,
            icon: Icons.calendar_today_outlined,
            compact: true,
          ),
          const SizedBox(height: 10),
          Text(
            'Mulai Kelola Obat Anda dengan Mudah',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          const Text(
            'Anda belum memiliki jadwal minum obat aktif. Pindai 1 kemasan obat untuk mendengar penjelasan suara, tambah jadwal mandiri, atau konsultasi di RS Mitra di bawah.',
            style: TextStyle(
              fontSize: 14.5,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          ElderMedButton(
            label: 'Scan Kemasan Obat',
            icon: Icons.qr_code_scanner_rounded,
            height: 50,
            onPressed: onScanTap,
          ),
          const SizedBox(height: 10),
          ElderMedButton(
            label: 'Tambah Jadwal Mandiri',
            icon: Icons.add_alarm_rounded,
            variant: ElderMedButtonVariant.outline,
            height: 50,
            onPressed: onAddScheduleTap,
          ),
          if (hasHiddenDemoSchedules) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: onRestoreActiveDemo,
                child: const Text('Kembali ke Tampilan Active State (Jadwal)'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
