import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_logo.dart';
import '../../../../core/widgets/medical_disclaimer_banner.dart';
import '../providers/auth_controller.dart';

/// Mandatory Legal Compliance Gate before Registration.
/// Covers:
/// 1. Health Data Privacy Consent under Indonesian UU PDP (UU No. 27 Tahun 2022).
/// 2. Medical Disclaimer (ElderMed is NOT a substitute for doctor diagnosis).
class TermsPrivacyScreen extends ConsumerStatefulWidget {
  const TermsPrivacyScreen({
    super.key,
    this.viewOnly = false,
  });

  final bool viewOnly;

  @override
  ConsumerState<TermsPrivacyScreen> createState() => _TermsPrivacyScreenState();
}

class _TermsPrivacyScreenState extends ConsumerState<TermsPrivacyScreen> {
  bool _acceptedPrivacyUuPdp = false;
  bool _acceptedMedicalDisclaimer = false;

  bool get _canProceed => _acceptedPrivacyUuPdp && _acceptedMedicalDisclaimer;

  void _onContinueToRegister() {
    if (!_canProceed) return;
    ref.read(authControllerProvider.notifier).acceptLegalConsent();
    context.push(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Column(
        children: [
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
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
                    size: 26,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Syarat, Privasi & Medis',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.viewOnly
                            ? 'Dokumen Kepatuhan UU PDP (${AppConstants.termsVersion})'
                            : 'Langkah 1 dari 2 • Persetujuan Wajib Sebelum Daftar',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const ElderMedLogo(size: 46, onDarkHeader: true),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const MedicalDisclaimerBanner(
                    title: 'Medical Disclaimer (Penafian Medis Penting)',
                    message:
                        'ElderMed BUKAN alat diagnosis medis, BUKAN pengganti '
                        'dokter atau apoteker, dan tidak memberikan rekomendasi '
                        'dosis pribadi. Status "Tidak Ditemukan Interaksi" hanya '
                        'merujuk pada basis data aturan yang tersedia saat ini, '
                        'bukan jaminan aman secara klinis. Dalam kondisi darurat, '
                        'segera hubungi IGD atau Rumah Sakit terdekat.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _LegalDocumentCard(
                    badge: const ClinicalStatusBadge(
                      label: 'UU No. 27 Tahun 2022 (UU PDP)',
                      tone: ClinicalTone.info,
                      icon: Icons.shield_outlined,
                      compact: true,
                    ),
                    title: '1. Kebijakan Privasi & Persetujuan Data Kesehatan',
                    points: const [
                      _LegalPoint(
                        heading: 'Data Kesehatan Bersifat Spesifik',
                        detail:
                            'ElderMed memproses data profil, foto kemasan obat (1 kemasan per sesi), daftar jadwal obat, catatan kepatuhan (Tepat Waktu / Terlewat), serta kredensial STR/SIP khusus Dokter.',
                      ),
                      _LegalPoint(
                        heading: 'Kontrol Akses & Kode/QR Sekali Pakai',
                        detail:
                            'Akun Anak/Keluarga dan Dokter hanya dapat mengakses data kesehatan Orang Tua setelah mendapat persetujuan aktif melalui kode 6 digit atau QR sekali pakai yang memiliki batas waktu.',
                      ),
                      _LegalPoint(
                        heading: 'Keamanan & Retensi Gambar',
                        detail:
                            'Gambar kemasan obat disimpan secara privat hanya untuk proses verifikasi dan dibatasi masa retensinya. Data tidak diperjualbelikan kepada pihak ketiga mana pun.',
                      ),
                      _LegalPoint(
                        heading: 'Hak Subjek Data Pribadi',
                        detail:
                            'Anda berhak memperbarui data, mencabut izin tautan keluarga/dokter kapan saja, menarik persetujuan pemrosesan, serta mengajukan penghapusan akun sesuai UU PDP.',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _LegalDocumentCard(
                    badge: ClinicalStatusBadge(
                      label: 'Keselamatan Pasien',
                      tone: ClinicalTone.safe,
                      icon: Icons.verified_outlined,
                      compact: true,
                    ),
                    title: '2. Syarat & Ketentuan Penggunaan Layanan',
                    points: [
                      _LegalPoint(
                        heading: 'Konfirmasi Identitas Obat',
                        detail:
                            'Pemindaian kamera hanya memindai 1 kemasan obat per sesi. Pengguna wajib memeriksa dan mengonfirmasi nama obat, bahan aktif, dan kekuatan sediaan sebelum pemeriksaan interaksi.',
                      ),
                      _LegalPoint(
                        heading: 'Pemisahan Resep Dokter & Jadwal Mandiri',
                        detail:
                            'Jadwal yang disusun oleh Dokter terverifikasi bersifat hanya-baca (read-only) bagi Orang Tua dan Anak untuk mencegah perubahan dosis tanpa persetujuan medis.',
                      ),
                      _LegalPoint(
                        heading: 'Jendela Pengingat 15 Menit',
                        detail:
                            'Pengingat minum obat memiliki batas konfirmasi 15 menit sejak waktu jatuh tempo untuk mencatat status Tepat Waktu. Lewat dari batas tersebut akan tercatat Terlewat.',
                      ),
                      _LegalPoint(
                        heading: 'Verifikasi Kredensial Dokter',
                        detail:
                            'Pendaftaran peran Dokter mewajibkan pengisian nomor STR, nomor SIP, dan nama Rumah Sakit yang akan ditinjau oleh Admin ElderMed.',
                      ),
                    ],
                  ),
                  if (!widget.viewOnly) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Persetujuan Wajib Sebelum Mendaftar',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _ConsentCheckboxTile(
                      value: _acceptedPrivacyUuPdp,
                      title: 'Setuju Kebijakan Privasi & Data Kesehatan (UU PDP)',
                      subtitle:
                          'Saya memberikan persetujuan eksplisit kepada ElderMed untuk memproses data pribadi dan data kesehatan saya sesuai Kebijakan Privasi dan UU PDP.',
                      onChanged: (v) =>
                          setState(() => _acceptedPrivacyUuPdp = v),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _ConsentCheckboxTile(
                      value: _acceptedMedicalDisclaimer,
                      title: 'Memahami Medical Disclaimer & Syarat Ketentuan',
                      subtitle:
                          'Saya memahami bahwa ElderMed adalah pendamping pengelolaan obat dan bukan pengganti diagnosis, resep, atau konsultasi dokter.',
                      onChanged: (v) =>
                          setState(() => _acceptedMedicalDisclaimer = v),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          ),
          // Sticky Bottom Action Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            decoration: const BoxDecoration(
              color: AppColors.cardBg,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: widget.viewOnly
                  ? ElderMedButton(
                      label: 'Saya Mengerti & Kembali',
                      icon: Icons.check_circle_outline_rounded,
                      onPressed: () => context.pop(),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!_canProceed)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Centang kedua kotak persetujuan di atas agar tombol lanjut aktif.',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ElderMedButton(
                          label: 'Setuju & Lanjut ke Pendaftaran',
                          icon: Icons.arrow_forward_rounded,
                          height: AppSpacing.elderlyButtonHeight,
                          onPressed: _canProceed ? _onContinueToRegister : null,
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

class _LegalPoint {
  const _LegalPoint({required this.heading, required this.detail});
  final String heading;
  final String detail;
}

class _LegalDocumentCard extends StatelessWidget {
  const _LegalDocumentCard({
    required this.badge,
    required this.title,
    required this.points,
  });

  final Widget badge;
  final String title;
  final List<_LegalPoint> points;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          badge,
          const SizedBox(height: 10),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          ...points.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(
                      Icons.circle,
                      size: 7,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.heading,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          p.detail,
                          style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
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

class _ConsentCheckboxTile extends StatelessWidget {
  const _ConsentCheckboxTile({
    required this.value,
    required this.title,
    required this.subtitle,
    required this.onChanged,
  });

  final bool value;
  final String title;
  final String subtitle;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: value ? AppColors.softBlueBg : AppColors.cardBg,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        onTap: () => onChanged(!value),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: value ? AppColors.primary : AppColors.border,
              width: value ? 1.8 : 1.2,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: Checkbox(
                    value: value,
                    onChanged: (v) => onChanged(v ?? false),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
