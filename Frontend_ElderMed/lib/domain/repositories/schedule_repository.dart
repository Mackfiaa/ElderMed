import '../models/dose_occurrence.dart';
import '../models/schedule.dart';

/// Abstract repository for `schedules`, `dose_occurrences`, and `/adherence/*`.
abstract class ScheduleRepository {
  Future<List<Schedule>> getSchedules(String patientId);

  Future<Schedule> createSchedule(Schedule schedule);

  Future<Schedule> updateSchedule(Schedule schedule);

  Future<void> deleteManualSchedule(String scheduleId);

  /// Doctor-authorized deletion/deactivation of a prescription schedule.
  Future<void> deleteDoctorSchedule(String scheduleId);

  Future<List<DoseOccurrence>> getDoseOccurrences({
    required String patientId,
    required DateTime startDate,
    required DateTime endDate,
  });

  /// `POST /dose-occurrences/{id}/taken` with idempotency key & timestamp.
  Future<DoseOccurrence> markDoseTaken({
    required String occurrenceId,
    required String idempotencyKey,
    required DateTime timestamp,
  });

  /// Marks an occurrence as `MISSED` when the 15-minute confirmation window expires.
  Future<DoseOccurrence> markDoseMissed({
    required String occurrenceId,
    required String idempotencyKey,
  });

  /// Creates or resets a due occurrence for live 15-minute alarm simulation/testing.
  Future<DoseOccurrence> triggerDemoReminderOccurrence({
    required String patientId,
  });

  Future<List<DoseOccurrence>> getAdherenceHistory({
    required String patientId,
    required String range,
  });

  Future<AdherenceStats> getAdherenceStats({
    required String patientId,
    required String range,
  });
}
