import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../domain/models/link_token.dart';

/// Single-Use Account Connection Card (6-Digit Code + Single-Use QR Code).
/// Once used or expired, automatically invalidates and prompts creating a new pair.
class SingleUseLinkCard extends StatelessWidget {
  const SingleUseLinkCard({
    super.key,
    required this.token,
    required this.onGenerateNew,
    required this.onSimulateUsed,
  });

  final LinkToken? token;
  final Future<void> Function() onGenerateNew;
  final Future<void> Function()? onSimulateUsed;

  Future<void> _copyCode(BuildContext context, LinkToken current) async {
    await Clipboard.setData(
      ClipboardData(text: current.displayCode ?? current.formattedDisplayCode),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primaryDark,
        content: Text(
          'Kode sekali pakai ${current.formattedDisplayCode} berhasil disalin.',
        ),
      ),
    );
  }

  Future<void> _showQrDialog(BuildContext context, LinkToken current) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.cardBg,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ClinicalStatusBadge(
                    label: 'QR Sekali Pakai • 1x Koneksi',
                    tone: ClinicalTone.info,
                    icon: Icons.verified_user_outlined,
                    compact: true,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Tunjukkan QR ke Anak atau Dokter',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'QR dan kode 6 digit ini otomatis hangus setelah berhasil digunakan untuk 1 kali koneksi akun.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(
                        color: AppColors.primaryBorder,
                        width: 1.8,
                      ),
                    ),
                    child: SizedBox(
                      width: 200,
                      height: 200,
                      child: QrImageView(
                        data:
                            current.qrPayload ??
                            'eldermed://link?code=${current.displayCode}&single_use=true',
                        version: QrVersions.auto,
                        size: 200,
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: AppColors.primaryDark,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softBlueBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Text(
                      current.formattedDisplayCode,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (onSimulateUsed != null)
                    ElderMedButton(
                      key: const Key('simulate_token_used_button'),
                      label: 'Simulasikan Kode Terpakai',
                      icon: Icons.link_off_rounded,
                      variant: ElderMedButtonVariant.secondary,
                      height: 48,
                      onPressed: () async {
                        Navigator.of(dialogContext).pop();
                        await onSimulateUsed!();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            const SnackBar(
                              duration: Duration(seconds: 2),
                              backgroundColor: AppColors.cautionAccent,
                              content: Text(
                                'Simulasi berhasil: Kode & QR telah dipakai 1x dan kini hangus. Tercatat di Pusat Notifikasi.',
                              ),
                            ),
                          );
                      },
                    ),
                  const SizedBox(height: 8),
                  ElderMedButton(
                    label: 'Tutup',
                    variant: ElderMedButtonVariant.primary,
                    height: 48,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = token;
    final isValid =
        current != null &&
        current.isValid &&
        current.displayCode != null &&
        current.qrPayload != null;
    final isUsed = current?.isUsed ?? false;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: isValid ? AppColors.primaryBorder : AppColors.border,
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.key_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Koneksi Akun Keluarga & Dokter',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              ClinicalStatusBadge(
                label: isValid
                    ? 'Sekali Pakai'
                    : isUsed
                    ? 'Hangus (Terpakai)'
                    : 'Kedaluwarsa',
                tone: isValid ? ClinicalTone.safe : ClinicalTone.danger,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isValid) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.softBlueBg,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kode 6 Digit Sekali Pakai',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          current.formattedDisplayCode,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 3,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _copyCode(context, current),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      side: const BorderSide(color: AppColors.primary),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Salin'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElderMedButton(
                    key: const Key('show_qr_button'),
                    label: 'Tampilkan QR Sekali Pakai',
                    icon: Icons.qr_code_2_rounded,
                    height: 50,
                    onPressed: () => _showQrDialog(context, current),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (onSimulateUsed != null)
              Center(
                child: TextButton.icon(
                  onPressed: () async {
                    await onSimulateUsed!();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: AppColors.cautionAccent,
                        content: Text(
                          'Kode & QR disimulasikan sudah dipakai 1x sehingga otomatis hangus.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.science_outlined, size: 16),
                  label: const Text(
                    'Simulasikan kode sudah dipakai (uji sekali pakai)',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.dangerBg,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(
                  color: AppColors.dangerAccent.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.block_rounded,
                        color: AppColors.dangerAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isUsed
                              ? 'Kode ${current?.formattedDisplayCode ?? ""} & QR Sudah Hangus'
                              : current == null || current.isValid
                              ? 'Terbitkan kode untuk menampilkan QR'
                              : 'Kode & QR Telah Kedaluwarsa',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.dangerText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Demi keamanan data kesehatan Anda, setiap kode dan QR hanya berlaku untuk 1 kali koneksi. Buat kode & QR baru untuk menghubungkan akun lain.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: AppColors.dangerText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ElderMedButton(
              key: const Key('generate_new_token_button'),
              label: 'Buat Kode & QR Baru',
              icon: Icons.refresh_rounded,
              height: AppSpacing.buttonHeight,
              onPressed: () async {
                await onGenerateNew();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                  ..clearSnackBars()
                  ..showSnackBar(
                    const SnackBar(
                      duration: Duration(seconds: 2),
                      backgroundColor: AppColors.safeAccent,
                      content: Text(
                        'Kode 6 digit & QR sekali pakai baru berhasil dibuat.',
                      ),
                    ),
                  );
              },
            ),
          ],
        ],
      ),
    );
  }
}
