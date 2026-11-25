import '../../../../data/providers/repository_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_text_field.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/drug.dart';
import '../../../../domain/models/drug_interaction_rule.dart';
import '../providers/admin_controller.dart';

/// Admin Add / Edit Drug Interaction Rule Form Screen.
/// Supports Obat A + Obat B, Severity (`SAFE`, `CAUTION`, `DANGEROUS`),
/// Clinical Rationale, Recommendation, and Reference Source.
class AdminRuleFormScreen extends ConsumerStatefulWidget {
  const AdminRuleFormScreen({super.key, this.existingRule});

  final DrugInteractionRule? existingRule;

  @override
  ConsumerState<AdminRuleFormScreen> createState() =>
      _AdminRuleFormScreenState();
}

class _AdminRuleFormScreenState extends ConsumerState<AdminRuleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _rationaleController;
  late final TextEditingController _recommendationController;
  late final TextEditingController _sourceController;

  String? _drugAId;
  String? _drugBId;
  InteractionSeverity _severity = InteractionSeverity.caution;
  String? _pairError;
  bool _isSaving = false;
  bool _reviewed = false;

  bool get _isEditing => widget.existingRule != null;

  @override
  void initState() {
    super.initState();
    final r = widget.existingRule;
    _drugAId = r?.drugAId;
    _drugBId = r?.drugBId;
    _severity = r?.severity ?? InteractionSeverity.caution;
    _rationaleController = TextEditingController(text: r?.rationale ?? '');
    _recommendationController = TextEditingController(
      text: r?.recommendation ?? '',
    );
    _sourceController = TextEditingController(
      text: r?.source ?? 'BPOM RI • Formularium Nasional',
    );
  }

  @override
  void dispose() {
    _rationaleController.dispose();
    _recommendationController.dispose();
    _sourceController.dispose();
    super.dispose();
  }

  Future<void> _save(List<Drug> drugs) async {
    FocusScope.of(context).unfocus();
    setState(() => _pairError = null);
    if (!_formKey.currentState!.validate()) return;

    if (_drugAId == null || _drugBId == null) {
      setState(
        () => _pairError = 'Pilih kedua pasangan obat (Obat A & Obat B).',
      );
      return;
    }
    if (_drugAId == _drugBId) {
      setState(() => _pairError = 'Obat A dan Obat B tidak boleh sama.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final drugA = drugs.firstWhere((d) => d.id == _drugAId);
      final drugB = drugs.firstWhere((d) => d.id == _drugBId);
      final now = DateTime.now();

      final rule = DrugInteractionRule(
        id: widget.existingRule?.id ?? 'rule-${now.millisecondsSinceEpoch}',
        drugAId: drugA.id,
        drugBId: drugB.id,
        drugAName: '${drugA.brand} (${drugA.genericName} ${drugA.strength})',
        drugBName: '${drugB.brand} (${drugB.genericName} ${drugB.strength})',
        severity: _severity,
        rationale: _rationaleController.text.trim(),
        recommendation: _recommendationController.text.trim().isEmpty
            ? null
            : _recommendationController.text.trim(),
        source: _sourceController.text.trim(),
        reviewedAt: ref.read(offlineDemoProvider) || _reviewed ? now : null,
      );

      final controller = ref.read(adminControllerProvider.notifier);
      if (_isEditing) {
        await controller.updateRule(rule);
      } else {
        await controller.createRule(rule);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.safeAccent,
            content: Text(
              _isEditing
                  ? 'Aturan interaksi berhasil diperbarui.'
                  : 'Aturan interaksi baru berhasil ditambahkan.',
            ),
          ),
        );
      context.pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final drugs = ref.watch(adminControllerProvider).drugs;
    if (_drugAId == null && drugs.isNotEmpty) _drugAId = drugs.first.id;
    if (_drugBId == null && drugs.length > 1) _drugBId = drugs[1].id;

    const severities = [
      InteractionSeverity.safe,
      InteractionSeverity.caution,
      InteractionSeverity.dangerous,
    ];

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
                  child: Text(
                    _isEditing
                        ? 'Edit Aturan Interaksi'
                        : 'Tambah Aturan Interaksi',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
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
              child: Container(
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_pairError != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.dangerBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _pairError!,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.dangerText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const Text(
                        'Obat A *',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: drugs.any((d) => d.id == _drugAId)
                            ? _drugAId
                            : null,
                        isExpanded: true,
                        items: drugs
                            .map(
                              (d) => DropdownMenuItem<String>(
                                value: d.id,
                                child: Text(
                                  '${d.displayName} (${d.genericName})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _drugAId = v),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Text(
                        'Obat B *',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: drugs.any((d) => d.id == _drugBId)
                            ? _drugBId
                            : null,
                        isExpanded: true,
                        items: drugs
                            .map(
                              (d) => DropdownMenuItem<String>(
                                value: d.id,
                                child: Text(
                                  '${d.displayName} (${d.genericName})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _drugBId = v),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Text(
                        'Tingkat Keparahan Interaksi *',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: severities.map((sev) {
                          final sel = _severity == sev;
                          final (bg, fg) = switch (sev) {
                            InteractionSeverity.safe => (
                              AppColors.safeAccent,
                              AppColors.safeText,
                            ),
                            InteractionSeverity.caution => (
                              AppColors.cautionAccent,
                              AppColors.cautionText,
                            ),
                            InteractionSeverity.dangerous => (
                              AppColors.dangerAccent,
                              AppColors.dangerText,
                            ),
                            InteractionSeverity.unknown => (
                              AppColors.unknownAccent,
                              AppColors.unknownText,
                            ),
                          };
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(() => _severity = sev),
                                child: Container(
                                  height: 46,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: sel ? bg : AppColors.scaffoldBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: sel ? bg : AppColors.border,
                                    ),
                                  ),
                                  child: Text(
                                    sev.apiValue,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: sel ? Colors.white : fg,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Alasan Klinis',
                        controller: _rationaleController,
                        hintText: 'Jelaskan mekanisme risiko interaksi secara ringkas & jelas...',
                        maxLines: 3,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Alasan klinis'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Saran / Rekomendasi Klinis',
                        controller: _recommendationController,
                        hintText:
                            'Tindakan yang disarankan bagi pasien/dokter...',
                        maxLines: 2,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Sumber Referensi',
                        controller: _sourceController,
                        hintText: 'BPOM RI • FDA Label • BNF',
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Sumber referensi'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (!ref.watch(offlineDemoProvider))
                        CheckboxListTile(
                          title: const Text(
                            'Saya telah meninjau sumber untuk data ini',
                          ),
                          value: _reviewed,
                          onChanged: (v) =>
                              setState(() => _reviewed = v ?? false),
                        ),
                      ElderMedButton(
                        key: const Key('admin_save_rule_button'),
                        label: _isEditing
                            ? 'Simpan Perubahan Aturan'
                            : 'Simpan Aturan Interaksi',
                        icon: Icons.check_circle_outline_rounded,
                        height: AppSpacing.elderlyButtonHeight,
                        isLoading: _isSaving,
                        onPressed: () => _save(drugs),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
