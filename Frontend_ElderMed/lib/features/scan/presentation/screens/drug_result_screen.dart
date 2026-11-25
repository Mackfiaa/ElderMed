import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/services/tts_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/medical_disclaimer_banner.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../providers/scan_controller.dart';

/// Reusable Drug Information, Automatic Interaction Check & Indonesian TTS Screen.
/// Used by both Role Orang Tua and Role Anak after confirming 1 medicine.
class DrugResultScreen extends ConsumerStatefulWidget {
  const DrugResultScreen({super.key, required this.result});

  final ConfirmedDrugResult result;

  @override
  ConsumerState<DrugResultScreen> createState() => _DrugResultScreenState();
}

class _DrugResultScreenState extends ConsumerState<DrugResultScreen> {
  late final TtsService _ttsService;
  bool _isSpeaking = false;
  String? _ttsFallbackNote;

  @override
  void initState() {
    super.initState();
    _ttsService = ref.read(ttsServiceProvider);
  }

  @override
  void dispose() {
    _ttsService.stop();
    super.dispose();
  }

  String _buildSpeechScript() {
    final drug = widget.result.drug;
    final interaction = widget.result.interaction;
    final baseIntro =
        drug.ttsScript ??
        '${drug.displayName}, kandungan aktif ${drug.activeIngredients.join(", ")}. ${drug.description}';

    final interactionNarration = switch (interaction.status) {
      InteractionSeverity.safe => 'Hasil pemeriksaan interaksi: Tidak ditemukan interaksi pada basis data aturan saat ini. Catatan: ini bukan jaminan aman mutlak secara klinis.',
      InteractionSeverity.caution =>
        'Perhatian interaksi obat: ${interaction.rules.isNotEmpty ? interaction.rules.first.rationale : interaction.summaryMessage}',
      InteractionSeverity.dangerous =>
        'Peringatan interaksi berbahaya! ${interaction.rules.isNotEmpty ? interaction.rules.first.rationale : interaction.summaryMessage} ${interaction.doctorAlertTriggered ? 'Peringatan tercatat di kotak masuk dokter tertaut.' : ''}',
      InteractionSeverity.unknown => 'Data interaksi belum tersedia pada basis data saat ini. Silakan konsultasikan dengan dokter atau apoteker sebelum mengonsumsi obat ini.',
    };

    return '$baseIntro $interactionNarration';
  }

  Future<void> _toggleTts() async {
    final tts = ref.read(ttsServiceProvider);
    if (_isSpeaking) {
      await tts.stop();
      if (mounted) setState(() => _isSpeaking = false);
      return;
    }

    setState(() {
      _isSpeaking = true;
      _ttsFallbackNote = null;
    });

    final started = await tts.speak(
      _buildSpeechScript(),
      onComplete: () {
        if (mounted) setState(() => _isSpeaking = false);
      },
      onError: (msg) {
        if (mounted) {
          setState(() {
            _isSpeaking = false;
            _ttsFallbackNote = msg;
          });
        }
      },
    );

    if (!started && mounted) {
      setState(() {
        _isSpeaking = false;
        _ttsFallbackNote ??= 'Pemutar suara sedang tidak tersedia. Seluruh informasi dan peringatan tetap dapat dibaca dengan jelas di layar.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final drug = widget.result.drug;
    final interaction = widget.result.interaction;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Column(
        children: [
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(12, 8, 16, 18),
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
                        'Informasi & Cek Interaksi',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        drug.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _isSpeaking ? 'Hentikan suara' : 'Putar suara',
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                  ),
                  onPressed: _toggleTts,
                  icon: Icon(
                    _isSpeaking
                        ? Icons.stop_circle_outlined
                        : Icons.volume_up_rounded,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Indonesian TTS Card (matches Figma 07_OrangTua_Informasi_Obat)
                  Container(
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryHeaderGradient,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.record_voice_over_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Penjelasan Suara (Bahasa Indonesia)',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Membacakan ringkasan obat & status interaksi',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _AudioWavePreview(isActive: _isSpeaking),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: AppSpacing.elderlyButtonHeight,
                          child: ElevatedButton.icon(
                            key: const Key('drug_result_tts_button'),
                            onPressed: _toggleTts,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primaryDark,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusMd,
                                ),
                              ),
                            ),
                            icon: Icon(
                              _isSpeaking
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              size: 26,
                            ),
                            label: Text(
                              _isSpeaking
                                  ? 'Hentikan Penjelasan Suara'
                                  : 'Putar Penjelasan Suara',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        if (_ttsFallbackNote != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _ttsFallbackNote!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 2. Automatic Interaction Check Card (4 Soft-Clinical States)
                  _InteractionStatusCard(
                    interaction: interaction,
                    comparedDrugs: widget.result.activeScheduleDrugNames,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 3. Confirmed 1 Drug Identity Details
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: AppColors.softBlueBg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.medication_rounded,
                                color: AppColors.primaryDark,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    drug.displayName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Generik: ${drug.genericName}',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ClinicalStatusBadge(
                              label: 'Dosis: ${drug.strength}',
                              tone: ClinicalTone.info,
                              compact: true,
                            ),
                            ClinicalStatusBadge(
                              label: 'Sediaan: ${drug.form}',
                              tone: ClinicalTone.unknown,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          drug.description,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 14),
                        _DetailBulletSection(
                          icon: Icons.science_outlined,
                          iconColor: AppColors.primary,
                          title: 'Kandungan Aktif',
                          items: drug.activeIngredients,
                        ),
                        const SizedBox(height: 14),
                        _DetailBulletSection(
                          icon: Icons.check_circle_outline_rounded,
                          iconColor: AppColors.safeAccent,
                          title: 'Manfaat / Kegunaan',
                          items: drug.benefits,
                        ),
                        const SizedBox(height: 14),
                        _DetailBulletSection(
                          icon: Icons.warning_amber_rounded,
                          iconColor: AppColors.cautionAccent,
                          title: 'Efek Samping Umum',
                          items: drug.sideEffects,
                        ),
                        if (drug.usageNotes != null &&
                            drug.usageNotes!.trim().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.softBlueBg,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusMd,
                              ),
                            ),
                            child: Text(
                              'Catatan Pemakaian: ${drug.usageNotes!}',
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Icon(
                              Icons.verified_outlined,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Sumber Referensi: ${drug.source}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 4. Short Medical Disclaimer
                  const MedicalDisclaimerBanner(),
                  const SizedBox(height: AppSpacing.lg),

                  // 5. Primary & Repeat Single-Pack Actions
                  ElderMedButton(
                    label: 'Tambahkan ke Jadwal',
                    icon: Icons.calendar_today_rounded,
                    height: AppSpacing.elderlyButtonHeight,
                    onPressed: () {
                      context.push(
                        AppRoutes.manualScheduleForm,
                        extra: {
                          'prefillDrug': drug,
                          'targetPatientId': widget.result.patientId,
                        },
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ElderMedButton(
                    label: 'Scan Obat Lain',
                    icon: Icons.qr_code_scanner_rounded,
                    variant: ElderMedButtonVariant.outline,
                    height: AppSpacing.buttonHeight,
                    onPressed: () {
                      ref.read(scanControllerProvider.notifier).resetSession();
                      context.pop();
                    },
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

class _InteractionStatusCard extends StatelessWidget {
  const _InteractionStatusCard({
    required this.interaction,
    required this.comparedDrugs,
  });

  final dynamic interaction;
  final List<String> comparedDrugs;

  @override
  Widget build(BuildContext context) {
    final InteractionSeverity status =
        interaction.status as InteractionSeverity;
    final (bg, accent, textColor, icon, title, subtitle) = switch (status) {
      InteractionSeverity.safe => (
        AppColors.safeBg,
        AppColors.safeAccent,
        AppColors.safeText,
        Icons.check_circle_rounded,
        'Tidak Ditemukan Interaksi',
        'Tidak ditemukan interaksi pada basis data aturan saat ini — bukan jaminan aman mutlak secara klinis.',
      ),
      InteractionSeverity.caution => (
        AppColors.cautionBg,
        AppColors.cautionAccent,
        AppColors.cautionText,
        Icons.warning_amber_rounded,
        'Perlu Perhatian',
        interaction.summaryMessage as String,
      ),
      InteractionSeverity.dangerous => (
        AppColors.dangerBg,
        AppColors.dangerAccent,
        AppColors.dangerText,
        Icons.dangerous_rounded,
        'Peringatan Interaksi Berbahaya',
        interaction.summaryMessage as String,
      ),
      InteractionSeverity.unknown => (
        AppColors.unknownBg,
        AppColors.unknownAccent,
        AppColors.unknownText,
        Icons.help_outline_rounded,
        'Data Interaksi Tidak Tersedia',
        'Data interaksi untuk kombinasi ini belum tersedia di basis data saat ini. Silakan konsultasikan dengan dokter atau apoteker.',
      ),
    };

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: accent.withValues(alpha: 0.4), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: accent, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hasil Cek Interaksi Obat',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: textColor.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (status == InteractionSeverity.dangerous &&
              interaction.doctorAlertTriggered == true) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: accent.withValues(alpha: 0.45)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.notifications_active_rounded,
                    size: 18,
                    color: AppColors.dangerAccent,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Peringatan tercatat di kotak masuk dokter tertaut',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dangerText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.5,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
          if ((interaction.rules as List).isNotEmpty) ...[
            const SizedBox(height: 12),
            ...(interaction.rules as List).map((rule) {
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (rule.drugAName != null && rule.drugBName != null)
                      Text(
                        '${rule.drugAName} + ${rule.drugBName}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      rule.rationale as String,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (rule.recommendation != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Saran: ${rule.recommendation}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
          if (comparedDrugs.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Dibandingkan dengan obat aktif di jadwal: ${comparedDrugs.join(", ")}',
              style: TextStyle(
                fontSize: 12.5,
                color: textColor.withValues(alpha: 0.85),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailBulletSection extends StatelessWidget {
  const _DetailBulletSection({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.items,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 8),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 8),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Icon(Icons.circle, size: 6, color: iconColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.45,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AudioWavePreview extends StatelessWidget {
  const _AudioWavePreview({required this.isActive});
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    const heights = [
      10.0,
      18.0,
      12.0,
      24.0,
      16.0,
      28.0,
      14.0,
      22.0,
      10.0,
      26.0,
      16.0,
      20.0,
      12.0,
      28.0,
      18.0,
      14.0,
      24.0,
      12.0,
      18.0,
      10.0,
    ];
    return SizedBox(
      height: 30,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: heights.map((h) {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 4,
            height: isActive ? h : (h * 0.55),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: isActive ? 0.95 : 0.45),
              borderRadius: BorderRadius.circular(99),
            ),
          );
        }).toList(),
      ),
    );
  }
}
