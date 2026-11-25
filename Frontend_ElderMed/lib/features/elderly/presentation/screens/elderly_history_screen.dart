import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/dose_occurrence.dart';
import '../providers/elderly_controller.dart';

/// Medication Adherence History Screen (09_OrangTua_Riwayat_Obat).
/// Provides both Daily Weekly Strip and Monthly Calendar views with
/// strict ON TIME & MISSED statuses.
class ElderlyHistoryScreen extends ConsumerStatefulWidget {
  const ElderlyHistoryScreen({super.key});

  @override
  ConsumerState<ElderlyHistoryScreen> createState() =>
      _ElderlyHistoryScreenState();
}

class _ElderlyHistoryScreenState extends ConsumerState<ElderlyHistoryScreen> {
  DateTime _selectedDate = _dateOnly(DateTime.now());
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _showMonthlyCalendar = false;

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static const List<String> _monthNamesId = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _shortWeekdaysId = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  String _formatIndonesianDate(DateTime dt) {
    final dayName = _shortWeekdaysId[(dt.weekday - 1).clamp(0, 6)];
    final monthName = _monthNamesId[(dt.month - 1).clamp(0, 11)];
    return '$dayName, ${dt.day} $monthName ${dt.year}';
  }

  String _monthYearLabel(DateTime dt) =>
      '${_monthNamesId[(dt.month - 1).clamp(0, 11)]} ${dt.year}';

  String _periodLabel(DateTime dt) {
    if (dt.hour < 11) return 'Pagi';
    if (dt.hour < 15) return 'Siang';
    if (dt.hour < 18) return 'Sore';
    return 'Malam';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(elderlyControllerProvider);
    final allOccurrences = state.allOccurrences;

    final selectedDayLogs = allOccurrences
        .where((o) => _isSameDay(o.dueAt, _selectedDate))
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

    final onTimeDayCount =
        selectedDayLogs.where((o) => o.status == DoseStatus.onTime).length;
    final missedDayCount =
        selectedDayLogs.where((o) => o.status == DoseStatus.missed).length;

    // 7-day rolling strip ending today (or centered around selected date)
    final today = _dateOnly(DateTime.now());
    final weekDays = List.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );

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
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Riwayat Minum Obat',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Catatan ketepatan waktu harian & bulanan',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  key: const Key('toggle_calendar_view_button'),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  onTap: () {
                    setState(() {
                      _showMonthlyCalendar = !_showMonthlyCalendar;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _showMonthlyCalendar
                              ? Icons.view_week_outlined
                              : Icons.calendar_month_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _showMonthlyCalendar ? 'Harian' : 'Kalender',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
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
                // Calendar Card (Weekly Strip OR Full Monthly Calendar Grid)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          if (_showMonthlyCalendar)
                            IconButton(
                              tooltip: 'Bulan sebelumnya',
                              onPressed: () {
                                setState(() {
                                  _focusedMonth = DateTime(
                                    _focusedMonth.year,
                                    _focusedMonth.month - 1,
                                  );
                                });
                              },
                              icon: const Icon(Icons.chevron_left_rounded),
                            ),
                          Expanded(
                            child: Text(
                              _showMonthlyCalendar
                                  ? _monthYearLabel(_focusedMonth)
                                  : '${_monthYearLabel(_selectedDate)} • Pilih Tanggal',
                              textAlign: _showMonthlyCalendar
                                  ? TextAlign.center
                                  : TextAlign.start,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (_showMonthlyCalendar)
                            IconButton(
                              tooltip: 'Bulan berikutnya',
                              onPressed: () {
                                setState(() {
                                  _focusedMonth = DateTime(
                                    _focusedMonth.year,
                                    _focusedMonth.month + 1,
                                  );
                                });
                              },
                              icon: const Icon(Icons.chevron_right_rounded),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_showMonthlyCalendar)
                        _buildMonthlyCalendarGrid(allOccurrences)
                      else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: weekDays.map((day) {
                            final selected = _isSameDay(day, _selectedDate);
                            final dayLogs = allOccurrences
                                .where((o) => _isSameDay(o.dueAt, day))
                                .toList();
                            final hasMissed = dayLogs
                                .any((o) => o.status == DoseStatus.missed);
                            final hasOnTime = dayLogs
                                .any((o) => o.status == DoseStatus.onTime);

                            return Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => setState(() {
                                  _selectedDate = day;
                                  _focusedMonth = DateTime(day.year, day.month);
                                }),
                                child: Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.scaffoldBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        _shortWeekdaysId[day.weekday - 1],
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: selected
                                              ? Colors.white
                                                  .withValues(alpha: 0.9)
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${day.day}',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: selected
                                              ? Colors.white
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      _DayDotIndicator(
                                        hasOnTime: hasOnTime,
                                        hasMissed: hasMissed,
                                        onDark: selected,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Selected Day Header + ON TIME / MISSED summary badges
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _formatIndonesianDate(_selectedDate),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    ClinicalStatusBadge(
                      label: '$onTimeDayCount ON TIME',
                      tone: ClinicalTone.safe,
                      icon: Icons.check_circle_outline_rounded,
                      compact: true,
                    ),
                    ClinicalStatusBadge(
                      label: '$missedDayCount MISSED',
                      tone: ClinicalTone.danger,
                      icon: Icons.cancel_outlined,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                if (selectedDayLogs.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.event_available_outlined,
                          size: 46,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada catatan obat pada tanggal ini',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pilih tanggal bertanda titik hijau atau merah pada kalender untuk melihat riwayat ketepatan waktu.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  )
                else
                  ...selectedDayLogs.map(_buildDoseLogCard),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyCalendarGrid(List<DoseOccurrence> allOccurrences) {
    final firstOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leadingEmpty = firstOfMonth.weekday - 1; // 0 for Monday
    final totalCells = leadingEmpty + daysInMonth;

    return Column(
      children: [
        Row(
          children: _shortWeekdaysId
              .map(
                (w) => Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: totalCells,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 4,
            childAspectRatio: 0.9,
          ),
          itemBuilder: (context, index) {
            if (index < leadingEmpty) {
              return const SizedBox.shrink();
            }
            final dayNum = index - leadingEmpty + 1;
            final date = DateTime(
              _focusedMonth.year,
              _focusedMonth.month,
              dayNum,
            );
            final selected = _isSameDay(date, _selectedDate);
            final logs =
                allOccurrences.where((o) => _isSameDay(o.dueAt, date)).toList();
            final hasOnTime = logs.any((o) => o.status == DoseStatus.onTime);
            final hasMissed = logs.any((o) => o.status == DoseStatus.missed);

            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _selectedDate = date),
              child: Container(
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$dayNum',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    _DayDotIndicator(
                      hasOnTime: hasOnTime,
                      hasMissed: hasMissed,
                      onDark: selected,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildDoseLogCard(DoseOccurrence occ) {
    final (tone, statusLabel, detailBg, detailText, detailTextColor, icon) =
        switch (occ.status) {
          DoseStatus.onTime => (
              ClinicalTone.safe,
              'ON TIME • Tepat Waktu',
              AppColors.safeBg,
              'Diminum pukul ${occ.takenAt != null ? DateFormat("HH:mm").format(occ.takenAt!) : DateFormat("HH:mm").format(occ.dueAt)} WIB',
              AppColors.safeText,
              Icons.check_circle_rounded,
            ),
          DoseStatus.missed => (
              ClinicalTone.danger,
              'MISSED • Terlewat',
              AppColors.dangerBg,
              'Melewati batas waktu konfirmasi 15 menit',
              AppColors.dangerText,
              Icons.cancel_rounded,
            ),
          DoseStatus.due => (
              ClinicalTone.caution,
              'Waktunya Minum',
              AppColors.cautionBg,
              'Menunggu konfirmasi dalam batas 15 menit',
              AppColors.cautionText,
              Icons.alarm_rounded,
            ),
          DoseStatus.upcoming => (
              ClinicalTone.unknown,
              'Akan Datang',
              AppColors.unknownBg,
              'Dijadwalkan pukul ${DateFormat("HH:mm").format(occ.dueAt)} WIB',
              AppColors.unknownText,
              Icons.schedule_rounded,
            ),
        };

    final timeStr = DateFormat('HH:mm').format(occ.dueAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_periodLabel(occ.dueAt)} • $timeStr WIB',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              ClinicalStatusBadge(
                label: statusLabel,
                tone: tone,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${occ.drugName ?? "Obat"} (${occ.dose ?? "1 dosis"})',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${occ.source.label} • ${occ.mealRule?.label ?? "Sesudah Makan"}',
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: detailBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: detailTextColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    detailText,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: detailTextColor,
                    ),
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

class _DayDotIndicator extends StatelessWidget {
  const _DayDotIndicator({
    required this.hasOnTime,
    required this.hasMissed,
    required this.onDark,
  });

  final bool hasOnTime;
  final bool hasMissed;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    if (!hasOnTime && !hasMissed) {
      return const SizedBox(height: 6);
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (hasOnTime)
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              color: onDark ? const Color(0xFF86EFAC) : AppColors.safeAccent,
              shape: BoxShape.circle,
            ),
          ),
        if (hasMissed)
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              color: onDark ? const Color(0xFFFCA5A5) : AppColors.dangerAccent,
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }
}
