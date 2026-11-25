import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/models.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';

class ElderlyDashboardState {
  const ElderlyDashboardState({
    this.isLoading = false,
    this.loadError,
    this.latestToken,
    this.schedules = const [],
    this.allOccurrences = const [],
    this.patientDay,
    this.hospitals = const [],
    this.previewEmptyState = false,
    this.activeTabIndex = 0,
  });

  final bool isLoading;
  final String? loadError;
  final LinkToken? latestToken;
  final List<Schedule> schedules;
  final List<DoseOccurrence> allOccurrences;
  final List<DoseOccurrence>? patientDay;
  final List<PartnerHospital> hospitals;

  /// Allows easy 1-tap toggle on Demo Account to inspect Empty State vs Active State.
  /// Newly registered Orang Tua accounts naturally have `schedules.isEmpty` -> Empty State.
  final bool previewEmptyState;
  final int activeTabIndex;

  bool get isEmptyState => previewEmptyState || schedules.isEmpty;

  List<DoseOccurrence> get todayOccurrences {
    if (patientDay != null) {
      return [...patientDay!]..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    }
    final now = DateTime.now();
    return allOccurrences
        .where(
          (o) =>
              o.dueAt.year == now.year &&
              o.dueAt.month == now.month &&
              o.dueAt.day == now.day,
        )
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
  }

  /// Next actionable occurrence for the 15-minute Reminder screen.
  DoseOccurrence? get nextActionableOccurrence {
    final today = todayOccurrences;
    final dueList = today.where((o) => o.status == DoseStatus.due).toList();
    if (dueList.isNotEmpty) return dueList.first;
    final upcomingList = today
        .where((o) => o.status == DoseStatus.upcoming)
        .toList();
    if (upcomingList.isNotEmpty) return upcomingList.first;
    return today.isNotEmpty ? today.last : null;
  }

  ElderlyDashboardState copyWith({
    bool? isLoading,
    String? loadError,
    bool clearError = false,
    LinkToken? latestToken,
    bool clearToken = false,
    List<Schedule>? schedules,
    List<DoseOccurrence>? allOccurrences,
    List<DoseOccurrence>? patientDay,
    List<PartnerHospital>? hospitals,
    bool? previewEmptyState,
    int? activeTabIndex,
  }) {
    return ElderlyDashboardState(
      isLoading: isLoading ?? this.isLoading,
      loadError: clearError ? null : loadError ?? this.loadError,
      latestToken: clearToken ? null : (latestToken ?? this.latestToken),
      schedules: schedules ?? this.schedules,
      allOccurrences: allOccurrences ?? this.allOccurrences,
      patientDay: patientDay ?? this.patientDay,
      hospitals: hospitals ?? this.hospitals,
      previewEmptyState: previewEmptyState ?? this.previewEmptyState,
      activeTabIndex: activeTabIndex ?? this.activeTabIndex,
    );
  }
}

class ElderlyController extends Notifier<ElderlyDashboardState> {
  int _loadVersion = 0;

  @override
  ElderlyDashboardState build() {
    ref.onDispose(() => _loadVersion++);
    final user = ref.watch(authControllerProvider).user;
    if (user != null && user.role.apiValue == 'orang_tua') {
      Future<void>.microtask(() => loadAll(user.id));
    }
    return const ElderlyDashboardState(isLoading: true);
  }

  String get _patientId =>
      ref.read(authControllerProvider).user?.id ?? 'usr-elderly-01';

  void setTabIndex(int index) {
    state = state.copyWith(activeTabIndex: index);
  }

  void toggleEmptyStatePreview() {
    state = state.copyWith(previewEmptyState: !state.previewEmptyState);
  }

  Future<void> loadAll([String? patientId]) async {
    final targetId = patientId ?? _patientId;
    final version = ++_loadVersion;
    final owner = ref.read(authControllerProvider).user?.id;
    if (owner == null) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final linkRepo = ref.read(patientLinkRepositoryProvider);
      final scheduleRepo = ref.read(scheduleRepositoryProvider);
      final hospitalRepo = ref.read(partnerHospitalRepositoryProvider);

      var latestToken = await linkRepo.getLatestToken(targetId);
      if (ref.read(offlineDemoProvider)) {
        latestToken ??= await linkRepo.generateSingleUseToken(targetId);
      } else if (latestToken != null &&
          latestToken.isValid &&
          latestToken.id == state.latestToken?.id) {
        latestToken = latestToken.copyWith(
          displayCode: state.latestToken?.displayCode,
          qrPayload: state.latestToken?.qrPayload,
        );
      }

      final schedules = await scheduleRepo.getSchedules(targetId);
      final occurrences = await scheduleRepo.getAdherenceHistory(
        patientId: targetId,
        range: 'monthly',
      );
      final daily = await scheduleRepo.getAdherenceHistory(
        patientId: targetId,
        range: 'daily',
      );
      final allHospitals = await hospitalRepo.getPartnerHospitals();
      final activeHospitals = allHospitals
          .where((h) => h.isVerifiedPartner)
          .toList();

      if (version != _loadVersion ||
          ref.read(authControllerProvider).user?.id != owner) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        latestToken: latestToken,
        clearToken: latestToken == null,
        patientDay: daily,
        schedules: schedules,
        allOccurrences: occurrences,
        hospitals: activeHospitals,
      );
    } catch (e) {
      if (version == _loadVersion &&
          ref.read(authControllerProvider).user?.id == owner) {
        state = ElderlyDashboardState(loadError: e.toString());
      }
    }
  }

  Future<LinkToken> generateNewSingleUseToken() async {
    final linkRepo = ref.read(patientLinkRepositoryProvider);
    final token = await linkRepo.generateSingleUseToken(_patientId);
    state = state.copyWith(latestToken: token);
    return token;
  }

  /// Simulates 1-time consumption of the single-use code/QR by a linked family/doctor,
  /// immediately expiring the token and logging a Connection History notification.
  Future<void> simulateTokenUsed({
    String connectedByName = 'Raka Pratama (Anak)',
  }) async {
    final current = state.latestToken;
    if (current == null || !current.isValid) return;

    final linkRepo = ref.read(patientLinkRepositoryProvider);
    final consumed = await linkRepo.consumeToken(current.id);
    state = state.copyWith(latestToken: consumed);

    final now = DateTime.now();
    await ref
        .read(notificationControllerProvider.notifier)
        .addAndRefresh(
          NotificationItem(
            id: 'notif-link-${now.millisecondsSinceEpoch}',
            recipientId: _patientId,
            patientId: _patientId,
            type: NotificationType.linkApproved,
            title: 'Koneksi Akun Berhasil (Kode Sekali Pakai)',
            body:
                '$connectedByName berhasil terhubung menggunakan kode ${current.formattedDisplayCode} / QR sekali pakai. Kode tersebut kini otomatis hangus.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.safe,
            isRead: false,
            createdAt: now,
          ),
        );
  }

  Future<void> saveManualSchedule({
    String? existingScheduleId,
    required String drugId,
    required String drugName,
    String? drugStrength,
    required String dose,
    required MealRule mealRule,
    required List<String> localTimes,
    String? notes,
  }) async {
    final scheduleRepo = ref.read(scheduleRepositoryProvider);
    final scheduleId =
        existingScheduleId ??
        'sch-manual-${DateTime.now().millisecondsSinceEpoch}';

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
      patientId: _patientId,
      drugId: drugId,
      drugName: drugName,
      drugStrength: drugStrength,
      source: ScheduleSource.manual,
      dose: dose,
      mealRule: mealRule,
      notes: notes,
      startDate: DateTime.now(),
      times: times,
    );

    if (existingScheduleId != null) {
      await scheduleRepo.updateSchedule(schedule);
    } else {
      await scheduleRepo.createSchedule(schedule);
    }

    state = state.copyWith(previewEmptyState: false);
    await loadAll(_patientId);
  }

  Future<void> deleteManualSchedule(String scheduleId) async {
    final scheduleRepo = ref.read(scheduleRepositoryProvider);
    await scheduleRepo.deleteManualSchedule(scheduleId);
    await loadAll(_patientId);
  }

  /// Idempotent `ON TIME` confirmation for the 15-minute alarm screen.
  Future<DoseOccurrence> confirmDoseOnTime(DoseOccurrence occurrence) async {
    final scheduleRepo = ref.read(scheduleRepositoryProvider);
    final now = DateTime.now();
    final updated = await scheduleRepo.markDoseTaken(
      occurrenceId: occurrence.id,
      idempotencyKey: occurrence.uniqueKey,
      timestamp: now,
    );

    if (!ref.read(offlineDemoProvider)) {
      await loadAll(_patientId);
      return updated;
    }
    await ref
        .read(notificationControllerProvider.notifier)
        .addAndRefresh(
          NotificationItem(
            id: 'notif-taken-${now.millisecondsSinceEpoch}',
            recipientId: _patientId,
            occurrenceId: occurrence.id,
            patientId: _patientId,
            type: NotificationType.doseTaken,
            title: 'Obat Diminum Tepat Waktu (ON TIME)',
            body:
                '${occurrence.drugName ?? "Obat"} (${occurrence.dose ?? "1 dosis"}) berhasil dikonfirmasi dalam jendela 15 menit.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.safe,
            isRead: false,
            createdAt: now,
          ),
        );

    // Sync notification to linked family members (Anak)
    final linkRepo = ref.read(patientLinkRepositoryProvider);
    final notifRepo = ref.read(notificationRepositoryProvider);
    final links = await linkRepo.getLinksForUser(_patientId);
    final patientName =
        ref.read(authControllerProvider).user?.name ?? 'Orang Tua';
    for (final link in links) {
      if (link.patientId == _patientId && link.isActive) {
        await notifRepo.addNotification(
          NotificationItem(
            id: 'notif-taken-sync-${link.linkedUserId}-${now.millisecondsSinceEpoch}',
            recipientId: link.linkedUserId,
            occurrenceId: occurrence.id,
            patientId: _patientId,
            type: NotificationType.doseTaken,
            title: '$patientName Minum Obat Tepat Waktu',
            body:
                '${occurrence.drugName ?? "Obat"} berhasil dikonfirmasi ON TIME dalam batas 15 menit.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.safe,
            isRead: false,
            createdAt: now,
          ),
        );
      }
    }

    await loadAll(_patientId);
    return updated;
  }

  /// Idempotent `MISSED` recording when the 15-minute alarm window expires.
  Future<DoseOccurrence> markDoseMissedTimeout(
    DoseOccurrence occurrence,
  ) async {
    final scheduleRepo = ref.read(scheduleRepositoryProvider);
    final now = DateTime.now();
    final updated = await scheduleRepo.markDoseMissed(
      occurrenceId: occurrence.id,
      idempotencyKey: '${occurrence.uniqueKey}_missed',
    );

    if (!ref.read(offlineDemoProvider)) {
      await loadAll(_patientId);
      return updated;
    }
    await ref
        .read(notificationControllerProvider.notifier)
        .addAndRefresh(
          NotificationItem(
            id: 'notif-missed-${now.millisecondsSinceEpoch}',
            recipientId: _patientId,
            occurrenceId: occurrence.id,
            patientId: _patientId,
            type: NotificationType.doseMissed,
            title: 'Dosis Obat Terlewat (MISSED)',
            body:
                '${occurrence.drugName ?? "Obat"} melewati batas waktu konfirmasi 15 menit dan tercatat Terlewat. Notifikasi dikirim ke keluarga.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.dangerous,
            isRead: false,
            createdAt: now,
          ),
        );

    // Sync MISSED notification to linked family & doctor
    final linkRepo = ref.read(patientLinkRepositoryProvider);
    final notifRepo = ref.read(notificationRepositoryProvider);
    final links = await linkRepo.getLinksForUser(_patientId);
    final patientName =
        ref.read(authControllerProvider).user?.name ?? 'Orang Tua';
    for (final link in links) {
      if (link.patientId == _patientId && link.isActive) {
        await notifRepo.addNotification(
          NotificationItem(
            id: 'notif-missed-sync-${link.linkedUserId}-${now.millisecondsSinceEpoch}',
            recipientId: link.linkedUserId,
            occurrenceId: occurrence.id,
            patientId: _patientId,
            type: NotificationType.doseMissed,
            title: 'Dosis Terlewat (MISSED) • $patientName',
            body:
                '${occurrence.drugName ?? "Obat"} melewati batas konfirmasi 15 menit. Mohon segera hubungi $patientName.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.dangerous,
            isRead: false,
            createdAt: now,
          ),
        );
      }
    }

    await loadAll(_patientId);
    return updated;
  }

  Future<DoseOccurrence> triggerFreshDemoAlarm() async {
    final scheduleRepo = ref.read(scheduleRepositoryProvider);
    final occ = await scheduleRepo.triggerDemoReminderOccurrence(
      patientId: _patientId,
    );
    await loadAll(_patientId);
    return occ;
  }
}

final elderlyControllerProvider =
    NotifierProvider<ElderlyController, ElderlyDashboardState>(
      ElderlyController.new,
    );
