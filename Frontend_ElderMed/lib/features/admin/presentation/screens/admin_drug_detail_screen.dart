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
import '../../../../domain/models/drug.dart';
import '../../../scan/presentation/providers/scan_controller.dart';
import '../providers/admin_controller.dart';

/// Admin Drug Detail Screen with full metadata, TTS audio preview, Edit, and Delete.
class AdminDrugDetailScreen extends ConsumerStatefulWidget {
  const AdminDrugDetailScreen({
    super.key,
    required this.drugId,
  });

  final String drugId;

  @override
  ConsumerState<AdminDrugDetailScreen> createState() =>
      _AdminDrugDetailScreenState();
}

class _AdminDrugDetailScreenState extends ConsumerState<AdminDrugDetailScreen> {
  late final TtsService _ttsService;
  bool _speaking = false;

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

  Future<void> _togglePreviewSpeech(Drug drug) async {
    if (_speaking) {
      await _ttsService.stop();
      if (mounted) setState(() => _speaking = false);
      return;
    }
    setState(() => _speaking = true);
    final script = drug.ttsScript?.trim().isNotEmpty == true
        ? drug.ttsScript!
        : '${drug.displayName}. ${drug.description}';
    final started = await _ttsService.speak(
      script,
      onComplete: () {
        if (mounted) setState(() => _speaking = false);
      },
      onError: (_) {
        if (mounted) setState(() => _speaking = false);
      },
    );
    if (!started && mounted) setState(() => _speaking = false);
  }

  Future<void> _confirmDelete(Drug drug) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Obat dari Katalog?'),
        content: Text(
          'Obat "${drug.displayName}" akan dihapus dari Master Katalog dan dicatat pada Audit Log.',
        ),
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
      await ref.read(adminControllerProvider.notifier).deleteDrug(drug);
      if (mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminControllerProvider);
    final drug = state.findDrugById(widget.drugId);

    if (drug == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Obat')),
        body: const Center(child: Text('Obat tidak ditemukan di katalog.')),
      );
    }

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
                        'Detail Katalog Obat',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${drug.displayName} • v${drug.version}',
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
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ClinicalStatusBadge(
                              label: drug.strength,
                              tone: ClinicalTone.info,
                              compact: true,
                            ),
                            ClinicalStatusBadge(
                              label: drug.form,
                              tone: ClinicalTone.unknown,
                              compact: true,
                            ),
                            ClinicalStatusBadge(
                              label: 'Versi ${drug.version}',
                              tone: ClinicalTone.safe,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          drug.displayName,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Generik: ${drug.genericName}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          drug.description,
                          style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Divider(),
                        const SizedBox(height: 12),
                        _ListBlock(
                          title: 'Kandungan Aktif',
                          items: drug.activeIngredients,
                        ),
                        _ListBlock(
                          title: 'Manfaat / Kegunaan',
                          items: drug.benefits,
                        ),
                        _ListBlock(
                          title: 'Efek Samping Umum',
                          items: drug.sideEffects,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Sumber Referensi: ${drug.source}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // TTS Script Preview Card
                  Container(
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: AppColors.softBlueBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.record_voice_over_rounded,
                              color: AppColors.primaryDark,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Teks Konten Suara (TTS)',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          drug.ttsScript?.trim().isNotEmpty == true
                              ? drug.ttsScript!
                              : '(Belum ada naskah TTS khusus — akan membaca deskripsi obat)',
                          style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElderMedButton(
                          label: _speaking
                              ? 'Hentikan Uji Suara TTS'
                              : 'Putar Uji Suara TTS',
                          icon: _speaking
                              ? Icons.stop_rounded
                              : Icons.volume_up_rounded,
                          height: 48,
                          onPressed: () => _togglePreviewSpeech(drug),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  Row(
                    children: [
                      Expanded(
                        child: ElderMedButton(
                          label: 'Edit Obat',
                          icon: Icons.edit_outlined,
                          variant: ElderMedButtonVariant.secondary,
                          onPressed: () =>
                              context.push(AppRoutes.adminDrugForm, extra: drug),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElderMedButton(
                          label: 'Hapus Obat',
                          icon: Icons.delete_outline_rounded,
                          variant: ElderMedButtonVariant.danger,
                          onPressed: () => _confirmDelete(drug),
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

class _ListBlock extends StatelessWidget {
  const _ListBlock({required this.title, required this.items});
  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          if (items.isEmpty)
            const Text('-', style: TextStyle(color: AppColors.textSecondary))
          else
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• $item',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
