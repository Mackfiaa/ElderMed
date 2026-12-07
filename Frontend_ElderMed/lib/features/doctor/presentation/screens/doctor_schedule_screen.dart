import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../core/widgets/eldermed_text_field.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/drug.dart';
import '../../../../domain/models/schedule.dart';
import '../providers/doctor_controller.dart';

/// Role Dokter Prescription Schedule Authoring Screen (15_Dokter_Atur_Jadwal).
/// All saved schedules carry `ScheduleSource.doctor` ("Resep Dokter") and are
/// strictly read-only for Orang Tua and Anak.
class DoctorScheduleScreen extends ConsumerStatefulWidget {
  const DoctorScheduleScreen({super.key});

  @override
  ConsumerState<DoctorScheduleScreen> createState() =>
      _DoctorScheduleScreenState();
}

class _DoctorScheduleScreenState extends ConsumerState<DoctorScheduleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _doseController = TextEditingController(text: '1 tablet');
  final _notesController = TextEditingController();

  String? _selectedDrugId;
  int _frequency = 1;
  List<TimeOfDay> _times = [const TimeOfDay(hour: 8, minute: 0)];
  MealRule _mealRule = MealRule.afterMeal;
  bool _isSaving = false;

  @override
  void dispose() {
    _doseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, "0")}:${t.minute.toString().padLeft(2, "0")}';

  void _setFrequency(int count) {
    setState(() {
      _frequency = count;
      _times = switch (count) {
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

  Future<void> _pickTime(int idx) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _times[idx],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked != null) {
      setState(() => _times[idx] = picked);
    }
  }

  Future<void> _submitPrescription(
    LinkedPatientSummary patient,
    List<Drug> drugs,
  ) async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (drugs.isEmpty) return;

    final selectedDrug = drugs.firstWhere(
      (d) => d.id == _selectedDrugId,
      orElse: () => drugs.first,
    );

    setState(() => _isSaving = true);
    try {
      final sortedTimes = _times.map(_formatTime).toList()..sort();
      await ref.read(doctorControllerProvider.notifier).saveDoctorPrescription(
            patientId: patient.patientId,
            drug: selectedDrug,
            dose: _doseController.text.trim(),
            mealRule: _mealRule,
            localTimes: sortedTimes,
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );

      if (!mounted) return;
      _notesController.clear();
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            backgroundColor: AppColors.safeAccent,
            content: Text(
              'Resep Dokter "${selectedDrug.displayName}" tersimpan & sinkron (read-only bagi pasien).',
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.dangerAccent,
            content: Text(e.toString().replaceFirst('Exception: ', '')),
          ),
        );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(doctorControllerProvider);
    final patient = state.selectedPatient;
    final drugs = state.drugsCatalog;
    final controller = ref.read(doctorControllerProvider.notifier);

    if (_selectedDrugId == null && drugs.isNotEmpty) {
      _selectedDrugId = drugs.first.id;
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Atur Jadwal Resep Obat',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  patient != null
                      ? 'Pasien: ${patient.patientName} • Jadwal berlabel Resep Dokter (Read-only)'
                      : 'Pilih pasien tertaut untuk menyusun resep obat',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.white.withValues(alpha: 0.92),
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
            child: patient == null
                ? Container(
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      'Belum ada pasien tertaut. Hubungkan pasien terlebih dahulu di tab Pasien.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Patient selector chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: state.patients.map((p) {
                            final selected = p.patientId == patient.patientId;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(p.patientName),
                                selected: selected,
                                selectedColor: AppColors.primary,
                                backgroundColor: AppColors.cardBg,
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                                labelStyle: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                                onSelected: (_) =>
                                    controller.selectPatient(p.patientId),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Prescription Form Card
                      Container(
                        padding: AppSpacing.cardPadding,
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusLg),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Tambah Resep Obat',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                  ),
                                  const ClinicalStatusBadge(
                                    label: 'Resep Dokter',
                                    tone: ClinicalTone.info,
                                    icon: Icons.lock_outline_rounded,
                                    compact: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // Select Drug from Master Catalog
                              const Text(
                                'Pilih Obat dari Master Katalog *',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                key: const Key('doctor_drug_dropdown'),
                                initialValue: _selectedDrugId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  prefixIcon: Icon(
                                    Icons.medication_outlined,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                                items: drugs
                                    .map(
                                      (d) => DropdownMenuItem<String>(
                                        value: d.id,
                                        child: Text(
                                          '${d.displayName} (${d.genericName})',
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _selectedDrugId = val),
                                validator: (v) =>
                                    v == null ? 'Pilih obat terlebih dahulu.' : null,
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // Dose input
                              ElderMedTextField(
                                label: 'Dosis per Minum',
                                controller: _doseController,
                                hintText: 'Contoh: 1 tablet, 1/2 tablet, 5 ml',
                                prefixIcon: Icons.vaccines_outlined,
                                validator: (v) =>
                                    AppValidators.requiredField(v, 'Dosis'),
                                isRequired: true,
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // Frequency
                              Text(
                                'Frekuensi Harian',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [1, 2, 3].map((f) {
                                  final sel = _frequency == f;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: f < 3 ? 8 : 0,
                                      ),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: () => _setFrequency(f),
                                        child: Container(
                                          height: 48,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: sel
                                                ? AppColors.primary
                                                : AppColors.softBlueBg,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: sel
                                                  ? AppColors.primary
                                                  : AppColors.primaryBorder,
                                            ),
                                          ),
                                          child: Text(
                                            '${f}x Sehari',
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              color: sel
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
                              const SizedBox(height: AppSpacing.md),

                              // Time Pickers
                              Text(
                                'Waktu Minum Obat (Ketuk untuk Ubah)',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: List.generate(_times.length, (i) {
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _pickTime(i),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 11,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.softBlueBg,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.access_time_rounded,
                                            size: 18,
                                            color: AppColors.primaryDark,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            '${_formatTime(_times[i])} WIB',
                                            style: const TextStyle(
                                              fontSize: 15,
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
                              const SizedBox(height: AppSpacing.md),

                              // Meal Rule
                              Text(
                                'Aturan Makan',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: MealRule.values.map((r) {
                                  final sel = _mealRule == r;
                                  return ChoiceChip(
                                    label: Text(r.label),
                                    selected: sel,
                                    selectedColor: AppColors.primary,
                                    backgroundColor: AppColors.scaffoldBg,
                                    side: BorderSide(
                                      color: sel
                                          ? AppColors.primary
                                          : AppColors.border,
                                    ),
                                    labelStyle: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: sel
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                    onSelected: (_) =>
                                        setState(() => _mealRule = r),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // Doctor clinical notes
                              ElderMedTextField(
                                label: 'Catatan Dokter (Opsional)',
                                controller: _notesController,
                                hintText:
                                    'Misal: Pantau tekanan darah tiap pagi',
                                prefixIcon: Icons.medical_information_outlined,
                                maxLines: 2,
                              ),
                              const SizedBox(height: AppSpacing.lg),

                              ElderMedButton(
                                key: const Key('save_doctor_prescription_btn'),
                                label: 'Simpan Resep Dokter',
                                icon: Icons.check_circle_outline_rounded,
                                height: AppSpacing.elderlyButtonHeight,
                                isLoading: _isSaving,
                                onPressed: () =>
                                    _submitPrescription(patient, drugs),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Active Schedules Summary for Selected Patient
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Ringkasan Jadwal ${patient.patientName}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          ClinicalStatusBadge(
                            label: '${patient.schedules.length} Jadwal',
                            tone: ClinicalTone.info,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (patient.schedules.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.cardBg,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusLg),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Text(
                            'Belum ada jadwal aktif untuk pasien ini.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        ...patient.schedules.map(
                          (s) => _DoctorScheduleSummaryTile(
                            schedule: s,
                            onDeleteDoctorSchedule: s.source ==
                                    ScheduleSource.doctor
                                ? () => controller.deleteDoctorSchedule(s.id)
                                : null,
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _DoctorScheduleSummaryTile extends StatelessWidget {
  const _DoctorScheduleSummaryTile({
    required this.schedule,
    this.onDeleteDoctorSchedule,
  });

  final Schedule schedule;
  final VoidCallback? onDeleteDoctorSchedule;

  @override
  Widget build(BuildContext context) {
    final isDoctor = schedule.source == ScheduleSource.doctor;
    final timesText = schedule.times.map((t) => t.localTime).join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: isDoctor ? AppColors.primaryBorder : AppColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ClinicalStatusBadge(
                      label: isDoctor ? 'Resep Dokter' : 'Jadwal Mandiri',
                      tone: isDoctor ? ClinicalTone.info : ClinicalTone.safe,
                      compact: true,
                    ),
                    ClinicalStatusBadge(
                      label: '$timesText WIB',
                      tone: ClinicalTone.unknown,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  schedule.drugName ?? schedule.drugId,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${schedule.dose} • ${schedule.mealRule.label}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (schedule.notes != null &&
                    schedule.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Catatan: ${schedule.notes!}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onDeleteDoctorSchedule != null)
            IconButton(
              tooltip: 'Hapus Resep Dokter',
              onPressed: onDeleteDoctorSchedule,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.dangerAccent,
              ),
            ),
        ],
      ),
    );
  }
}
