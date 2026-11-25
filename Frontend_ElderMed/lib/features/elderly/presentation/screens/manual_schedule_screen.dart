import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_text_field.dart';
import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/enums/user_role.dart';
import '../../../../domain/models/drug.dart';
import '../../../../domain/models/schedule.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../providers/elderly_controller.dart';

/// Manual Schedule Input & Edit Screen for Role Orang Tua & reusable for Role Anak.
class ManualScheduleScreen extends ConsumerStatefulWidget {
  const ManualScheduleScreen({
    super.key,
    this.prefillDrug,
    this.existingSchedule,
    this.targetPatientId,
  });

  final Drug? prefillDrug;
  final Schedule? existingSchedule;
  final String? targetPatientId;

  @override
  ConsumerState<ManualScheduleScreen> createState() =>
      _ManualScheduleScreenState();
}

class _ManualScheduleScreenState extends ConsumerState<ManualScheduleScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _drugNameController;
  late final TextEditingController _doseController;
  late final TextEditingController _notesController;

  String? _selectedDrugId;
  String? _selectedDrugStrength;
  int _frequencyPerDay = 1;
  List<TimeOfDay> _selectedTimes = [const TimeOfDay(hour: 8, minute: 0)];
  MealRule _mealRule = MealRule.afterMeal;
  bool _isSaving = false;

  bool get _isEditing => widget.existingSchedule != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSchedule;
    final prefill = widget.prefillDrug;

    _selectedDrugId = existing?.drugId ?? prefill?.id;
    _selectedDrugStrength = existing?.drugStrength ?? prefill?.strength;

    _drugNameController = TextEditingController(
      text: existing?.drugName ?? prefill?.displayName ?? '',
    );
    _doseController = TextEditingController(
      text: existing?.dose ?? '1 tablet',
    );
    _notesController = TextEditingController(
      text: existing?.notes ?? '',
    );

    if (existing != null && existing.times.isNotEmpty) {
      _mealRule = existing.mealRule;
      _frequencyPerDay = existing.times.length.clamp(1, 3);
      _selectedTimes = existing.times.map(_parseLocalTime).toList();
    }
  }

  TimeOfDay _parseLocalTime(ScheduleTime st) {
    final parts = st.localTime.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '8') ?? 8;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _updateFrequency(int count) {
    setState(() {
      _frequencyPerDay = count;
      _selectedTimes = switch (count) {
        1 => [const TimeOfDay(hour: 8, minute: 0)],
        2 => [
            const TimeOfDay(hour: 8, minute: 0),
            const TimeOfDay(hour: 20, minute: 0),
          ],
        _ => [
            const TimeOfDay(hour: 8, minute: 0),
            const TimeOfDay(hour: 12, minute: 0),
            const TimeOfDay(hour: 20, minute: 0),
          ],
      };
    });
  }

  Future<void> _pickTimeSlot(int index) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTimes[index],
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTimes[index] = picked;
      });
    }
  }

  Future<void> _pickFromCatalog() async {
    final drugId = await context.push<String>(AppRoutes.manualCatalog);
    if (drugId == null || drugId.isEmpty) return;
    final drug = await ref.read(drugRepositoryProvider).getDrugById(drugId);
    if (drug == null || !mounted) return;
    setState(() {
      _selectedDrugId = drug.id;
      _selectedDrugStrength = drug.strength;
      _drugNameController.text = drug.displayName;
    });
  }

  Future<void> _saveSchedule() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final formattedTimes = _selectedTimes.map(_formatTimeOfDay).toList()
        ..sort();
      final drugName = _drugNameController.text.trim();
      final effectiveDrugId = _selectedDrugId ??
          'manual-${drugName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '-')}';

      final currentUser = ref.read(authControllerProvider).user;
      final effectivePatientId = widget.targetPatientId ??
          widget.existingSchedule?.patientId ??
          currentUser?.id ??
          'usr-elderly-01';

      if (currentUser?.role == UserRole.anak) {
        final scheduleRepo = ref.read(scheduleRepositoryProvider);
        final scheduleId = widget.existingSchedule?.id ??
            'sch-manual-${DateTime.now().millisecondsSinceEpoch}';
        final times = <ScheduleTime>[
          for (var i = 0; i < formattedTimes.length; i++)
            ScheduleTime(
              id: 'st-$scheduleId-$i',
              scheduleId: scheduleId,
              localTime: formattedTimes[i],
            ),
        ];
        final schedule = Schedule(
          id: scheduleId,
          patientId: effectivePatientId,
          drugId: effectiveDrugId,
          drugName: drugName,
          drugStrength: _selectedDrugStrength,
          source: ScheduleSource.manual,
          dose: _doseController.text.trim(),
          mealRule: _mealRule,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          startDate: DateTime.now(),
          times: times,
        );
        if (widget.existingSchedule != null) {
          await scheduleRepo.updateSchedule(schedule);
        } else {
          await scheduleRepo.createSchedule(schedule);
        }
      } else {
        await ref.read(elderlyControllerProvider.notifier).saveManualSchedule(
              existingScheduleId: widget.existingSchedule?.id,
              drugId: effectiveDrugId,
              drugName: drugName,
              drugStrength: _selectedDrugStrength,
              dose: _doseController.text.trim(),
              mealRule: _mealRule,
              localTimes: formattedTimes,
              notes: _notesController.text.trim().isEmpty
                  ? null
                  : _notesController.text.trim(),
            );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.safeAccent,
          content: Text(
            _isEditing
                ? 'Jadwal mandiri berhasil diperbarui.'
                : 'Jadwal mandiri "$drugName" berhasil ditambahkan.',
          ),
        ),
      );
      if (currentUser?.role == UserRole.anak) {
        context.go(AppRoutes.familyHome);
      } else {
        ref.read(elderlyControllerProvider.notifier).setTabIndex(0);
        context.go(AppRoutes.elderlyHome);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _drugNameController.dispose();
    _doseController.dispose();
    _notesController.dispose();
    super.dispose();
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
                      Text(
                        _isEditing
                            ? 'Edit Jadwal Mandiri'
                            : 'Tambah Jadwal Mandiri',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Atur jadwal suplemen atau obat mandiri Anda',
                        style: TextStyle(fontSize: 13.5, color: Colors.white),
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
                AppSpacing.lg,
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
                      const ClinicalStatusBadge(
                        label: 'Sumber: Jadwal Mandiri (Dapat Diedit/Hapus)',
                        tone: ClinicalTone.safe,
                        icon: Icons.edit_calendar_outlined,
                        compact: true,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Drug Name + Catalog Picker
                      ElderMedTextField(
                        label: 'Nama Obat',
                        controller: _drugNameController,
                        hintText: 'Ketik nama obat atau pilih dari katalog',
                        prefixIcon: Icons.medication_outlined,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Nama obat'),
                        isRequired: true,
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _pickFromCatalog,
                          icon: const Icon(Icons.menu_book_outlined, size: 18),
                          label: const Text('Pilih Obat dari Master Katalog'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      // Dose
                      ElderMedTextField(
                        label: 'Takaran / Dosis per Minum',
                        controller: _doseController,
                        hintText: 'Contoh: 1 tablet, 1 kapsul, 5 ml',
                        prefixIcon: Icons.vaccines_outlined,
                        validator: (v) =>
                            AppValidators.requiredField(v, 'Dosis obat'),
                        isRequired: true,
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Frequency per day (1x, 2x, 3x)
                      Text(
                        'Frekuensi Minum per Hari',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [1, 2, 3].map((freq) {
                          final selected = _frequencyPerDay == freq;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(right: freq < 3 ? 8 : 0),
                              child: InkWell(
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                                onTap: () => _updateFrequency(freq),
                                child: Container(
                                  height: 50,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.softBlueBg,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusMd,
                                    ),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.primaryBorder,
                                    ),
                                  ),
                                  child: Text(
                                    '${freq}x Sehari',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? Colors.white
                                          : AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Time slots
                      Text(
                        'Jam Minum Obat (Ketuk untuk Ubah)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: List.generate(_selectedTimes.length, (i) {
                          final t = _selectedTimes[i];
                          return InkWell(
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            onTap: () => _pickTimeSlot(i),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softBlueBg,
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusMd,
                                ),
                                border: Border.all(
                                  color: AppColors.primary,
                                  width: 1.4,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.access_time_rounded,
                                    color: AppColors.primaryDark,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${_formatTimeOfDay(t)} WIB',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Meal rule selector
                      Text(
                        'Aturan Makan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: MealRule.values.map((rule) {
                          final selected = _mealRule == rule;
                          return ChoiceChip(
                            label: Text(rule.label),
                            selected: selected,
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.scaffoldBg,
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            labelStyle: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                            onSelected: (_) => setState(() => _mealRule = rule),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Optional Notes
                      ElderMedTextField(
                        label: 'Catatan Tambahan (Opsional)',
                        controller: _notesController,
                        hintText: 'Misal: Minum dengan segelas air hangat',
                        prefixIcon: Icons.notes_rounded,
                        maxLines: 2,
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      ElderMedButton(
                        key: const Key('save_manual_schedule_button'),
                        label: _isEditing
                            ? 'Simpan Perubahan Jadwal'
                            : 'Simpan Jadwal Mandiri',
                        icon: Icons.check_circle_outline_rounded,
                        height: AppSpacing.elderlyButtonHeight,
                        isLoading: _isSaving,
                        onPressed: _saveSchedule,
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
