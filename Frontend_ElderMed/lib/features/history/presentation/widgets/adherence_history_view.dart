import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/dose_occurrence.dart';

/// Reusable Daily Strip + Monthly Calendar Adherence History View
/// shared by Role Anak and Role Dokter.
class AdherenceHistoryView extends StatefulWidget {
  const AdherenceHistoryView({
    super.key,
    required this.occurrences,
    this.showMonthlyToggle = true,
  });

  final List<DoseOccurrence> occurrences;
  final bool showMonthlyToggle;

  @override
  State<AdherenceHistoryView> createState() => _AdherenceHistoryViewState();
}

class _AdherenceHistoryViewState extends State<AdherenceHistoryView> {
  DateTime _selectedDate = _dateOnly(DateTime.now());
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _showMonthly = false;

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

  String _formatDateId(DateTime dt) {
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
    final all = widget.occurrences;
    final dayLogs = all.where((o) => _isSameDay(o.dueAt, _selectedDate)).toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

    final onTimeCount =
        dayLogs.where((o) => o.status == DoseStatus.onTime).length;
    final missedCount =
        dayLogs.where((o) => o.status == DoseStatus.missed).length;

    final today = _dateOnly(DateTime.now());
    final weekDays = List.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                  if (_showMonthly)
                    IconButton(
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
                      _showMonthly
                          ? _monthYearLabel(_focusedMonth)
                          : '${_monthYearLabel(_selectedDate)} • Pilih Tanggal',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (_showMonthly)
                    IconButton(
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
                  if (widget.showMonthlyToggle)
                    TextButton.icon(
                      onPressed: () =>
                          setState(() => _showMonthly = !_showMonthly),
                      icon: Icon(
                        _showMonthly
                            ? Icons.view_week_outlined
                            : Icons.calendar_month_rounded,
                        size: 18,
                      ),
                      label: Text(_showMonthly ? 'Harian' : 'Kalender'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (_showMonthly)
                _buildMonthlyGrid(all)
              else
                Row(
                  children: weekDays.map((day) {
                    final selected = _isSameDay(day, _selectedDate);
                    final logs =
                        all.where((o) => _isSameDay(o.dueAt, day)).toList();
                    final hasOnTime =
                        logs.any((o) => o.status == DoseStatus.onTime);
                    final hasMissed =
                        logs.any((o) => o.status == DoseStatus.missed);

                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() {
                          _selectedDate = day;
                          _focusedMonth = DateTime(day.year, day.month);
                        }),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : AppColors.scaffoldBg,
                            borderRadius: BorderRadius.circular(12),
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
                                      ? Colors.white.withValues(alpha: 0.9)
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${day.day}',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _StatusDots(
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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _formatDateId(_selectedDate),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            ClinicalStatusBadge(
              label: '$onTimeCount ON TIME',
              tone: ClinicalTone.safe,
              compact: true,
            ),
            ClinicalStatusBadge(
              label: '$missedCount MISSED',
              tone: ClinicalTone.danger,
              compact: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (dayLogs.isEmpty)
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
                  Icons.event_note_outlined,
                  size: 44,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 8),
                Text(
                  'Belum ada riwayat dosis pada tanggal ini',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          )
        else
          ...dayLogs.map(_buildDoseCard),
      ],
    );
  }

  Widget _buildMonthlyGrid(List<DoseOccurrence> all) {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leadingEmpty = firstDay.weekday - 1;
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
            if (index < leadingEmpty) return const SizedBox.shrink();
            final dayNum = index - leadingEmpty + 1;
            final date =
                DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
            final selected = _isSameDay(date, _selectedDate);
            final logs = all.where((o) => _isSameDay(o.dueAt, date)).toList();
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
                    const SizedBox(height: 2),
                    _StatusDots(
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

  Widget _buildDoseCard(DoseOccurrence occ) {
    final (tone, label, bg, detail, textColor, icon) = switch (occ.status) {
      DoseStatus.onTime => (
          ClinicalTone.safe,
          'ON TIME',
          AppColors.safeBg,
          'Diminum tepat waktu pukul ${occ.takenAt != null ? DateFormat("HH:mm").format(occ.takenAt!) : DateFormat("HH:mm").format(occ.dueAt)} WIB',
          AppColors.safeText,
          Icons.check_circle_rounded,
        ),
      DoseStatus.missed => (
          ClinicalTone.danger,
          'MISSED',
          AppColors.dangerBg,
          'Terlewat • melewati batas konfirmasi 15 menit',
          AppColors.dangerText,
          Icons.cancel_rounded,
        ),
      DoseStatus.due => (
          ClinicalTone.caution,
          'Waktunya Minum',
          AppColors.cautionBg,
          'Sedang dalam jendela konfirmasi 15 menit',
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
                  '${_periodLabel(occ.dueAt)} • ${DateFormat("HH:mm").format(occ.dueAt)} WIB',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              ClinicalStatusBadge(label: label, tone: tone, compact: true),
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
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: textColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    detail,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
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

class _StatusDots extends StatelessWidget {
  const _StatusDots({
    required this.hasOnTime,
    required this.hasMissed,
    required this.onDark,
  });

  final bool hasOnTime;
  final bool hasMissed;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    if (!hasOnTime && !hasMissed) return const SizedBox(height: 6);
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
