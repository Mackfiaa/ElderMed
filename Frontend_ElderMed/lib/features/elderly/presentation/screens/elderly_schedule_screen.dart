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
import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../providers/elderly_controller.dart';

class ElderlyScheduleScreen extends ConsumerStatefulWidget {
  const ElderlyScheduleScreen({super.key});

  @override
  ConsumerState<ElderlyScheduleScreen> createState() =>
      _ElderlyScheduleScreenState();
}

class _ElderlyScheduleScreenState extends ConsumerState<ElderlyScheduleScreen> {
  final Set<String> _submittingIds = {};

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(elderlyControllerProvider.notifier).loadAll(),
    );
  }

  Future<void> _confirmDose(DailyDoseItem item) async {
    final occ = item.occurrence;
    if (occ == null || occ.isFinalized || _submittingIds.contains(occ.id)) {
      return;
    }
    setState(() => _submittingIds.add(occ.id));
    try {
      await ref.read(elderlyControllerProvider.notifier).confirmDoseOnTime(occ);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.safeAccent,
            content: Text('${item.drugName} sudah dicatat diminum.'),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _submittingIds.remove(occ.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(elderlyControllerProvider);
    final offlineDemo = ref.watch(offlineDemoProvider);
    final controller = ref.read(elderlyControllerProvider.notifier);

    final items = state.dailyDoseItems;
    final doctorNames = state.doctorSchedules
        .map((s) => s.doctorName?.trim())
        .whereType<String>()
        .where((n) => n.isNotEmpty)
        .toSet();
    final subtitle = doctorNames.length == 1
        ? 'Resep Dokter • ${doctorNames.first}'
        : 'Jadwal minum obat dari dokter';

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
                        'Jadwal Minum Obat',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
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
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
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
                    else if (state.isLoading && items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (state.isEmptyState)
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
                            const Text(
                              'Jadwal minum obat akan tampil di sini setelah diatur oleh dokter Anda. Tarik layar ke bawah atau tekan tombol di bawah untuk memuat ulang.',
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElderMedButton(
                              label: 'Muat Ulang Jadwal',
                              variant: ElderMedButtonVariant.secondary,
                              height: 50,
                              onPressed: controller.loadAll,
                            ),
                          ],
                        ),
                      )
                    else
                      ElderlyScheduleGroups(
                        items: items,
                        offlineDemo: offlineDemo,
                        submittingIds: _submittingIds,
                        onConfirm: _confirmDose,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ElderlyScheduleGroups extends StatelessWidget {
  const ElderlyScheduleGroups({
    super.key,
    required this.items,
    required this.offlineDemo,
    required this.submittingIds,
    required this.onConfirm,
  });

  final List<DailyDoseItem> items;
  final bool offlineDemo;
  final Set<String> submittingIds;
  final Future<void> Function(DailyDoseItem item) onConfirm;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final period in kDosePeriods) ...[
          if (items.any((item) => item.period == period)) ...[
            _buildGroup(
              period,
              items.where((item) => item.period == period).toList(),
              now,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }

  Widget _buildGroup(String period, List<DailyDoseItem> group, DateTime now) {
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
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '(${group.length} obat)',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        for (final item in group) ...[
          _buildCard(item, now),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildCard(DailyDoseItem item, DateTime now) {
    final occ = item.occurrence;
    final status = item.status;
    final isDone = status == DoseStatus.onTime;
    final isMissed = status == DoseStatus.missed;
    final isDue = status == DoseStatus.due;
    final isBusy = occ != null && submittingIds.contains(occ.id);
    final limit = deadlineLabel(item.time, occ);

    final inWindow = occ != null &&
        (offlineDemo ||
            (!now.isBefore(occ.dueAt) && now.isBefore(occ.deadlineAt)));
    final canConfirm = !isDone && !isMissed && inWindow && !isBusy;

    final (badgeLabel, badgeTone) = switch (status) {
      DoseStatus.onTime => ('Sudah Diminum', ClinicalTone.safe),
      DoseStatus.missed => ('Terlewat', ClinicalTone.danger),
      DoseStatus.due => ('Waktunya Minum', ClinicalTone.caution),
      DoseStatus.upcoming => ('Belum Diminum', ClinicalTone.unknown),
    };

    final reminderText = isDone
        ? (occ?.takenAt != null
            ? 'Diminum pukul ${DateFormat('HH:mm').format(occ!.takenAt!)} WIB'
            : 'Sudah dikonfirmasi tepat waktu')
        : isMissed
            ? 'Melewati batas pengingat 15 menit (batas $limit WIB)'
            : isDue
                ? 'Pengingat 15 menit aktif, konfirmasi sebelum $limit WIB'
                : 'Pengingat 15 menit setelah jadwal (batas $limit WIB)';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: isDue ? AppColors.primary : AppColors.border,
          width: isDue ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${item.time} WIB',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const Spacer(),
              ClinicalStatusBadge(
                label: badgeLabel,
                tone: badgeTone,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.drugName,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.dose} • ${item.mealRule.label}',
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              item.notes!,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            reminderText,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isDue || isDone || isMissed
                  ? FontWeight.w600
                  : FontWeight.w400,
              color: isDone
                  ? AppColors.safeText
                  : isMissed
                      ? AppColors.dangerText
                      : isDue
                          ? AppColors.cautionText
                          : AppColors.textSecondary,
            ),
          ),
          if (!isDone && !isMissed) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                key: Key('confirm_dose_${item.keyId}'),
                onPressed: canConfirm ? () => onConfirm(item) : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.safeAccent,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.unknownBg,
                  disabledForegroundColor: AppColors.textSecondary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                ),
                child: isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Sudah Diminum',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
