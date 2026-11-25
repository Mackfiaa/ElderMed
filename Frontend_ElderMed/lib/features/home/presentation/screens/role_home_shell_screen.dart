import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_logo.dart';
import '../../../../core/widgets/medical_disclaimer_banner.dart';
import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/enums/user_role.dart';
import '../../../../domain/models/models.dart';
import '../../../auth/presentation/providers/auth_controller.dart';

/// Aggregated Stage-1 snapshot verifying all Mock Repositories & 12 Models.
class _Stage1Snapshot {
  const _Stage1Snapshot({
    required this.hospitals,
    required this.drugsCount,
    required this.rulesCount,
    required this.schedulesCount,
    required this.notificationsCount,
    required this.auditLogsCount,
    required this.activeToken,
  });

  final List<PartnerHospital> hospitals;
  final int drugsCount;
  final int rulesCount;
  final int schedulesCount;
  final int notificationsCount;
  final int auditLogsCount;
  final LinkToken? activeToken;
}

final _stage1SnapshotProvider =
    FutureProvider.family<_Stage1Snapshot, UserProfile>((ref, user) async {
      final hospitals = await ref
          .read(partnerHospitalRepositoryProvider)
          .getPartnerHospitals();
      final drugs = await ref.read(drugRepositoryProvider).getDrugs();
      final rules = await ref.read(interactionRepositoryProvider).getAllRules();
      final schedules = await ref
          .read(scheduleRepositoryProvider)
          .getSchedules('usr-elderly-01');
      final notifications = await ref
          .read(notificationRepositoryProvider)
          .getNotifications(user.id);
      final logs = await ref.read(auditLogRepositoryProvider).getAuditLogs();
      final token = await ref
          .read(patientLinkRepositoryProvider)
          .getActiveToken('usr-elderly-01');

      return _Stage1Snapshot(
        hospitals: hospitals,
        drugsCount: drugs.length,
        rulesCount: rules.length,
        schedulesCount: schedules.length,
        notificationsCount: notifications.length,
        auditLogsCount: logs.length,
        activeToken: token,
      );
    });

/// Stage-1 Authenticated Role Landing Shell.
/// Ensures all 4 Demo Login roles and 3 Registration roles land on an
/// interactive, elderly-accessible screen with working navigation & logout.
class RoleHomeShellScreen extends ConsumerWidget {
  const RoleHomeShellScreen({
    super.key,
    required this.role,
  });

  final UserRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final snapshotAsync = ref.watch(_stage1SnapshotProvider(user));

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            ElderMedHeader(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const ElderMedLogo(size: 52, onDarkHeader: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Beranda ${role.label}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.name,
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
                      IconButton(
                        tooltip: 'Keluar dari Akun',
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.minTouchTarget,
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                        ),
                        onPressed: () async {
                          await ref
                              .read(authControllerProvider.notifier)
                              .logout();
                        },
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _RoleHeaderTag(
                        icon: Icons.verified_user_outlined,
                        text: 'Peran: ${role.label}',
                      ),
                      _RoleHeaderTag(
                        icon: Icons.schedule_rounded,
                        text: 'Zona Waktu: ${user.timezone}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Account & Credentials Summary Card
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ringkasan Akun Terautentikasi',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            const ClinicalStatusBadge(
                              label: 'Aktif',
                              tone: ClinicalTone.safe,
                              icon: Icons.check_circle_outline_rounded,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _ProfileMetaRow(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          value: user.email,
                        ),
                        const SizedBox(height: 8),
                        _ProfileMetaRow(
                          icon: Icons.phone_android_rounded,
                          label: 'Nomor HP',
                          value: user.phone,
                        ),
                        if (user.familyRelation != null) ...[
                          const SizedBox(height: 8),
                          _ProfileMetaRow(
                            icon: Icons.family_restroom_rounded,
                            label: 'Hubungan',
                            value: user.familyRelation!,
                          ),
                        ],
                        if (user.doctorCredential != null) ...[
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Kredensial Praktik Dokter',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              ClinicalStatusBadge(
                                label: user.doctorCredential!
                                    .verificationStatus.label,
                                tone: user.doctorCredential!.verificationStatus ==
                                        DoctorVerificationStatus.verified
                                    ? ClinicalTone.safe
                                    : user.doctorCredential!
                                                .verificationStatus ==
                                            DoctorVerificationStatus.rejected
                                        ? ClinicalTone.danger
                                        : ClinicalTone.caution,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _ProfileMetaRow(
                            icon: Icons.assignment_ind_outlined,
                            label: 'Nomor STR',
                            value: user.doctorCredential!.strNumber,
                          ),
                          const SizedBox(height: 6),
                          _ProfileMetaRow(
                            icon: Icons.medical_information_outlined,
                            label: 'Nomor SIP',
                            value: user.doctorCredential!.sipNumber,
                          ),
                          const SizedBox(height: 6),
                          _ProfileMetaRow(
                            icon: Icons.local_hospital_outlined,
                            label: 'Rumah Sakit',
                            value: user.doctorCredential!.hospital,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Soft-Clinical Status Palette Showcase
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
                          'Standar Status Klinis Lembut (Soft-Clinical)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sistem warna ramah lansia tanpa warna neon menyilaukan.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        const Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ClinicalStatusBadge(
                              label: 'Safe • Tepat Waktu',
                              tone: ClinicalTone.safe,
                              icon: Icons.check_circle_outline_rounded,
                            ),
                            ClinicalStatusBadge(
                              label: 'Caution • Perhatian',
                              tone: ClinicalTone.caution,
                              icon: Icons.warning_amber_rounded,
                            ),
                            ClinicalStatusBadge(
                              label: 'Danger • Terlewat',
                              tone: ClinicalTone.danger,
                              icon: Icons.error_outline_rounded,
                            ),
                            ClinicalStatusBadge(
                              label: 'Unknown • Netral',
                              tone: ClinicalTone.unknown,
                              icon: Icons.help_outline_rounded,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Live Repository & Partner Hospital Preview
                  snapshotAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (err, _) => Text('Gagal memuat data mock: $err'),
                    data: (snap) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: AppSpacing.cardPadding,
                          decoration: BoxDecoration(
                            color: AppColors.cardBg,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusLg),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pondasi Data & Mock Repository Siap',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '12 Data Model & kontrak FastAPI/Supabase aktif (Tahap 1).',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _MetricPill(
                                    label: 'Katalog Obat',
                                    value: '${snap.drugsCount} item',
                                  ),
                                  _MetricPill(
                                    label: 'Aturan Interaksi',
                                    value: '${snap.rulesCount} aturan',
                                  ),
                                  _MetricPill(
                                    label: 'Jadwal Aktif',
                                    value: '${snap.schedulesCount} jadwal',
                                  ),
                                  _MetricPill(
                                    label: 'Notifikasi',
                                    value: '${snap.notificationsCount} pesan',
                                  ),
                                  _MetricPill(
                                    label: 'RS Mitra',
                                    value: '${snap.hospitals.length} RS',
                                  ),
                                  _MetricPill(
                                    label: 'Audit Log',
                                    value: '${snap.auditLogsCount} entri',
                                  ),
                                ],
                              ),
                              if (role == UserRole.orangTua &&
                                  snap.activeToken != null) ...[
                                const SizedBox(height: 14),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.softBlueBg,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusMd,
                                    ),
                                    border: Border.all(
                                      color: AppColors.primaryBorder,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.qr_code_2_rounded,
                                        color: AppColors.primaryDark,
                                        size: 32,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Kode Tautan Sekali Pakai (6 Digit + QR)',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primaryDark,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              snap.activeToken!
                                                  .formattedDisplayCode,
                                              style: const TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 2,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        // Partner Hospitals (RS Mitra) Preview
                        Container(
                          padding: AppSpacing.cardPadding,
                          decoration: BoxDecoration(
                            color: AppColors.cardBg,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusLg),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.local_hospital_rounded,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Rekomendasi RS Mitra Terdekat',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Siap digunakan pada Empty State dan direktori pendaftaran Dokter.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              ...snap.hospitals.take(2).map(
                                    (h) => Container(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.scaffoldBg,
                                        borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusMd,
                                        ),
                                        border: Border.all(
                                          color: AppColors.border,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            h.name,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${h.address} • ${h.phone}',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const MedicalDisclaimerBanner(),
                  const SizedBox(height: AppSpacing.lg),

                  // Quick Role Switcher for Testing
                  Text(
                    'Uji Ganti Peran Cepat',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: UserRole.values.map((targetRole) {
                      final isCurrent = targetRole == role;
                      return ChoiceChip(
                        label: Text(targetRole.shortLabel),
                        selected: isCurrent,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.cardBg,
                        side: BorderSide(
                          color:
                              isCurrent ? AppColors.primary : AppColors.border,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isCurrent
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                        onSelected: isCurrent
                            ? null
                            : (_) async {
                                await ref
                                    .read(authControllerProvider.notifier)
                                    .demoLogin(targetRole);
                              },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ElderMedButton(
                    label: 'Tinjau Syarat & Kebijakan Privasi (UU PDP)',
                    icon: Icons.policy_outlined,
                    variant: ElderMedButtonVariant.secondary,
                    onPressed: () {
                      context.push('${AppRoutes.terms}?viewOnly=true');
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ElderMedButton(
                    label: 'Keluar dari Akun',
                    icon: Icons.logout_rounded,
                    variant: ElderMedButtonVariant.danger,
                    onPressed: () async {
                      await ref.read(authControllerProvider.notifier).logout();
                    },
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

class _RoleHeaderTag extends StatelessWidget {
  const _RoleHeaderTag({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMetaRow extends StatelessWidget {
  const _ProfileMetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: AppColors.primaryDark),
        const SizedBox(width: 10),
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.softBlueBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}
