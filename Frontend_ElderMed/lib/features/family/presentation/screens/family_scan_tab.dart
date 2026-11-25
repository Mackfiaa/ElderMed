import '../../../../data/providers/repository_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../scan/presentation/screens/scan_medicine_screen.dart';
import '../providers/family_controller.dart';

/// Role Anak Scan Tab: reuses Stage-2 Single-Pack ScanMedicineScreen & DrugResultScreen,
/// checking interactions against the SELECTED linked parent's active schedule!
class FamilyScanTab extends ConsumerWidget {
  const FamilyScanTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(familyControllerProvider);
    final selected = state.selectedParent;
    final controller = ref.read(familyControllerProvider.notifier);

    return Column(
      children: [
        if (state.parents.isNotEmpty)
          Container(
            width: double.infinity,
            color: AppColors.primaryDark,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text(
                        'Cek untuk:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ...state.parents.map((p) {
                        final isSelected = p.patientId == selected?.patientId;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(p.patientName),
                            selected: isSelected,
                            selectedColor: Colors.white,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.16,
                            ),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                            labelStyle: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? AppColors.primaryDark
                                  : Colors.white,
                            ),
                            onSelected: (_) =>
                                controller.selectParent(p.patientId),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          child: selected == null && !ref.watch(offlineDemoProvider)
              ? const Center(
                  child: Text(
                    "Pilih pasien dengan tautan aktif sebelum memindai.",
                  ),
                )
              : ScanMedicineScreen(
                  key: ValueKey(selected?.patientId ?? 'default-parent'),
                  targetPatientId: selected?.patientId ?? 'usr-elderly-01',
                  showBackButton: false,
                ),
        ),
      ],
    );
  }
}
