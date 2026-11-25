import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/models.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';

class LinkedPatientSummary {
  const LinkedPatientSummary({
    required this.link,
    required this.schedules,
    required this.occurrences,
    required this.adherenceStats,
    required this.hasDangerousAlert,
  });

  final PatientLink link;
  final List<Schedule> schedules;
  final List<DoseOccurrence> occurrences;
  final AdherenceStats adherenceStats;
  final bool hasDangerousAlert;

  String get patientId => link.patientId;
  String get patientName => link.patientName ?? 'Pasien Lansia';

  bool get isLowAdherence =>
      adherenceStats.hasData && adherenceStats.percentage < 75.0;
}

class DoctorDashboardState {
  const DoctorDashboardState({
    this.isLoading = false,
    this.loadError,
    this.patients = const [],
    this.drugsCatalog = const [],
    this.selectedPatientId,
    this.activeTabIndex = 0,
  });

  final bool isLoading;
  final String? loadError;
  final List<LinkedPatientSummary> patients;
  final List<Drug> drugsCatalog;
  final String? selectedPatientId;
  final int activeTabIndex;

  LinkedPatientSummary? get selectedPatient {
    if (patients.isEmpty) return null;
    if (selectedPatientId != null) {
      for (final p in patients) {
        if (p.patientId == selectedPatientId) return p;
      }
    }
    return patients.first;
  }

  List<LinkedPatientSummary> get lowAdherencePatients =>
      patients.where((p) => p.isLowAdherence).toList();

  DoctorDashboardState copyWith({
    bool? isLoading,
    String? loadError,
    bool clearError = false,
    List<LinkedPatientSummary>? patients,
    List<Drug>? drugsCatalog,
    String? selectedPatientId,
    int? activeTabIndex,
  }) {
    return DoctorDashboardState(
      isLoading: isLoading ?? this.isLoading,
      loadError: clearError ? null : loadError ?? this.loadError,
      patients: patients ?? this.patients,
      drugsCatalog: drugsCatalog ?? this.drugsCatalog,
      selectedPatientId: selectedPatientId ?? this.selectedPatientId,
      activeTabIndex: activeTabIndex ?? this.activeTabIndex,
    );
  }
}

class DoctorController extends Notifier<DoctorDashboardState> {
  int _loadVersion = 0;

  @override
  DoctorDashboardState build() {
    ref.onDispose(() => _loadVersion++);
    final user = ref.watch(authControllerProvider).user;
    if (user != null && user.role.apiValue == 'dokter') {
      Future<void>.microtask(() => loadAll(user.id));
    }
    return const DoctorDashboardState(isLoading: true);
  }

  String get _doctorId =>
      ref.read(authControllerProvider).user?.id ?? 'usr-doctor-01';

  void setTabIndex(int index) {
    state = state.copyWith(activeTabIndex: index);
    Future<void>.microtask(() => loadAll(_doctorId));
  }

  void selectPatient(String patientId) {
    state = state.copyWith(selectedPatientId: patientId);
  }

  void openPatientOnTab(String patientId, int tabIndex) {
    state = state.copyWith(
      selectedPatientId: patientId,
      activeTabIndex: tabIndex,
    );
    Future<void>.microtask(() => loadAll(_doctorId));
  }

  Future<void> loadAll([String? doctorUserId]) async {
    final targetDoctorId = doctorUserId ?? _doctorId;
    final version = ++_loadVersion;
    final owner = ref.read(authControllerProvider).user?.id;
    if (owner == null) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final linkRepo = ref.read(patientLinkRepositoryProvider);
      final scheduleRepo = ref.read(scheduleRepositoryProvider);
      final drugRepo = ref.read(drugRepositoryProvider);
      final notifRepo = ref.read(notificationRepositoryProvider);

      final links = await linkRepo.getLinksForUser(targetDoctorId);
      final doctorNotifs = await notifRepo.getNotifications(targetDoctorId);
      final drugs = await drugRepo.getDrugs();

      final activePatientLinks = links
          .where(
            (l) =>
                l.linkedUserId == targetDoctorId &&
                l.consentStatus == ConsentStatus.active,
          )
          .toList();

      final summaries = <LinkedPatientSummary>[];
      for (final link in activePatientLinks) {
        final schedules = await scheduleRepo.getSchedules(link.patientId);
        final occurrences = await scheduleRepo.getAdherenceHistory(
          patientId: link.patientId,
          range: 'monthly',
        );
        final stats = await scheduleRepo.getAdherenceStats(
          patientId: link.patientId,
          range: 'weekly',
        );
        final hasDanger = doctorNotifs.any(
          (n) =>
              n.patientId == link.patientId &&
              n.type == NotificationType.dangerousInteraction,
        );

        summaries.add(
          LinkedPatientSummary(
            link: link,
            schedules: schedules,
            occurrences: occurrences,
            adherenceStats: stats,
            hasDangerousAlert: hasDanger,
          ),
        );
      }

      final currentSelected = state.selectedPatientId;
      final resolvedSelected =
          summaries.any((p) => p.patientId == currentSelected)
          ? currentSelected
          : (summaries.isNotEmpty ? summaries.first.patientId : null);

      if (version != _loadVersion ||
          ref.read(authControllerProvider).user?.id != owner) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        patients: summaries,
        drugsCatalog: drugs,
        selectedPatientId: resolvedSelected,
      );
    } catch (e) {
      if (version == _loadVersion &&
          ref.read(authControllerProvider).user?.id == owner) {
        state = DoctorDashboardState(loadError: e.toString());
      }
    }
  }

  /// Links a new patient via strictly single-use 6-digit code or QR payload.
  /// Immediately expires token and writes connection notifications to BOTH sides.
  Future<String?> connectPatient(String codeOrQrPayload) async {
    try {
      final doctor = ref.read(authControllerProvider).user;
      final doctorId = doctor?.id ?? _doctorId;
      final doctorName = doctor?.name ?? 'Dokter ElderMed';
      final hospital = doctor?.doctorCredential?.hospital ?? 'RS Mitra';

      final linkRepo = ref.read(patientLinkRepositoryProvider);
      final notifRepo = ref.read(notificationRepositoryProvider);
      final auditRepo = ref.read(auditLogRepositoryProvider);

      final link = await linkRepo.linkByToken(
        linkedUserId: doctorId,
        codeOrQrPayload: codeOrQrPayload,
        relation: 'Dokter Penanggung Jawab',
      );

      if (ref.read(offlineDemoProvider)) {
        final now = DateTime.now();
        final patientName = link.patientName ?? 'Pasien';

        await notifRepo.addNotification(
          NotificationItem(
            id: 'notif-doc-link-${now.millisecondsSinceEpoch}',
            recipientId: doctorId,
            patientId: link.patientId,
            type: NotificationType.linkApproved,
            title: 'Pasien Baru Terhubung: $patientName',
            body:
                '$patientName berhasil ditambahkan melalui Kode/QR sekali pakai. Token pasien otomatis hangus.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.safe,
            isRead: false,
            createdAt: now,
          ),
        );

        await notifRepo.addNotification(
          NotificationItem(
            id: 'notif-pat-doc-link-${now.millisecondsSinceEpoch}',
            recipientId: link.patientId,
            patientId: link.patientId,
            type: NotificationType.linkApproved,
            title: '$doctorName ($hospital) Terhubung',
            body: 'Dokter kini dapat menyusun jadwal resep obat (read-only) dan memantau kepatuhan Anda. Kode/QR sekali pakai telah hangus.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.safe,
            isRead: false,
            createdAt: now,
          ),
        );

        await auditRepo.recordLog(
          AuditLog(
            id: 'aud-doc-link-${now.millisecondsSinceEpoch}',
            actorId: doctorId,
            actorName: doctorName,
            actorRole: doctor?.role,
            action: 'DOCTOR_LINKED_PATIENT',
            entity: 'patient_links',
            entityId: link.id,
            details:
                '$doctorName menautkan pasien $patientName via token 1x pakai.',
            timestamp: now,
          ),
        );
      }
      await loadAll(doctorId);
      if (link.isActive) {
        state = state.copyWith(selectedPatientId: link.patientId);
      }
      await ref
          .read(notificationControllerProvider.notifier)
          .loadNotifications(doctorId);
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  /// Creates an official `ScheduleSource.doctor` prescription schedule (read-only for patient & family).
  Future<void> saveDoctorPrescription({
    required String patientId,
    required Drug drug,
    required String dose,
    required MealRule mealRule,
    required List<String> localTimes,
    String? notes,
  }) async {
    final doctor = ref.read(authControllerProvider).user;
    final doctorId = doctor?.id ?? _doctorId;
    final doctorName = doctor?.name ?? 'Dokter ElderMed';

    final scheduleRepo = ref.read(scheduleRepositoryProvider);
    final linkRepo = ref.read(patientLinkRepositoryProvider);
    final notifRepo = ref.read(notificationRepositoryProvider);
    final auditRepo = ref.read(auditLogRepositoryProvider);

    final now = DateTime.now();
    final scheduleId = 'sch-rx-${now.millisecondsSinceEpoch}';
    final prescriptionId = 'rx-${now.millisecondsSinceEpoch}';

    final times = <ScheduleTime>[
      for (var i = 0; i < localTimes.length; i++)
        ScheduleTime(
          id: 'st-$scheduleId-$i',
          scheduleId: scheduleId,
          localTime: localTimes[i],
        ),
    ];

    final schedule = Schedule(
      id: scheduleId,
      patientId: patientId,
      drugId: drug.id,
      drugName: drug.displayName,
      drugStrength: drug.strength,
      source: ScheduleSource.doctor,
      prescriptionId: prescriptionId,
      doctorId: doctorId,
      doctorName: doctorName,
      prescriptionVersion: 1,
      dose: dose,
      mealRule: mealRule,
      notes: notes,
      startDate: now,
      times: times,
    );

    await scheduleRepo.createSchedule(schedule);

    if (ref.read(offlineDemoProvider)) {
      // Notify patient and linked family members about new doctor prescription
      await notifRepo.addNotification(
        NotificationItem(
          id: 'notif-rx-pat-${now.millisecondsSinceEpoch}',
          recipientId: patientId,
          patientId: patientId,
          type: NotificationType.prescriptionUpdated,
          title: 'Resep Dokter Baru: ${drug.displayName}',
          body:
              '$doctorName menambahkan jadwal ${drug.displayName} ($dose, ${localTimes.join(", ")}, ${mealRule.label}). Jadwal resep bersifat read-only.',
          deliveryStatus: DeliveryStatus.delivered,
          severity: InteractionSeverity.safe,
          isRead: false,
          createdAt: now,
        ),
      );

      final patientLinks = await linkRepo.getLinksForUser(patientId);
      for (final link in patientLinks) {
        if (link.patientId == patientId &&
            link.linkedUserId != doctorId &&
            link.isActive) {
          await notifRepo.addNotification(
            NotificationItem(
              id: 'notif-rx-fam-${link.linkedUserId}-${now.millisecondsSinceEpoch}',
              recipientId: link.linkedUserId,
              patientId: patientId,
              type: NotificationType.prescriptionUpdated,
              title:
                  'Resep Dokter Baru untuk ${link.patientName ?? "Orang Tua"}',
              body:
                  '$doctorName menjadwalkan ${drug.displayName} ($dose • ${localTimes.join(", ")}).',
              deliveryStatus: DeliveryStatus.delivered,
              isRead: false,
              createdAt: now,
            ),
          );
        }
      }

      await auditRepo.recordLog(
        AuditLog(
          id: 'aud-rx-${now.millisecondsSinceEpoch}',
          actorId: doctorId,
          actorName: doctorName,
          actorRole: doctor?.role,
          action: 'CREATE_DOCTOR_PRESCRIPTION',
          entity: 'schedules',
          entityId: scheduleId,
          details:
              'Resep dokter ${drug.displayName} ($dose) untuk pasien $patientId pada ${localTimes.join(", ")}.',
          timestamp: now,
        ),
      );
    }
    await loadAll(doctorId);
  }

  Future<void> deleteDoctorSchedule(String scheduleId) async {
    final scheduleRepo = ref.read(scheduleRepositoryProvider);
    await scheduleRepo.deleteDoctorSchedule(scheduleId);
    await loadAll(_doctorId);
  }
}

final doctorControllerProvider =
    NotifierProvider<DoctorController, DoctorDashboardState>(
      DoctorController.new,
    );
