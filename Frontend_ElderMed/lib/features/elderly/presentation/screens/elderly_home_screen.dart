import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/schedule_slots.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_logo.dart';
import '../../../../data/providers/repository_providers.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../hospitals/presentation/widgets/partner_hospital_card.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';
import '../providers/elderly_controller.dart';
import '../widgets/link_consent_panel.dart';
import '../widgets/single_use_link_card.dart';
import 'elderly_schedule_screen.dart';

class ElderlyHomeScreen extends ConsumerStatefulWidget {
  const ElderlyHomeScreen({super.key});

  @override
  ConsumerState<ElderlyHomeScreen> createState() => _ElderlyHomeScreenState();
}

class _ElderlyHomeScreenState extends ConsumerState<ElderlyHomeScreen> {
  final Set<String> _submittingIds = {};

  Future<void> _confirmDose(DailyDoseItem item) async {
    final occ = item.occurrence;
    if (occ == null || occ.isFinalized || _submittingIds.contains(occ.id)) {
      return;
    }
    setState(() => _submittingIds.add(occ.id));
    try {
      await ref.read(elderlyControllerProvider.notifier).confirmDoseOnTime(occ);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.safeAccent,
            content: Text('${item.drugName} sudah dicatat diminum.'),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _submittingIds.remove(occ.id));
    }
  }

  void _openAccountMenu(BuildContext context, ElderlyDashboardState state) {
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
                  'Pengaturan Akun',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                if (ref.read(offlineDemoProvider)) ...[
                  ElderMedButton(
                    label: state.previewEmptyState
                        ? 'Tampilkan Jadwal Aktif'
                        : 'Lihat Tampilan Belum Ada Jadwal',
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
                ],
                ElderMedButton(
                  label: 'Syarat, Privasi & Disclaimer',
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
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final state = ref.watch(elderlyControllerProvider);
    final notifState = ref.watch(notificationControllerProvider);
    final offlineDemo = ref.watch(offlineDemoProvider);
    final controller = ref.read(elderlyControllerProvider.notifier);

    final schedules = state.doctorSchedules;
    final items = state.dailyDoseItems;
    final doctorNames = schedules
        .map((s) => s.doctorName?.trim())
        .whereType<String>()
        .where((n) => n.isNotEmpty)
        .toSet();
    final doctorSubtitle = doctorNames.length == 1
        ? 'Resep Dokter • ${doctorNames.first}'
        : 'Resep Dokter • ${items.length} jadwal minum hari ini';

    return RefreshIndicator(
      onRefresh: () async {
        if (user != null && !offlineDemo) {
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
            ElderMedHeader(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              child: Row(
                children: [
                  const ElderMedLogo(size: 50),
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
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        key: const Key('elderly_notification_bell'),
                        tooltip: 'Notifikasi',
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
                    onPressed: () => _openAccountMenu(context, state),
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
                  if (!offlineDemo && user != null)
                    LinkConsentPanel(patientId: user.id),
                  SingleUseLinkCard(
                    token: state.latestToken,
                    onGenerateNew: () async {
                      await controller.generateNewSingleUseToken();
                    },
                    onSimulateUsed: !offlineDemo
                        ? null
                        : () async {
                            await controller.simulateTokenUsed();
                          },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Row(
                    children: [
                      _QuickActionTile(
                        key: const Key('elderly_menu_schedule'),
                        icon: Icons.calendar_today_rounded,
                        label: 'Jadwal Obat',
                        onTap: () => context.push(AppRoutes.elderlySchedule),
                      ),
                      const SizedBox(width: 10),
                      _QuickActionTile(
                        icon: Icons.qr_code_scanner_rounded,
                        label: 'Scan Obat',
                        onTap: () => context.push(AppRoutes.scanMedicine),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _QuickActionTile(
                        icon: Icons.alarm_rounded,
                        label: 'Pengingat',
                        onTap: () => controller.setTabIndex(2),
                      ),
                      const SizedBox(width: 10),
                      _QuickActionTile(
                        icon: Icons.history_rounded,
                        label: 'Riwayat',
                        onTap: () => controller.setTabIndex(3),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  if (state.isLoading && items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.isEmptyState) ...[
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Belum Ada Jadwal dari Dokter',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Jadwal minum obat Anda akan muncul di sini setelah diatur oleh dokter. Tarik layar ke bawah untuk memuat ulang atau pindai kemasan obat.',
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElderMedButton(
                            label: 'Scan Kemasan Obat',
                            icon: Icons.qr_code_scanner_rounded,
                            height: 52,
                            onPressed: () =>
                                context.push(AppRoutes.scanMedicine),
                          ),
                          const SizedBox(height: 8),
                          ElderMedButton(
                            label: 'Muat Ulang Jadwal',
                            variant: ElderMedButtonVariant.secondary,
                            height: 48,
                            onPressed: controller.loadAll,
                          ),
                          if (items.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Center(
                              child: TextButton(
                                onPressed: controller.toggleEmptyStatePreview,
                                child: const Text('Kembali ke Daftar Jadwal'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const Text(
                      'Rekomendasi Rumah Sakit Mitra',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Fasilitas kesehatan terverifikasi dengan layanan ramah lansia',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ...state.hospitals.map(
                      (hospital) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PartnerHospitalCard(hospital: hospital),
                      ),
                    ),
                  ] else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Jadwal Minum Obat Hari Ini',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                doctorSubtitle,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              context.push(AppRoutes.elderlySchedule),
                          child: const Text('Lihat Semua'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    ElderlyScheduleGroups(
                      items: items,
                      offlineDemo: offlineDemo,
                      submittingIds: _submittingIds,
                      onConfirm: _confirmDose,
                    ),

                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rekomendasi Rumah Sakit Mitra',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tersedia ${state.hospitals.length} rumah sakit mitra dengan layanan Poli Geriatri dan IGD 24 jam.',
                            style: const TextStyle(
                              fontSize: 14.5,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElderMedButton(
                            key: const Key('view_partner_hospitals_button'),
                            label: 'Lihat Daftar RS Mitra',
                            variant: ElderMedButtonVariant.secondary,
                            height: 48,
                            onPressed: () =>
                                context.push(AppRoutes.partnerHospitals),
                          ),
                        ],
                      ),
                    ),
                    if (offlineDemo) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Center(
                        child: TextButton(
                          key: const Key('toggle_empty_state_preview'),
                          onPressed: controller.toggleEmptyStatePreview,
                          child: const Text(
                            'Lihat Tampilan Belum Ada Jadwal & RS Mitra',
                          ),
                        ),
                      ),
                    ],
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
    super.key,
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
      child: Material(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primaryDark, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
