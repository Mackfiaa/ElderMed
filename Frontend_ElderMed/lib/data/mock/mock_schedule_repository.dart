import '../../domain/enums/clinical_enums.dart';
import '../../domain/models/dose_occurrence.dart';
import '../../domain/models/schedule.dart';
import '../../domain/repositories/schedule_repository.dart';
import 'mock_seed_data.dart';

class MockScheduleRepository implements ScheduleRepository {
  MockScheduleRepository()
    : _schedules = List<Schedule>.from(MockSeedData.schedules),
      _occurrences = MockSeedData.buildHistoricalAndTodayOccurrences();

  final List<Schedule> _schedules;
  final List<DoseOccurrence> _occurrences;
  final Set<String> _processedIdempotencyKeys = {};

  @override
  Future<List<Schedule>> getSchedules(String patientId) async {
    final list = _schedules
        .where((s) => s.patientId == patientId && s.active)
        .toList();
    list.sort((a, b) {
      final timeA = a.times.isNotEmpty ? a.times.first.localTime : '23:59';
      final timeB = b.times.isNotEmpty ? b.times.first.localTime : '23:59';
      return timeA.compareTo(timeB);
    });
    return list;
  }

  @override
  Future<Schedule> createSchedule(Schedule schedule) async {
    _schedules.insert(0, schedule);
    _syncTodayOccurrencesForSchedule(schedule);
    return schedule;
  }

  @override
  Future<Schedule> updateSchedule(Schedule schedule) async {
    final idx = _schedules.indexWhere((s) => s.id == schedule.id);
    if (idx != -1) {
      _schedules[idx] = schedule;
      _syncTodayOccurrencesForSchedule(schedule);
    }
    return schedule;
  }

  @override
  Future<void> deleteManualSchedule(String scheduleId) async {
    final idx = _schedules.indexWhere((s) => s.id == scheduleId);
    if (idx != -1 && _schedules[idx].source == ScheduleSource.doctor) {
      throw Exception('Jadwal resep dokter bersifat read-only bagi pasien.');
    }
    _schedules.removeWhere((s) => s.id == scheduleId);
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    _occurrences.removeWhere(
      (o) =>
          o.scheduleId == scheduleId &&
          !o.dueAt.isBefore(todayStart) &&
          !o.isFinalized,
    );
  }

  @override
  Future<void> deleteDoctorSchedule(String scheduleId) async {
    _schedules.removeWhere((s) => s.id == scheduleId);
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    _occurrences.removeWhere(
      (o) =>
          o.scheduleId == scheduleId &&
          !o.dueAt.isBefore(todayStart) &&
          !o.isFinalized,
    );
  }

  void _syncTodayOccurrencesForSchedule(Schedule schedule) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dayKey = '${today.year}-${today.month}-${today.day}';

    _occurrences.removeWhere(
      (o) =>
          o.scheduleId == schedule.id &&
          !o.dueAt.isBefore(today) &&
          !o.isFinalized,
    );

    for (final st in schedule.times) {
      final parts = st.localTime.split(':');
      final hour = int.tryParse(parts.isNotEmpty ? parts[0] : '8') ?? 8;
      final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
      final dueAt = DateTime(today.year, today.month, today.day, hour, minute);
      final uniqueKey = '${schedule.id}_${dayKey}_${st.localTime}';

      final alreadyFinalized = _occurrences.any(
        (o) => o.uniqueKey == uniqueKey && o.isFinalized,
      );
      if (alreadyFinalized) continue;

      final label =
          schedule.drugStrength != null &&
              schedule.drugStrength!.trim().isNotEmpty &&
              !(schedule.drugName ?? '').toLowerCase().contains(
                schedule.drugStrength!.toLowerCase(),
              )
          ? '${schedule.drugName ?? schedule.drugId} ${schedule.drugStrength}'
          : (schedule.drugName ?? schedule.drugId);

      _occurrences.add(
        DoseOccurrence(
          id: 'occ-${schedule.id}-${st.id}-$dayKey',
          scheduleId: schedule.id,
          patientId: schedule.patientId,
          drugId: schedule.drugId,
          drugName: label,
          dose: schedule.dose,
          mealRule: schedule.mealRule,
          source: schedule.source,
          dueAt: dueAt,
          deadlineAt: dueAt.add(const Duration(minutes: 15)),
          status: dueAt.isBefore(now.add(const Duration(minutes: 30)))
              ? DoseStatus.due
              : DoseStatus.upcoming,
          uniqueKey: uniqueKey,
        ),
      );
    }
  }

  @override
  Future<List<DoseOccurrence>> getDoseOccurrences({
    required String patientId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final list = _occurrences
        .where(
          (o) =>
              o.patientId == patientId &&
              !o.dueAt.isBefore(startDate) &&
              !o.dueAt.isAfter(endDate),
        )
        .toList();
    list.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return list;
  }

  @override
  Future<DoseOccurrence> markDoseTaken({
    required String occurrenceId,
    required String idempotencyKey,
    required DateTime timestamp,
  }) async {
    final idx = _occurrences.indexWhere((o) => o.id == occurrenceId);
    if (idx == -1) {
      throw Exception('Data jadwal dosis tidak ditemukan.');
    }

    final existing = _occurrences[idx];
    if (_processedIdempotencyKeys.contains(idempotencyKey) ||
        existing.isFinalized) {
      return existing;
    }

    _processedIdempotencyKeys.add(idempotencyKey);
    final updated = existing.copyWith(
      status: DoseStatus.onTime,
      takenAt: timestamp,
    );
    _occurrences[idx] = updated;
    return updated;
  }

  @override
  Future<DoseOccurrence> markDoseMissed({
    required String occurrenceId,
    required String idempotencyKey,
  }) async {
    final idx = _occurrences.indexWhere((o) => o.id == occurrenceId);
    if (idx == -1) {
      throw Exception('Data jadwal dosis tidak ditemukan.');
    }

    final existing = _occurrences[idx];
    if (_processedIdempotencyKeys.contains(idempotencyKey) ||
        existing.isFinalized) {
      return existing;
    }

    _processedIdempotencyKeys.add(idempotencyKey);
    final updated = existing.copyWith(status: DoseStatus.missed, takenAt: null);
    _occurrences[idx] = updated;
    return updated;
  }

  @override
  Future<DoseOccurrence> triggerDemoReminderOccurrence({
    required String patientId,
  }) async {
    final now = DateTime.now();
    final id = 'occ-demo-${now.millisecondsSinceEpoch}';
    final occ = DoseOccurrence(
      id: id,
      scheduleId: 'sch-02',
      patientId: patientId,
      drugId: 'drug-vitb-comp',
      drugName: 'Neurobion (Vitamin B Complex)',
      dose: '1 tablet',
      mealRule: MealRule.afterMeal,
      source: ScheduleSource.doctor,
      dueAt: now,
      deadlineAt: now.add(const Duration(minutes: 15)),
      status: DoseStatus.due,
      uniqueKey: 'demo_${now.millisecondsSinceEpoch}',
    );
    _occurrences.add(occ);
    return occ;
  }

  @override
  Future<List<DoseOccurrence>> getAdherenceHistory({
    required String patientId,
    required String range,
  }) async {
    final list = _occurrences.where((o) => o.patientId == patientId).toList();
    if (range == 'daily') {
      final now = DateTime.now();
      list.removeWhere(
        (o) =>
            o.dueAt.year != now.year ||
            o.dueAt.month != now.month ||
            o.dueAt.day != now.day,
      );
    }
    list.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return list;
  }

  @override
  Future<AdherenceStats> getAdherenceStats({
    required String patientId,
    required String range,
  }) async {
    final finalized = _occurrences
        .where((o) => o.patientId == patientId && o.isFinalized)
        .toList();
    final onTimeCount = finalized
        .where((o) => o.status == DoseStatus.onTime)
        .length;
    final denominator = finalized.length;
    final percentage = denominator == 0
        ? 0.0
        : (onTimeCount / denominator) * 100.0;

    return AdherenceStats(
      patientId: patientId,
      range: range,
      numerator: onTimeCount,
      denominator: denominator,
      percentage: double.parse(percentage.toStringAsFixed(1)),
    );
  }
}
