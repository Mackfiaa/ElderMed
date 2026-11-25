import '../../../../data/providers/repository_providers.dart';

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/dose_occurrence.dart';
import '../providers/doctor_controller.dart';

enum _StatsRange {
  daily('Harian', 'Hari Ini'),
  weekly('Mingguan', '7 Hari Terakhir'),
  monthly('Bulanan', '4 Minggu Terakhir');

  const _StatsRange(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

class _BarBucket {
  const _BarBucket({
    required this.label,
    required this.onTime,
    required this.missed,
  });

  final String label;
  final int onTime;
  final int missed;
  int get total => onTime + missed;
}

/// Role Dokter Adherence Statistics Screen (17_Dokter_Statistik) using `fl_chart`.
/// - Ring / Donut Chart (`PieChart`): ON TIME / (ON TIME + MISSED) * 100%
/// - Bar Chart (`BarChart`): Daily / Weekly / Monthly comparison with clean non-overlapping labels
/// - Calm Empty State when no finalized due doses exist in the selected range
class DoctorStatsScreen extends ConsumerStatefulWidget {
  const DoctorStatsScreen({super.key});

  @override
  ConsumerState<DoctorStatsScreen> createState() => _DoctorStatsScreenState();
}

class _DoctorStatsScreenState extends ConsumerState<DoctorStatsScreen> {
  _StatsRange _range = _StatsRange.weekly;
  bool _previewEmptyState = false;

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  List<DoseOccurrence> _filterFinalizedForRange(List<DoseOccurrence> all) {
    final now = DateTime.now();
    final today = _dateOnly(now);

    final start = switch (_range) {
      _StatsRange.daily => today,
      _StatsRange.weekly => today.subtract(const Duration(days: 6)),
      _StatsRange.monthly => today.subtract(const Duration(days: 27)),
    };

    return all.where((o) => o.isFinalized && !o.dueAt.isBefore(start)).toList();
  }

  List<_BarBucket> _buildBuckets(List<DoseOccurrence> finalized) {
    final today = _dateOnly(DateTime.now());
    const shortDays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    switch (_range) {
      case _StatsRange.daily:
        int countSlot(bool Function(DateTime) pred, DoseStatus status) =>
            finalized.where((o) => pred(o.dueAt) && o.status == status).length;

        return [
          _BarBucket(
            label: 'Pagi',
            onTime: countSlot((d) => d.hour < 11, DoseStatus.onTime),
            missed: countSlot((d) => d.hour < 11, DoseStatus.missed),
          ),
          _BarBucket(
            label: 'Siang',
            onTime: countSlot(
              (d) => d.hour >= 11 && d.hour < 17,
              DoseStatus.onTime,
            ),
            missed: countSlot(
              (d) => d.hour >= 11 && d.hour < 17,
              DoseStatus.missed,
            ),
          ),
          _BarBucket(
            label: 'Malam',
            onTime: countSlot((d) => d.hour >= 17, DoseStatus.onTime),
            missed: countSlot((d) => d.hour >= 17, DoseStatus.missed),
          ),
        ];

      case _StatsRange.weekly:
        return List.generate(7, (i) {
          final day = today.subtract(Duration(days: 6 - i));
          final logs = finalized.where(
            (o) =>
                o.dueAt.year == day.year &&
                o.dueAt.month == day.month &&
                o.dueAt.day == day.day,
          );
          return _BarBucket(
            label: shortDays[day.weekday - 1],
            onTime: logs.where((o) => o.status == DoseStatus.onTime).length,
            missed: logs.where((o) => o.status == DoseStatus.missed).length,
          );
        });

      case _StatsRange.monthly:
        return List.generate(4, (weekIndex) {
          // Mgg 1 = oldest 7 days of the 28-day window .. Mgg 4 = latest 7 days
          final startDay = today.subtract(
            Duration(days: (3 - weekIndex) * 7 + 6),
          );
          final endDay = today.subtract(Duration(days: (3 - weekIndex) * 7));
          final logs = finalized.where((o) {
            final d = _dateOnly(o.dueAt);
            return !d.isBefore(startDay) && !d.isAfter(endDay);
          });
          return _BarBucket(
            label: 'Mgg ${weekIndex + 1}',
            onTime: logs.where((o) => o.status == DoseStatus.onTime).length,
            missed: logs.where((o) => o.status == DoseStatus.missed).length,
          );
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(doctorControllerProvider);
    final patient = state.selectedPatient;
    final controller = ref.read(doctorControllerProvider.notifier);

    final finalized = _previewEmptyState || patient == null
        ? const <DoseOccurrence>[]
        : _filterFinalizedForRange(patient.occurrences);

    final onTimeCount = finalized
        .where((o) => o.status == DoseStatus.onTime)
        .length;
    final missedCount = finalized
        .where((o) => o.status == DoseStatus.missed)
        .length;
    final denominator = onTimeCount + missedCount;
    final double percentage = denominator == 0
        ? 0.0
        : (onTimeCount / denominator) * 100.0;

    final buckets = _buildBuckets(finalized);
    final maxBucketTotal = buckets.fold<int>(
      0,
      (prev, b) => math.max(prev, b.total),
    );
    final double chartMaxY = math.max(3, maxBucketTotal + 1).toDouble();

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
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Statistik Kepatuhan',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          patient != null
                              ? '${patient.patientName} • ${_range.subtitle}'
                              : 'Pilih pasien untuk melihat grafik',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (ref.watch(offlineDemoProvider))
                    TextButton(
                      key: const Key('stats_empty_preview_toggle'),
                      onPressed: () {
                        setState(
                          () => _previewEmptyState = !_previewEmptyState,
                        );
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
                      ),
                      child: Text(
                        _previewEmptyState ? 'Tampil Data' : 'Cek Empty',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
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
                  // Patient selector chips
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
                              onSelected: (_) {
                                setState(() => _previewEmptyState = false);
                                controller.selectPatient(p.patientId);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // Range selector: Harian | Mingguan | Bulanan
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.softBlueBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: Row(
                      children: _StatsRange.values.map((r) {
                        final selected = r == _range;
                        return Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => _range = r),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                r.label,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (denominator == 0)
                    // ==================== EMPTY STATE ====================
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppColors.softBlueBg,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primaryBorder,
                              ),
                            ),
                            child: const Icon(
                              Icons.bar_chart_rounded,
                              size: 38,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Belum Ada Data Kepatuhan',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Belum ada dosis jatuh tempo (ON TIME atau MISSED) untuk pasien ini pada rentang waktu yang dipilih. Jadwal yang belum jatuh tempo tidak dihitung dalam persentase kepatuhan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (patient != null)
                            ElderMedButton(
                              label: 'Atur Jadwal Resep Pasien',
                              icon: Icons.edit_calendar_rounded,
                              height: 48,
                              onPressed: () {
                                setState(() => _previewEmptyState = false);
                                controller.openPatientOnTab(
                                  patient.patientId,
                                  1,
                                );
                              },
                            ),
                        ],
                      ),
                    )
                  else ...[
                    // ==================== RING / DONUT CHART ====================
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Tingkat Kepatuhan',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              ClinicalStatusBadge(
                                label: _range.subtitle,
                                tone: ClinicalTone.info,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              // Symmetrical fl_chart PieChart (Donut)
                              SizedBox(
                                width: 148,
                                height: 148,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    PieChart(
                                      PieChartData(
                                        startDegreeOffset: -90,
                                        centerSpaceRadius: 46,
                                        sectionsSpace:
                                            (onTimeCount > 0 && missedCount > 0)
                                            ? 3
                                            : 0,
                                        sections: [
                                          if (onTimeCount > 0)
                                            PieChartSectionData(
                                              value: onTimeCount.toDouble(),
                                              color: AppColors.safeAccent,
                                              radius: 22,
                                              showTitle: false,
                                            ),
                                          if (missedCount > 0)
                                            PieChartSectionData(
                                              value: missedCount.toDouble(),
                                              color: AppColors.dangerAccent,
                                              radius: 22,
                                              showTitle: false,
                                            ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${percentage.round()}%',
                                          style: const TextStyle(
                                            fontSize: 28,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                            height: 1.05,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const Text(
                                          'Patuh',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  children: [
                                    _StatSummaryBox(
                                      bg: AppColors.safeBg,
                                      dotColor: AppColors.safeAccent,
                                      textColor: AppColors.safeText,
                                      title: 'Tepat Waktu (ON TIME)',
                                      value:
                                          '$onTimeCount dosis (${percentage.round()}%)',
                                    ),
                                    const SizedBox(height: 10),
                                    _StatSummaryBox(
                                      bg: AppColors.dangerBg,
                                      dotColor: AppColors.dangerAccent,
                                      textColor: AppColors.dangerText,
                                      title: 'Terlewat (MISSED)',
                                      value:
                                          '$missedCount dosis (${(100 - percentage).round()}%)',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Rumus: $onTimeCount ON TIME ÷ $denominator dosis jatuh tempo × 100% (dosis belum jatuh tempo tidak dihitung).',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // ==================== BAR CHART ====================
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
                            'Grafik Perbandingan ${_range.label}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Perbandingan jumlah dosis Tepat Waktu dan Terlewat',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 220,
                            child: BarChart(
                              BarChartData(
                                maxY: chartMaxY,
                                minY: 0,
                                alignment: BarChartAlignment.spaceAround,
                                barTouchData: BarTouchData(
                                  enabled: true,
                                  touchTooltipData: BarTouchTooltipData(
                                    getTooltipColor: (_) =>
                                        AppColors.textPrimary,
                                    getTooltipItem:
                                        (group, groupIndex, rod, rodIndex) {
                                          final b = buckets[group.x];
                                          return BarTooltipItem(
                                            '${b.label}\nON TIME: ${b.onTime}\nMISSED: ${b.missed}',
                                            const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          );
                                        },
                                  ),
                                ),
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: false,
                                  horizontalInterval: chartMaxY > 6 ? 2 : 1,
                                  getDrawingHorizontalLine: (_) => const FlLine(
                                    color: AppColors.border,
                                    strokeWidth: 1,
                                  ),
                                ),
                                borderData: FlBorderData(
                                  show: true,
                                  border: const Border(
                                    bottom: BorderSide(
                                      color: AppColors.border,
                                      width: 1.2,
                                    ),
                                  ),
                                ),
                                titlesData: FlTitlesData(
                                  topTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  rightTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 28,
                                      interval: chartMaxY > 6 ? 2 : 1,
                                      getTitlesWidget: (value, meta) {
                                        if (value % 1 != 0) {
                                          return const SizedBox.shrink();
                                        }
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            right: 6,
                                          ),
                                          child: Text(
                                            value.toInt().toString(),
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 30,
                                      getTitlesWidget: (value, meta) {
                                        final idx = value.toInt();
                                        if (idx < 0 || idx >= buckets.length) {
                                          return const SizedBox.shrink();
                                        }
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            top: 8,
                                          ),
                                          child: Text(
                                            buckets[idx].label,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                barGroups: List.generate(buckets.length, (i) {
                                  final b = buckets[i];
                                  final barWidth = _range == _StatsRange.weekly
                                      ? 18.0
                                      : 28.0;
                                  final double total = b.total.toDouble();
                                  return BarChartGroupData(
                                    x: i,
                                    barRods: [
                                      BarChartRodData(
                                        toY: total,
                                        width: barWidth,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(6),
                                            ),
                                        rodStackItems: [
                                          if (b.onTime > 0)
                                            BarChartRodStackItem(
                                              0,
                                              b.onTime.toDouble(),
                                              AppColors.safeAccent,
                                            ),
                                          if (b.missed > 0)
                                            BarChartRodStackItem(
                                              b.onTime.toDouble(),
                                              total,
                                              AppColors.dangerAccent,
                                            ),
                                        ],
                                        color: AppColors.unknownBg,
                                      ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Center(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 16,
                              runSpacing: 8,
                              children: [
                                _LegendDot(
                                  color: AppColors.safeAccent,
                                  label: 'Tepat Waktu (ON TIME)',
                                ),
                                _LegendDot(
                                  color: AppColors.dangerAccent,
                                  label: 'Terlewat (MISSED)',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatSummaryBox extends StatelessWidget {
  const _StatSummaryBox({
    required this.bg,
    required this.dotColor,
    required this.textColor,
    required this.title,
    required this.value,
  });

  final Color bg;
  final Color dotColor;
  final Color textColor;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
