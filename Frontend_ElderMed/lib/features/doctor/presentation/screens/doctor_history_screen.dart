import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../history/presentation/widgets/adherence_history_view.dart';
import '../providers/doctor_controller.dart';

/// Role Dokter Patient Adherence History Screen (16_Dokter_Riwayat).
class DoctorHistoryScreen extends ConsumerWidget {
  const DoctorHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(doctorControllerProvider);
    final patient = state.selectedPatient;
    final controller = ref.read(doctorControllerProvider.notifier);

    return RefreshIndicator(
      onRefresh: () => controller.loadAll(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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
                    'Riwayat Kepatuhan Pasien',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    patient != null
                        ? '${patient.patientName} • Evaluasi Ketepatan Waktu (ON TIME / MISSED)'
                        : 'Pilih pasien untuk melihat riwayat',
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.patients.isNotEmpty) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: state.patients.map((p) {
                          final selected = p.patientId == patient?.patientId;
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
                  ],
                  if (patient == null)
                    const Center(child: Text('Belum ada pasien tertaut.'))
                  else
                    AdherenceHistoryView(occurrences: patient.occurrences),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
