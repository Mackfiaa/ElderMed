import '../../../../data/providers/repository_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_logo.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../linking/presentation/widgets/connect_patient_card.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';
import '../providers/family_controller.dart';

/// Role Anak Home Screen (10_Anak_Beranda).
/// - Single-use 6-Digit Code & QR scanner linking
/// - Connected Parents list with real-time daily schedule & adherence summary
class FamilyHomeScreen extends ConsumerWidget {
  const FamilyHomeScreen({super.key});

  void _openAccountMenu(BuildContext context, WidgetRef ref) {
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
                  'Pengaturan Akun Anak / Keluarga',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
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
    final state = ref.watch(familyControllerProvider);
    final notifState = ref.watch(notificationControllerProvider);
    final controller = ref.read(familyControllerProvider.notifier);

    return RefreshIndicator(
      onRefresh: () async {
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
                  const ElderMedLogo(size: 50, onDarkHeader: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pendamping Keluarga',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Halo, ${user?.name ?? "Keluarga"}',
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
                        key: const Key('family_notification_bell'),
                        tooltip: 'Notifikasi Anak',
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.minTouchTarget,
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                        ),
                        onPressed: () => controller.setTabIndex(3),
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
                    key: const Key('family_account_menu'),
                    tooltip: 'Menu Akun',
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.minTouchTarget,
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                    ),
                    onPressed: () => _openAccountMenu(context, ref),
                    icon: const Icon(
                      Icons.more_vert_rounded,
                      color: Colors.white,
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
                  // 1. Connect Parent Card (Single-use 6-Digit Code + QR Scanner)
                  ConnectPatientCard(
                    title: 'Hubungkan Akun Orang Tua',
                    buttonLabel: 'Hubungkan Orang Tua',
                    onConnectWithCodeOrQr: (payload) async {
                      final error = await controller.connectParent(payload);
                      if (error == null && context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              duration: Duration(seconds: 2),
                              backgroundColor: AppColors.safeAccent,
                              content: Text(
                                ref.read(offlineDemoProvider)
                                    ? 'Akun Orang Tua berhasil terhubung! Kode/QR sekali pakai kini otomatis hangus.'
                                    : 'Permintaan tautan menunggu persetujuan pasien.',
                              ),
                            ),
                          );
                      }
                      return error;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // 2. Connected Parents Section Header
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Daftar Orang Tua Terhubung',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      ClinicalStatusBadge(
                        label: '${state.parents.length} Terhubung',
                        tone: ClinicalTone.info,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  if (state.isLoading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.parents.isEmpty)
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.family_restroom_rounded,
                            size: 52,
                            color: AppColors.primary,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Belum Ada Orang Tua Terhubung',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Masukkan kode 6 digit atau pindai QR sekali pakai milik Orang Tua di atas untuk mulai memantau jadwal minum obat.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...state.parents.map(
                      (parent) => _LinkedParentCard(
                        summary: parent,
                        onOpenHistory: () {
                          controller.selectParent(parent.patientId);
                          controller.setTabIndex(2);
                        },
                        onScanForParent:
                            !ref.watch(offlineDemoProvider) &&
                                !parent.link.canScan
                            ? null
                            : () {
                                controller.selectParent(parent.patientId);
                                controller.setTabIndex(1);
                              },
                        onAddManualSchedule:
                            !ref.watch(offlineDemoProvider) &&
                                !parent.link.canManageSchedules
                            ? null
                            : () {
                                context.push(
                                  AppRoutes.manualScheduleForm,
                                  extra: {'targetPatientId': parent.patientId},
                                );
                              },
                      ),
                    ),

                  const SizedBox(height: AppSpacing.sm),

                  // 3. Quick Scan Card (matches Figma 10_Anak_Beranda footer)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.softBlueBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: AppColors.primaryBorder),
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
                            Icons.qr_code_scanner_rounded,
                            color: AppColors.primary,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Scan Kemasan Obat Orang Tua',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Cek manfaat, efek samping & interaksi obat aktif',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => controller.setTabIndex(1),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(74, 46),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          child: const Text('Scan'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkedParentCard extends StatelessWidget {
  const _LinkedParentCard({
    required this.summary,
    required this.onOpenHistory,
    required this.onScanForParent,
    required this.onAddManualSchedule,
  });

  final LinkedParentSummary summary;
  final VoidCallback onOpenHistory;
  final VoidCallback? onScanForParent;
  final VoidCallback? onAddManualSchedule;

  @override
  Widget build(BuildContext context) {
    final today = summary.todayOccurrences;
    final allDone =
        summary.totalToday > 0 && summary.completedToday == summary.totalToday;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.softBlueBg,
                child: Text(
                  summary.patientName.isNotEmpty
                      ? summary.patientName.substring(0, 1)
                      : 'O',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.patientName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${summary.link.relation} • ${summary.schedules.length} jadwal aktif',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: allDone ? AppColors.safeBg : AppColors.softBlueBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: allDone
                        ? AppColors.safeAccent.withValues(alpha: 0.35)
                        : AppColors.primaryBorder,
                  ),
                ),
                child: Text(
                  '${summary.completedToday}/${summary.totalToday}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: allDone ? AppColors.safeText : AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Today's real-time synchronized schedule pills (Doctor read-only vs Manual)
          if (today.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'Belum ada jadwal minum obat hari ini.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            ...today.map((occ) {
              final (tone, statusLabel) = switch (occ.status) {
                DoseStatus.onTime => (ClinicalTone.safe, 'ON TIME'),
                DoseStatus.missed => (ClinicalTone.danger, 'MISSED'),
                DoseStatus.due => (ClinicalTone.caution, 'Waktunya'),
                DoseStatus.upcoming => (ClinicalTone.unknown, 'Nanti'),
              };
              final isDoctor = occ.source == ScheduleSource.doctor;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Text(
                      DateFormat('HH:mm').format(occ.dueAt),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            occ.drugName ?? 'Obat',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Row(
                            children: [
                              if (isDoctor)
                                const Padding(
                                  padding: EdgeInsets.only(right: 4),
                                  child: Icon(
                                    Icons.lock_outline_rounded,
                                    size: 12,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              Flexible(
                                child: Text(
                                  isDoctor
                                      ? 'Resep Dokter (Read-only)'
                                      : 'Jadwal Mandiri',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ClinicalStatusBadge(
                      label: statusLabel,
                      tone: tone,
                      compact: true,
                    ),
                  ],
                ),
              );
            }),

          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElderMedButton(
                  label: 'Riwayat',
                  icon: Icons.history_rounded,
                  variant: ElderMedButtonVariant.secondary,
                  height: 46,
                  onPressed: onOpenHistory,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElderMedButton(
                  label: 'Scan Obat',
                  icon: Icons.qr_code_scanner_rounded,
                  variant: ElderMedButtonVariant.primary,
                  height: 46,
                  onPressed: onScanForParent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: onAddManualSchedule,
              icon: const Icon(Icons.add_alarm_rounded, size: 17),
              label: const Text('Tambah Jadwal Mandiri Orang Tua'),
            ),
          ),
        ],
      ),
    );
  }
}
