import '../../domain/enums/clinical_enums.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import 'api_client.dart';

class RemoteLinks implements PatientLinkRepository {
  RemoteLinks(this.api);
  final ApiClient api;
  @override
  Future<LinkToken> generateSingleUseToken(String patientId) async =>
      LinkToken.fromJson(await api.request('POST', 'link-tokens'));
  @override
  Future<LinkToken?> getLatestToken(String patientId) => nullableDetail(
    api.request('GET', 'link-tokens/latest'),
    LinkToken.fromJson,
  );
  @override
  Future<LinkToken?> getActiveToken(String patientId) => nullableDetail(
    api.request('GET', 'link-tokens/active'),
    LinkToken.fromJson,
  );
  @override
  Future<LinkToken> consumeToken(String tokenId) =>
      throw UnsupportedError('Kode dikonsumsi melalui penukaran.');
  @override
  Future<PatientLink> linkByToken({
    required String linkedUserId,
    required String codeOrQrPayload,
    required String relation,
  }) async => PatientLink.fromJson(
    await api.request(
      'POST',
      'links',
      body: {
        'code_or_qr_payload': codeOrQrPayload.trim(),
        'relation': relation,
      },
    ),
  );
  @override
  Future<List<PatientLink>> getLinksForUser(String userId) async =>
      decodeList(await api.request('GET', 'links'), PatientLink.fromJson);
  @override
  Future<List<PatientLink>> getAllLinks() async =>
      decodeList(await api.request('GET', 'admin/links'), PatientLink.fromJson);
  @override
  Future<List<LinkToken>> getAllTokens() async => decodeList(
    await api.request('GET', 'admin/link-tokens'),
    LinkToken.fromJson,
  );
  @override
  Future<PatientLink> updateConsentStatus({
    required String linkId,
    required ConsentStatus status,
    bool? canScan,
    bool? canManageSchedules,
  }) async => PatientLink.fromJson(
    await api.request(
      'PATCH',
      'links/$linkId/consent',
      body: {
        'consent_status': status.apiValue,
        'can_scan': ?canScan,
        'can_manage_schedules': ?canManageSchedules,
      },
    ),
  );
}

class RemoteSchedules implements ScheduleRepository {
  RemoteSchedules(this.api);
  final ApiClient api;

  DoseOccurrence _dose(Json value) {
    final due = DateTime.tryParse(value['due_at']?.toString() ?? '');
    final deadline = DateTime.tryParse(value['deadline_at']?.toString() ?? '');
    if (due == null ||
        deadline == null ||
        deadline.difference(due) != const Duration(minutes: 15) ||
        !DoseStatus.values.any((s) => s.apiValue == value['status']) ||
        (value['unique_key'] as String?)?.isNotEmpty != true ||
        (value['id'] as String?)?.isNotEmpty != true) {
      throw const ApiException(
        502,
        'Data dosis dari server tidak lengkap. Muat ulang jadwal.',
      );
    }
    return DoseOccurrence.fromJson(value);
  }

  @override
  Future<List<Schedule>> getSchedules(String patientId) async => decodeList(
    await api.request('GET', 'schedules', query: {'patient_id': patientId}),
    Schedule.fromJson,
  );
  Json _fields(Schedule s) => {
    'drug_id': s.drugId,
    if (s.drugName != null) 'drug_name': s.drugName,
    'dose': s.dose,
    'meal_rule': s.mealRule.apiValue,
    'start_date': s.startDate.toIso8601String().split('T').first,
    'end_date': s.endDate?.toIso8601String().split('T').first,
    'schedule_times': [
      for (final t in s.times)
        {'local_time': t.localTime, 'weekday_pattern': t.weekdayPattern},
    ],
    'notes': s.notes,
  };
  @override
  Future<Schedule> createSchedule(Schedule schedule) async => Schedule.fromJson(
    await api.request(
      'POST',
      'schedules',
      body: {
        ..._fields(schedule),
        'patient_id': schedule.patientId,
        'source': schedule.source.apiValue,
      },
    ),
  );
  @override
  Future<Schedule> updateSchedule(Schedule schedule) async => Schedule.fromJson(
    await api.request(
      'PATCH',
      'schedules/${schedule.id}',
      body: {
        ..._fields(schedule),
        if (schedule.prescriptionVersion != null)
          'prescription_version': schedule.prescriptionVersion,
      },
    ),
  );
  @override
  Future<void> deleteManualSchedule(String scheduleId) async {
    await api.request('DELETE', 'schedules/$scheduleId');
  }

  @override
  Future<void> deleteDoctorSchedule(String scheduleId) =>
      deleteManualSchedule(scheduleId);
  @override
  Future<List<DoseOccurrence>> getDoseOccurrences({
    required String patientId,
    required DateTime startDate,
    required DateTime endDate,
  }) async => decodeList(
    await api.request(
      'GET',
      'dose-occurrences',
      query: {
        'patient_id': patientId,
        'start_date': startDate.toUtc().toIso8601String(),
        'end_date': endDate.toUtc().toIso8601String(),
      },
    ),
    _dose,
  );
  @override
  Future<DoseOccurrence> markDoseTaken({
    required String occurrenceId,
    required String idempotencyKey,
    required DateTime timestamp,
  }) async => _dose(
    await api.request(
      'POST',
      'dose-occurrences/$occurrenceId/taken',
      body: {
        'idempotency_key': idempotencyKey,
        'timestamp': timestamp.toUtc().toIso8601String(),
      },
    ),
  );
  @override
  Future<DoseOccurrence> markDoseMissed({
    required String occurrenceId,
    required String idempotencyKey,
  }) => getAdherenceHistory(patientId: api.userId!, range: 'monthly').then(
    (rows) => rows.firstWhere(
      (o) => o.id == occurrenceId,
      orElse: () => throw const ApiException(404, 'Dosis tidak ditemukan.'),
    ),
  );
  @override
  Future<DoseOccurrence> triggerDemoReminderOccurrence({
    required String patientId,
  }) => throw UnsupportedError('Khusus demo offline.');
  @override
  Future<List<DoseOccurrence>> getAdherenceHistory({
    required String patientId,
    required String range,
  }) async => decodeList(
    await api.request(
      'GET',
      'adherence/history',
      query: {'patient_id': patientId, 'range': range},
    ),
    _dose,
  );
  @override
  Future<AdherenceStats> getAdherenceStats({
    required String patientId,
    required String range,
  }) async => AdherenceStats.fromJson(
    await api.request(
      'GET',
      'adherence/stats',
      query: {'patient_id': patientId, 'range': range},
    ),
  );
}

class RemoteNotifications implements NotificationRepository {
  RemoteNotifications(this.api);
  final ApiClient api;
  @override
  Future<List<NotificationItem>> getNotifications(String recipientId) async =>
      decodeList(
        await api.request('GET', 'notifications'),
        NotificationItem.fromJson,
      );
  @override
  Future<void> markAsRead(String notificationId) async {
    await api.request('PATCH', 'notifications/$notificationId/read');
  }

  @override
  Future<void> markAllAsRead(String recipientId) async {
    await api.request('PATCH', 'notifications/read-all');
  }

  @override
  Future<NotificationItem> addNotification(NotificationItem item) =>
      throw UnsupportedError('Notifikasi dicatat server.');
}
