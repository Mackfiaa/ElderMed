import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../history/presentation/widgets/adherence_history_view.dart';
import '../providers/family_controller.dart';

/// Role Anak Medication History Screen (11_Anak_Riwayat).
class FamilyHistoryScreen extends ConsumerWidget {
  const FamilyHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(familyControllerProvider);
    final selected = state.selectedParent;
    final controller = ref.read(familyControllerProvider.notifier);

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
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Riwayat Minum Obat Orang Tua',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Pantau kepatuhan ON TIME & MISSED harian maupun bulanan',
                    style: TextStyle(fontSize: 13.5, color: Colors.white),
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
                  if (state.parents.isNotEmpty) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: state.parents.map((p) {
                          final isSelected =
                              p.patientId == selected?.patientId;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(p.patientName),
                              selected: isSelected,
                              selectedColor: AppColors.primary,
                              backgroundColor: AppColors.cardBg,
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                              onSelected: (_) =>
                                  controller.selectParent(p.patientId),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (selected == null)
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusLg),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Text(
                        'Hubungkan akun Orang Tua terlebih dahulu untuk melihat riwayat kepatuhan minum obat.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    AdherenceHistoryView(occurrences: selected.occurrences),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
