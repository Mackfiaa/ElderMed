import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/schedule_slots.dart';
import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/models.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';

class LinkedParentSummary {
  const LinkedParentSummary({
    required this.link,
    required this.schedules,
    required this.occurrences,
    required this.patientDay,
  });

  final PatientLink link;
  final List<Schedule> schedules;
  final List<DoseOccurrence> occurrences;
  final List<DoseOccurrence> patientDay;

  String get patientId => link.patientId;
  String get patientName => link.patientName ?? 'Orang Tua';

  List<Schedule> get doctorSchedules =>
      schedules.where(isDoctorSchedule).toList();

  List<DoseOccurrence> get todayOccurrences =>
      [...patientDay]..sort((a, b) => a.dueAt.compareTo(b.dueAt));

  List<DoseOccurrence> get doctorTodayOccurrences => todayOccurrences
      .where((o) => o.source == ScheduleSource.doctor)
      .toList();

  List<DailyDoseItem> get dailyDoseItems =>
      buildDailyDoseItems(doctorSchedules, doctorTodayOccurrences);

  int get completedToday =>
      dailyDoseItems.where((i) => i.status == DoseStatus.onTime).length;

  int get totalToday => dailyDoseItems.length;

  int get missedToday =>
      dailyDoseItems.where((i) => i.status == DoseStatus.missed).length;
}

class FamilyDashboardState {
  const FamilyDashboardState({
    this.isLoading = false,
    this.loadError,
    this.parents = const [],
    this.selectedPatientId,
    this.activeTabIndex = 0,
    this.silentReminderEnabled = true,
  });

  final bool isLoading;
  final String? loadError;
  final List<LinkedParentSummary> parents;
  final String? selectedPatientId;
  final int activeTabIndex;
  final bool silentReminderEnabled;

  LinkedParentSummary? get selectedParent {
    if (parents.isEmpty) return null;
    if (selectedPatientId != null) {
      for (final p in parents) {
        if (p.patientId == selectedPatientId) return p;
      }
    }
    return parents.first;
  }

  FamilyDashboardState copyWith({
    bool? isLoading,
    String? loadError,
    bool clearError = false,
    List<LinkedParentSummary>? parents,
    String? selectedPatientId,
    int? activeTabIndex,
    bool? silentReminderEnabled,
  }) {
    return FamilyDashboardState(
      isLoading: isLoading ?? this.isLoading,
      loadError: clearError ? null : loadError ?? this.loadError,
      parents: parents ?? this.parents,
      selectedPatientId: selectedPatientId ?? this.selectedPatientId,
      activeTabIndex: activeTabIndex ?? this.activeTabIndex,
      silentReminderEnabled:
          silentReminderEnabled ?? this.silentReminderEnabled,
    );
  }
}

class FamilyController extends Notifier<FamilyDashboardState> {
  int _loadVersion = 0;

  @override
  FamilyDashboardState build() {
    ref.onDispose(() => _loadVersion++);
    final user = ref.watch(authControllerProvider).user;
    if (user != null && user.role.apiValue == 'anak') {
      Future<void>.microtask(() => loadAll(user.id));
    }
    return const FamilyDashboardState(isLoading: true);
  }

  String get _userId =>
      ref.read(authControllerProvider).user?.id ?? 'usr-family-01';

  void setTabIndex(int index) {
    state = state.copyWith(activeTabIndex: index);
    if (index == 0 || index == 2) {
      Future<void>.microtask(() => loadAll(_userId));
    }
    if (index == 3) {
      Future<void>.microtask(
        () => ref
            .read(notificationControllerProvider.notifier)
            .loadNotifications(_userId),
      );
    }
  }

  void selectParent(String patientId) {
    state = state.copyWith(selectedPatientId: patientId);
  }

  void toggleSilentReminder(bool enabled) {
    state = state.copyWith(silentReminderEnabled: enabled);
  }

  Future<void> loadAll([String? familyUserId]) async {
    final targetUserId = familyUserId ?? _userId;
    final version = ++_loadVersion;
    final owner = ref.read(authControllerProvider).user?.id;
    if (owner == null) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final linkRepo = ref.read(patientLinkRepositoryProvider);
      final scheduleRepo = ref.read(scheduleRepositoryProvider);

      final links = await linkRepo.getLinksForUser(targetUserId);
      final activeParentLinks = links
          .where(
            (l) =>
                l.linkedUserId == targetUserId &&
                l.consentStatus == ConsentStatus.active,
          )
          .toList();

      final summaries = <LinkedParentSummary>[];
      for (final link in activeParentLinks) {
        final schedules = await scheduleRepo.getSchedules(link.patientId);
        final occurrences = await scheduleRepo.getAdherenceHistory(
          patientId: link.patientId,
          range: 'monthly',
        );
        summaries.add(
          LinkedParentSummary(
            link: link,
            schedules: schedules,
            occurrences: occurrences,
            patientDay: await scheduleRepo.getAdherenceHistory(
              patientId: link.patientId,
              range: "daily",
            ),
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
        parents: summaries,
        selectedPatientId: resolvedSelected,
      );
    } catch (e) {
      if (version == _loadVersion &&
          ref.read(authControllerProvider).user?.id == owner) {
        state = FamilyDashboardState(loadError: e.toString());
      }
    }
  }

  /// Connects to an Elderly account using a strictly single-use 6-digit code or QR payload.
  /// Immediately consumes the token and logs connection notifications on BOTH sides!
  Future<String?> connectParent(String codeOrQrPayload) async {
    try {
      final user = ref.read(authControllerProvider).user;
      final userId = user?.id ?? _userId;
      final userName = user?.name ?? 'Anak / Keluarga';
      final relation = user?.familyRelation ?? 'Anak Kandung';

      final linkRepo = ref.read(patientLinkRepositoryProvider);
      final notifRepo = ref.read(notificationRepositoryProvider);
      final auditRepo = ref.read(auditLogRepositoryProvider);

      final link = await linkRepo.linkByToken(
        linkedUserId: userId,
        codeOrQrPayload: codeOrQrPayload,
        relation: relation,
      );

      if (ref.read(offlineDemoProvider)) {
        final now = DateTime.now();
        final parentName = link.patientName ?? 'Orang Tua';

        // Log notification for Family (Anak)
        await notifRepo.addNotification(
          NotificationItem(
            id: 'notif-link-anak-${now.millisecondsSinceEpoch}',
            recipientId: userId,
            patientId: link.patientId,
            type: NotificationType.linkApproved,
            title: 'Berhasil Terhubung ke $parentName',
            body:
                'Koneksi akun via Kode/QR sekali pakai berhasil. Token milik $parentName otomatis hangus dan tidak dapat dipakai ulang.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.safe,
            isRead: false,
            createdAt: now,
          ),
        );

        // Log notification for Elderly (Orang Tua)
        await notifRepo.addNotification(
          NotificationItem(
            id: 'notif-link-parent-${now.millisecondsSinceEpoch}',
            recipientId: link.patientId,
            patientId: link.patientId,
            type: NotificationType.linkApproved,
            title: '$userName ($relation) Terhubung via Kode/QR Sekali Pakai',
            body:
                '$userName berhasil terhubung ke akun Anda. Kode/QR sekali pakai yang digunakan kini otomatis hangus.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.safe,
            isRead: false,
            createdAt: now,
          ),
        );

        await auditRepo.recordLog(
          AuditLog(
            id: 'aud-link-${now.millisecondsSinceEpoch}',
            actorId: userId,
            actorName: userName,
            actorRole: user?.role,
            action: 'LINK_PATIENT_SINGLE_USE_TOKEN',
            entity: 'patient_links',
            entityId: link.id,
            details:
                '$userName terhubung ke $parentName via token sekali pakai.',
            timestamp: now,
          ),
        );
      }
      await loadAll(userId);
      if (link.isActive) {
        state = state.copyWith(selectedPatientId: link.patientId);
      }
      await ref
          .read(notificationControllerProvider.notifier)
          .loadNotifications(userId);
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }
}

final familyControllerProvider =
    NotifierProvider<FamilyController, FamilyDashboardState>(
      FamilyController.new,
    );
