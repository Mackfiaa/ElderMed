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
import '../../../../domain/models/drug.dart';
import '../providers/admin_controller.dart';

/// Admin Add / Edit Drug Form Screen (20_Admin_Katalog_Obat).
/// Includes Generic, Brand, Variant, Strength, Form, Active Ingredients,
/// Benefits, Side Effects, TTS Narration Script, and Clinical Reference Source.
class AdminDrugFormScreen extends ConsumerStatefulWidget {
  const AdminDrugFormScreen({super.key, this.existingDrug});

  final Drug? existingDrug;

  @override
  ConsumerState<AdminDrugFormScreen> createState() =>
      _AdminDrugFormScreenState();
}

class _AdminDrugFormScreenState extends ConsumerState<AdminDrugFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _genericController;
  late final TextEditingController _brandController;
  late final TextEditingController _variantController;
  late final TextEditingController _strengthController;
  late final TextEditingController _formController;
  late final TextEditingController _ingredientsController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _benefitsController;
  late final TextEditingController _sideEffectsController;
  late final TextEditingController _ttsScriptController;
  late final TextEditingController _sourceController;

  bool _isSaving = false;
  bool _reviewed = false;
  bool get _isEditing => widget.existingDrug != null;

  @override
  void initState() {
    super.initState();
    final d = widget.existingDrug;
    _genericController = TextEditingController(text: d?.genericName ?? '');
    _brandController = TextEditingController(text: d?.brand ?? '');
    _variantController = TextEditingController(text: d?.variant ?? '');
    _strengthController = TextEditingController(text: d?.strength ?? '');
    _formController = TextEditingController(text: d?.form ?? 'Tablet');
    _ingredientsController = TextEditingController(
      text: d?.activeIngredients.join(', ') ?? '',
    );
    _descriptionController = TextEditingController(text: d?.description ?? '');
    _benefitsController = TextEditingController(
      text: d?.benefits.join('\n') ?? '',
    );
    _sideEffectsController = TextEditingController(
      text: d?.sideEffects.join('\n') ?? '',
    );
    _ttsScriptController = TextEditingController(text: d?.ttsScript ?? '');
    _sourceController = TextEditingController(
      text: d?.source ?? 'BPOM RI & Formularium Nasional',
    );
  }

  @override
  void dispose() {
    _genericController.dispose();
    _brandController.dispose();
    _variantController.dispose();
    _strengthController.dispose();
    _formController.dispose();
    _ingredientsController.dispose();
    _descriptionController.dispose();
    _benefitsController.dispose();
    _sideEffectsController.dispose();
    _ttsScriptController.dispose();
    _sourceController.dispose();
    super.dispose();
  }

  List<String> _splitLinesOrCommas(String raw) {
    return raw
        .split(RegExp(r'[\n,]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final drug = Drug(
        id: widget.existingDrug?.id ?? 'drug-${now.millisecondsSinceEpoch}',
        genericName: _genericController.text.trim(),
        brand: _brandController.text.trim(),
        variant: _variantController.text.trim().isEmpty
            ? null
            : _variantController.text.trim(),
        strength: _strengthController.text.trim(),
        form: _formController.text.trim(),
        activeIngredients: _splitLinesOrCommas(_ingredientsController.text),
        description: _descriptionController.text.trim(),
        benefits: _splitLinesOrCommas(_benefitsController.text),
        sideEffects: _splitLinesOrCommas(_sideEffectsController.text),
        ttsScript: _ttsScriptController.text.trim().isEmpty
            ? null
            : _ttsScriptController.text.trim(),
        source: _sourceController.text.trim(),
        verifiedAt: ref.read(offlineDemoProvider) || _reviewed ? now : null,
        version: widget.existingDrug?.version ?? 1,
      );

      final controller = ref.read(adminControllerProvider.notifier);
      if (_isEditing) {
        await controller.updateDrug(drug);
      } else {
        await controller.createDrug(drug);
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
                  ? 'Obat "${drug.displayName}" berhasil diperbarui.'
                  : 'Obat "${drug.displayName}" ditambahkan ke Master Katalog.',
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
                    _isEditing ? 'Edit Data Obat' : 'Tambah Data Obat',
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
                      ElderMedTextField(
                        label: 'Nama Generik',
                        controller: _genericController,
                        hintText: 'Contoh: Candesartan Cilexetil',
                        prefixIcon: Icons.science_outlined,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Nama generik'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Merek Obat',
                        controller: _brandController,
                        hintText: 'Contoh: Candefion / Blopress',
                        prefixIcon: Icons.medication_outlined,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Merek obat'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Varian (Opsional)',
                        controller: _variantController,
                        hintText: 'Contoh: Regular / Forte / XR',
                        prefixIcon: Icons.label_outline_rounded,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: ElderMedTextField(
                              label: 'Kekuatan Dosis',
                              controller: _strengthController,
                              hintText: '8 mg / 500 mg',
                              validator: (v) => AppValidators.requiredField(
                                v,
                                'Kekuatan dosis',
                              ),
                              isRequired: true,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElderMedTextField(
                              label: 'Bentuk Sediaan',
                              controller: _formController,
                              hintText: 'Tablet / Kapsul',
                              validator: (v) => AppValidators.requiredField(
                                v,
                                'Bentuk sediaan',
                              ),
                              isRequired: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Kandungan Aktif (pisahkan koma)',
                        controller: _ingredientsController,
                        hintText: 'Candesartan Cilexetil 8 mg',
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Kandungan aktif'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Deskripsi Singkat',
                        controller: _descriptionController,
                        hintText: 'Ringkasan golongan dan kegunaan obat...',
                        maxLines: 2,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Deskripsi obat'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Manfaat (1 poin per baris atau koma)',
                        controller: _benefitsController,
                        hintText: 'Menurunkan tekanan darah tinggi',
                        maxLines: 3,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Efek Samping Umum',
                        controller: _sideEffectsController,
                        hintText: 'Pusing ringan, rasa lelah',
                        maxLines: 3,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Teks Konten Suara / Naskah TTS (Ramah Lansia)',
                        controller: _ttsScriptController,
                        hintText: 'Naskah yang dibacakan suara TTS bahasa Indonesia...',
                        prefixIcon: Icons.record_voice_over_outlined,
                        maxLines: 3,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ElderMedTextField(
                        label: 'Sumber Referensi Klinis',
                        controller: _sourceController,
                        hintText: 'BPOM RI & Formularium Nasional',
                        prefixIcon: Icons.verified_outlined,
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
                        key: const Key('admin_save_drug_button'),
                        label: _isEditing
                            ? 'Simpan Perubahan Obat'
                            : 'Simpan Obat ke Katalog',
                        icon: Icons.check_circle_outline_rounded,
                        height: AppSpacing.elderlyButtonHeight,
                        isLoading: _isSaving,
                        onPressed: _save,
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
