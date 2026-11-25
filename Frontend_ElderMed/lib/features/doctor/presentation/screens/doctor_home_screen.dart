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
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../linking/presentation/widgets/connect_patient_card.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';
import '../providers/doctor_controller.dart';

/// Role Dokter Home Screen (14_Dokter_Beranda_Pasien).
/// - Connect Patient via single-use QR or 6-digit code
/// - Linked patients list with adherence percentage & DANGEROUS interaction alert badge
class DoctorHomeScreen extends ConsumerWidget {
  const DoctorHomeScreen({super.key});

  void _openAccountMenu(BuildContext context, WidgetRef ref) {
    final cred = ref.read(authControllerProvider).user?.doctorCredential;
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
                  'Profil & Kredensial Dokter',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (cred != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.softBlueBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: Text(
                      'STR: ${cred.strNumber}\nSIP: ${cred.sipNumber}\nRS: ${cred.hospital}\nStatus: ${cred.verificationStatus.label}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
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
    final state = ref.watch(doctorControllerProvider);
    final notifState = ref.watch(notificationControllerProvider);
    final controller = ref.read(doctorControllerProvider.notifier);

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
                          user?.doctorCredential?.hospital ??
                              'Dokter Mitra ElderMed',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.name ?? 'Dokter ElderMed',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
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
                        key: const Key('doctor_notification_bell'),
                        tooltip: 'Notifikasi Dokter',
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.minTouchTarget,
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                        ),
                        onPressed: () =>
                            context.push(AppRoutes.doctorNotifications),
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
                    key: const Key('doctor_account_menu'),
                    tooltip: 'Profil & Keluar',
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
                  // 1. Connect New Patient Card (Single-use 6-Digit Code + QR Scanner)
                  ConnectPatientCard(
                    title: 'Hubungkan Pasien Baru',
                    buttonLabel: 'Hubungkan Pasien',
                    onConnectWithCodeOrQr: (payload) async {
                      final error = await controller.connectPatient(payload);
                      if (error == null && context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              duration: Duration(seconds: 2),
                              backgroundColor: AppColors.safeAccent,
                              content: Text(
                                ref.read(offlineDemoProvider)
                                    ? 'Pasien berhasil ditautkan! Token sekali pakai otomatis hangus.'
                                    : 'Permintaan tautan menunggu persetujuan pasien.',
                              ),
                            ),
                          );
                      }
                      return error;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // 2. Active Patients List
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Daftar Pasien Aktif',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      ClinicalStatusBadge(
                        label: '${state.patients.length} Pasien',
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
                  else if (state.patients.isEmpty)
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Text(
                        'Belum ada pasien terhubung. Gunakan Kode 6 Digit atau Scan QR Sekali Pakai di atas.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    ...state.patients.map(
                      (p) => _DoctorPatientCard(
                        summary: p,
                        onAturJadwal: () =>
                            controller.openPatientOnTab(p.patientId, 1),
                        onRiwayat: () =>
                            controller.openPatientOnTab(p.patientId, 2),
                        onGrafik: () =>
                            controller.openPatientOnTab(p.patientId, 3),
                        onAlertTap: () =>
                            context.push(AppRoutes.doctorNotifications),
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

class _DoctorPatientCard extends StatelessWidget {
  const _DoctorPatientCard({
    required this.summary,
    required this.onAturJadwal,
    required this.onRiwayat,
    required this.onGrafik,
    required this.onAlertTap,
  });

  final LinkedPatientSummary summary;
  final VoidCallback onAturJadwal;
  final VoidCallback onRiwayat;
  final VoidCallback onGrafik;
  final VoidCallback onAlertTap;

  @override
  Widget build(BuildContext context) {
    final stats = summary.adherenceStats;
    final ClinicalTone adherenceTone = !stats.hasData
        ? ClinicalTone.unknown
        : stats.percentage >= 80
        ? ClinicalTone.safe
        : stats.percentage >= 60
        ? ClinicalTone.caution
        : ClinicalTone.danger;

    final adherenceLabel = stats.hasData
        ? '${stats.percentage.round()}% Patuh'
        : 'Belum Ada Data';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: summary.hasDangerousAlert
              ? AppColors.dangerAccent.withValues(alpha: 0.45)
              : AppColors.border,
          width: summary.hasDangerousAlert ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: AppColors.softBlueBg,
                child: Text(
                  summary.patientName.isNotEmpty
                      ? summary.patientName.substring(0, 1)
                      : 'P',
                  style: const TextStyle(
                    fontSize: 18,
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
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${summary.schedules.length} jadwal obat aktif',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              ClinicalStatusBadge(
                label: adherenceLabel,
                tone: adherenceTone,
                compact: true,
              ),
            ],
          ),
          if (summary.hasDangerousAlert) ...[
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onAlertTap,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.dangerAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_rounded,
                      color: AppColors.dangerAccent,
                      size: 19,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Alert Interaksi DANGEROUS • Ketuk untuk tinjau',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dangerText,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.dangerText,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CompactActionBtn(
                  label: 'Atur Jadwal',
                  primary: true,
                  onTap: onAturJadwal,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactActionBtn(
                  label: 'Riwayat',
                  primary: false,
                  onTap: onRiwayat,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactActionBtn(
                  label: 'Grafik',
                  primary: false,
                  onTap: onGrafik,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactActionBtn extends StatelessWidget {
  const _CompactActionBtn({
    required this.label,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: primary ? AppColors.primary : AppColors.softBlueBg,
          foregroundColor: primary ? Colors.white : AppColors.primaryDark,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: primary
                ? BorderSide.none
                : const BorderSide(color: AppColors.primaryBorder),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
