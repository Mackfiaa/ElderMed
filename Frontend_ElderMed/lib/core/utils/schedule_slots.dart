import 'package:intl/intl.dart';

import '../../domain/enums/clinical_enums.dart';
import '../../domain/models/dose_occurrence.dart';
import '../../domain/models/schedule.dart';

const List<String> kDosePeriods = ['Pagi', 'Siang', 'Malam'];

bool isDoctorSchedule(Schedule s) =>
    s.source == ScheduleSource.doctor ||
    s.prescriptionId != null ||
    s.doctorId != null;

String periodOfHour(int hour) {
  if (hour >= 4 && hour < 11) return 'Pagi';
  if (hour >= 11 && hour < 17) return 'Siang';
  return 'Malam';
}

String periodOfTime(String hhmm) {
  final hour = int.tryParse(hhmm.split(':').first) ?? 8;
  return periodOfHour(hour);
}

String deadlineLabel(String hhmm, DoseOccurrence? occ) {
  if (occ != null) return DateFormat('HH:mm').format(occ.deadlineAt);
  final parts = hhmm.split(':');
  final h = int.tryParse(parts.first) ?? 8;
  final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
  final dt = DateTime(2026, 1, 1, h, m).add(const Duration(minutes: 15));
  return DateFormat('HH:mm').format(dt);
}

String _drugDisplay(Schedule s) {
  final name = s.drugName ?? s.drugId;
  final strength = s.drugStrength?.trim() ?? '';
  if (strength.isEmpty || name.toLowerCase().contains(strength.toLowerCase())) {
    return name;
  }
  return '$name $strength';
}

class DailyDoseItem {
  const DailyDoseItem({
    required this.keyId,
    required this.drugName,
    required this.dose,
    required this.mealRule,
    required this.time,
    required this.period,
    this.doctorName,
    this.notes,
    this.occurrence,
  });

  final String keyId;
  final String drugName;
  final String dose;
  final MealRule mealRule;
  final String time;
  final String period;
  final String? doctorName;
  final String? notes;
  final DoseOccurrence? occurrence;

  DoseStatus get status => occurrence?.status ?? DoseStatus.upcoming;
}

List<DailyDoseItem> buildDailyDoseItems(
  List<Schedule> schedules,
  List<DoseOccurrence> todayOccurrences,
) {
  final items = <DailyDoseItem>[];
  final usedOccIds = <String>{};

  for (final s in schedules) {
    final times = s.times.isEmpty
        ? const [ScheduleTime(id: '', scheduleId: '', localTime: '08:00')]
        : s.times;

    for (final t in times) {
      DoseOccurrence? match;
      for (final o in todayOccurrences) {
        if (o.scheduleId == s.id &&
            DateFormat('HH:mm').format(o.dueAt) == t.localTime &&
            !usedOccIds.contains(o.id)) {
          match = o;
          break;
        }
      }
      if (match == null && times.length == 1) {
        for (final o in todayOccurrences) {
          if (o.scheduleId == s.id && !usedOccIds.contains(o.id)) {
            match = o;
            break;
          }
        }
      }
      if (match != null) usedOccIds.add(match.id);

      items.add(
        DailyDoseItem(
          keyId: match?.id ?? '${s.id}_${t.localTime}',
          drugName: _drugDisplay(s),
          dose: s.dose,
          mealRule: s.mealRule,
          time: t.localTime,
          period: periodOfTime(t.localTime),
          doctorName: s.doctorName,
          notes: s.notes,
          occurrence: match,
        ),
      );
    }
  }

  for (final o in todayOccurrences) {
    if (usedOccIds.contains(o.id)) continue;
    final hhmm = DateFormat('HH:mm').format(o.dueAt);
    items.add(
      DailyDoseItem(
        keyId: o.id,
        drugName: o.drugName ?? 'Obat',
        dose: o.dose ?? '1 dosis',
        mealRule: o.mealRule ?? MealRule.afterMeal,
        time: hhmm,
        period: periodOfHour(o.dueAt.hour),
        occurrence: o,
      ),
    );
  }

  items.sort((a, b) => a.time.compareTo(b.time));
  return items;
}
