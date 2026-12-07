import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/schedule_slots.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../providers/family_controller.dart';

class FamilyScheduleScreen extends ConsumerStatefulWidget {
  const FamilyScheduleScreen({super.key});

  @override
  ConsumerState<FamilyScheduleScreen> createState() =>
      _FamilyScheduleScreenState();
}

class _FamilyScheduleScreenState extends ConsumerState<FamilyScheduleScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(familyControllerProvider.notifier).loadAll(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(familyControllerProvider);
    final selected = state.selectedParent;
    final controller = ref.read(familyControllerProvider.notifier);

    final items = selected?.dailyDoseItems ?? const <DailyDoseItem>[];
    final doneCount =
        items.where((i) => i.status == DoseStatus.onTime).length;
    final missedCount =
        items.where((i) => i.status == DoseStatus.missed).length;
    final pendingCount = items.length - doneCount - missedCount;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Column(
        children: [
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.md,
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
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Jadwal Obat Orang Tua',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        selected != null
                            ? '${selected.patientName} • Pantauan resep dokter'
                            : 'Pantauan jadwal harian dari dokter',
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
                  tooltip: 'Muat Ulang Jadwal',
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                  ),
                  onPressed: controller.loadAll,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => controller.loadAll(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.parents.length > 1) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: state.parents.map((p) {
                            final active = p.patientId == selected?.patientId;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(p.patientName),
                                selected: active,
                                selectedColor: AppColors.primary,
                                backgroundColor: AppColors.cardBg,
                                side: BorderSide(
                                  color: active
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                                labelStyle: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: active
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
                    if (state.loadError != null)
                      Container(
                        padding: AppSpacing.cardPadding,
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusLg,
                          ),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              state.loadError!,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElderMedButton(
                              label: 'Muat Ulang',
                              variant: ElderMedButtonVariant.secondary,
                              height: 48,
                              onPressed: controller.loadAll,
                            ),
                          ],
                        ),
                      )
                    else if (state.isLoading && state.parents.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (selected == null)
                      Container(
                        padding: AppSpacing.cardPadding,
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusLg,
                          ),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Text(
                          'Belum ada akun Orang Tua yang terhubung. Hubungkan akun di halaman utama untuk memantau jadwal obat harian.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    else if (items.isEmpty)
                      Container(
                        padding: AppSpacing.cardPadding,
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusLg,
                          ),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Belum Ada Jadwal dari Dokter',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Jadwal harian ${selected.patientName} akan muncul di sini setelah diatur oleh dokter.',
                              style: const TextStyle(
                                fontSize: 14.5,
                                height: 1.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElderMedButton(
                              label: 'Muat Ulang Jadwal',
                              variant: ElderMedButtonVariant.secondary,
                              height: 48,
                              onPressed: controller.loadAll,
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cardBg,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusLg,
                          ),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            _StatCell(
                              label: 'Sudah Diminum',
                              value: '$doneCount',
                              color: AppColors.safeText,
                            ),
                            _StatCell(
                              label: 'Belum Diminum',
                              value: '$pendingCount',
                              color: AppColors.primaryDark,
                            ),
                            _StatCell(
                              label: 'Terlewat',
                              value: '$missedCount',
                              color: AppColors.dangerText,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      for (final period in kDosePeriods) ...[
                        if (items.any((i) => i.period == period)) ...[
                          _buildGroup(
                            period,
                            items.where((i) => i.period == period).toList(),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroup(String period, List<DailyDoseItem> group) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Text(
                period,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '(${group.length} obat)',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              for (var i = 0; i < group.length; i++) ...[
                _buildRow(group[i]),
                if (i < group.length - 1)
                  const Divider(height: 1, color: AppColors.divider),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRow(DailyDoseItem item) {
    final occ = item.occurrence;
    final (label, tone) = switch (item.status) {
      DoseStatus.onTime => ('Sudah Diminum', ClinicalTone.safe),
      DoseStatus.missed => ('Terlewat', ClinicalTone.danger),
      DoseStatus.due => ('Belum Diminum', ClinicalTone.caution),
      DoseStatus.upcoming => ('Belum Diminum', ClinicalTone.unknown),
    };
    final takenText = item.status == DoseStatus.onTime && occ?.takenAt != null
        ? 'Diminum pukul ${DateFormat('HH:mm').format(occ!.takenAt!)} WIB'
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              '${item.time} WIB',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.drugName,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.dose} • ${item.mealRule.label}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    item.notes!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (takenText != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    takenText,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.safeText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          ClinicalStatusBadge(
            label: label,
            tone: tone,
            compact: true,
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
