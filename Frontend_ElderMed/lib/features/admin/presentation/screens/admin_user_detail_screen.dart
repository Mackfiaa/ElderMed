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
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/user_profile.dart';
import '../providers/admin_controller.dart';

/// Admin User Detail Screen:
/// - Full biodata
/// - Doctor STR/SIP credential verification with working Approve / Reject buttons
/// - Connected Accounts list (`patient_links`)
/// - Complete Single-Use 6-Digit Code / QR history (`link_tokens`) with Aktif / Sudah Terpakai / Kedaluwarsa status
class AdminUserDetailScreen extends ConsumerWidget {
  const AdminUserDetailScreen({
    super.key,
    required this.userId,
  });

  final String userId;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    UserProfile user,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Akun Pengguna?'),
        content: Text('Hapus "${user.name}" secara permanen dari sistem?'),
        actions: [
          Row(
            children: [
              Expanded(
                child: ElderMedButton(
                  label: 'Batal',
                  variant: ElderMedButtonVariant.outline,
                  height: 46,
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElderMedButton(
                  label: 'Hapus',
                  variant: ElderMedButtonVariant.danger,
                  height: 46,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(adminControllerProvider.notifier).deleteUser(user);
      if (context.mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminControllerProvider);
    final user = state.findUserById(userId);
    final controller = ref.read(adminControllerProvider.notifier);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Pengguna')),
        body: const Center(child: Text('Data pengguna tidak ditemukan.')),
      );
    }

    final links = state.linksForUser(user.id);
    final tokens = state.tokensForUser(user.id);
    final cred = user.doctorCredential;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Column(
        children: [
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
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
                        'Detail & Pelacakan Pengguna',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${user.name} • ${user.role.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Biodata Card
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
                                'Biodata Lengkap',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            ClinicalStatusBadge(
                              label: user.isActive ? 'Akun Aktif' : 'Nonaktif',
                              tone: user.isActive
                                  ? ClinicalTone.safe
                                  : ClinicalTone.danger,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _DetailRow(label: 'ID Pengguna', value: user.id),
                        _DetailRow(label: 'Nama Lengkap', value: user.name),
                        _DetailRow(label: 'Peran', value: user.role.label),
                        _DetailRow(label: 'Email', value: user.email),
                        _DetailRow(label: 'Nomor HP', value: user.phone),
                        _DetailRow(label: 'Zona Waktu', value: user.timezone),
                        if (user.familyRelation != null)
                          _DetailRow(
                            label: 'Hubungan',
                            value: user.familyRelation!,
                          ),
                        _DetailRow(
                          label: 'Terdaftar',
                          value: DateFormat('d MMM yyyy, HH:mm')
                              .format(user.createdAt),
                        ),
                        _DetailRow(
                          label: 'Persetujuan UU PDP',
                          value: user.consentAcceptedAt != null
                              ? DateFormat('d MMM yyyy, HH:mm')
                                  .format(user.consentAcceptedAt!)
                              : 'Tercatat Sistem',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 2. Doctor STR & SIP Verification Section
                  if (cred != null) ...[
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusLg),
                        border: Border.all(color: AppColors.primaryBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Verifikasi Kredensial Dokter',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              ClinicalStatusBadge(
                                label: cred.verificationStatus.label,
                                tone: cred.verificationStatus ==
                                        DoctorVerificationStatus.verified
                                    ? ClinicalTone.safe
                                    : cred.verificationStatus ==
                                            DoctorVerificationStatus.rejected
                                        ? ClinicalTone.danger
                                        : ClinicalTone.caution,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _DetailRow(label: 'Nomor STR', value: cred.strNumber),
                          _DetailRow(label: 'Nomor SIP', value: cred.sipNumber),
                          _DetailRow(label: 'Rumah Sakit', value: cred.hospital),
                          if (cred.specialization != null)
                            _DetailRow(
                              label: 'Spesialisasi',
                              value: cred.specialization!,
                            ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ElderMedButton(
                                  key: const Key('admin_approve_doctor_button'),
                                  label: 'Approve STR/SIP',
                                  icon: Icons.verified_rounded,
                                  height: 48,
                                  onPressed: cred.verificationStatus ==
                                          DoctorVerificationStatus.verified
                                      ? null
                                      : () async {
                                          await controller.verifyDoctor(
                                            doctor: user,
                                            status: DoctorVerificationStatus
                                                .verified,
                                          );
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                            ..clearSnackBars()
                                            ..showSnackBar(
                                              SnackBar(
                                                duration: const Duration(
                                                  seconds: 2,
                                                ),
                                                backgroundColor:
                                                    AppColors.safeAccent,
                                                content: Text(
                                                  'STR/SIP ${user.name} disetujui (VERIFIED).',
                                                ),
                                              ),
                                            );
                                        },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElderMedButton(
                                  key: const Key('admin_reject_doctor_button'),
                                  label: 'Reject',
                                  icon: Icons.cancel_outlined,
                                  variant: ElderMedButtonVariant.danger,
                                  height: 48,
                                  onPressed: cred.verificationStatus ==
                                          DoctorVerificationStatus.rejected
                                      ? null
                                      : () async {
                                          await controller.verifyDoctor(
                                            doctor: user,
                                            status: DoctorVerificationStatus
                                                .rejected,
                                          );
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                            ..clearSnackBars()
                                            ..showSnackBar(
                                              SnackBar(
                                                duration: const Duration(
                                                  seconds: 2,
                                                ),
                                                backgroundColor:
                                                    AppColors.dangerAccent,
                                                content: Text(
                                                  'Verifikasi ${user.name} ditolak (REJECTED).',
                                                ),
                                              ),
                                            );
                                        },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // 3. Connected Accounts List (`patient_links`)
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
                                'Akun Terhubung',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            ClinicalStatusBadge(
                              label: '${links.length} Tautan',
                              tone: ClinicalTone.info,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (links.isEmpty)
                          Text(
                            'Belum ada akun lain yang terhubung dengan pengguna ini.',
                            style: Theme.of(context).textTheme.bodySmall,
                          )
                        else
                          ...links.map((link) {
                            final isPatientSide = link.patientId == user.id;
                            final peerName = isPatientSide
                                ? (link.linkedUserName ?? link.linkedUserId)
                                : (link.patientName ?? link.patientId);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.scaffoldBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.link_rounded,
                                    color: AppColors.primaryDark,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          peerName,
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${link.relation} • ${DateFormat("d MMM yyyy").format(link.createdAt)}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ClinicalStatusBadge(
                                    label: link.consentStatus.label,
                                    tone: link.isActive
                                        ? ClinicalTone.safe
                                        : ClinicalTone.caution,
                                    compact: true,
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 4. Single-Use 6-Digit Code & QR History (`link_tokens`)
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
                                'Riwayat Kode 6 Digit & QR Sekali Pakai',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            ClinicalStatusBadge(
                              label: '${tokens.length} Kode',
                              tone: ClinicalTone.unknown,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (tokens.isEmpty)
                          Text(
                            'Belum ada riwayat pembuatan atau pemakaian kode/QR oleh pengguna ini.',
                            style: Theme.of(context).textTheme.bodySmall,
                          )
                        else
                          ...tokens.map((tok) {
                            final ClinicalTone statusTone = tok.isValid
                                ? ClinicalTone.safe
                                : tok.isUsed
                                    ? ClinicalTone.info
                                    : ClinicalTone.danger;
                            final roleNote = tok.patientId == user.id
                                ? (tok.isUsed
                                    ? 'Dipakai oleh: ${tok.usedByUserName ?? tok.usedByUserId ?? "Akun Terhubung"}'
                                    : 'Dibuat oleh pengguna ini')
                                : 'Digunakan untuk menautkan: ${tok.patientName ?? tok.patientId}';

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.scaffoldBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.qr_code_2_rounded,
                                        color: AppColors.primaryDark,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        tok.formattedDisplayCode,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.5,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const Spacer(),
                                      ClinicalStatusBadge(
                                        label: tok.statusLabel,
                                        tone: statusTone,
                                        compact: true,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    roleNote,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Dibuat: ${DateFormat("d MMM yyyy, HH:mm").format(tok.createdAt)}'
                                    '${tok.usedAt != null ? " • Dipakai: ${DateFormat("d MMM, HH:mm").format(tok.usedAt!)}" : " • Berlaku s/d: ${DateFormat("d MMM, HH:mm").format(tok.expiresAt)}"}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  Row(
                    children: [
                      Expanded(
                        child: ElderMedButton(
                          label: 'Edit Pengguna',
                          icon: Icons.edit_outlined,
                          variant: ElderMedButtonVariant.secondary,
                          onPressed: () =>
                              context.push(AppRoutes.adminUserForm, extra: user),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElderMedButton(
                          label: 'Hapus Akun',
                          icon: Icons.delete_outline_rounded,
                          variant: ElderMedButtonVariant.danger,
                          onPressed: () => _confirmDelete(context, ref, user),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
