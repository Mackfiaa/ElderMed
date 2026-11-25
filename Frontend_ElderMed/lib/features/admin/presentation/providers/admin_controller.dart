import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/enums/user_role.dart';
import '../../../../domain/models/models.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';

class AdminState {
  const AdminState({
    this.isLoading = false,
    this.loadError,
    this.users = const [],
    this.links = const [],
    this.tokens = const [],
    this.drugs = const [],
    this.rules = const [],
    this.hospitals = const [],
    this.auditLogs = const [],
    this.notifications = const [],
    this.activeTabIndex = 0,
    this.activeCatalogSubTab = 0,
  });

  final bool isLoading;
  final String? loadError;
  final List<UserProfile> users;
  final List<PatientLink> links;
  final List<LinkToken> tokens;
  final List<Drug> drugs;
  final List<DrugInteractionRule> rules;
  final List<PartnerHospital> hospitals;
  final List<AuditLog> auditLogs;
  final List<NotificationItem> notifications;
  final int activeTabIndex;

  /// 0: Katalog Obat | 1: Aturan Interaksi | 2: Rumah Sakit Mitra
  final int activeCatalogSubTab;

  int countUsersByRole(UserRole role) =>
      users.where((u) => u.role == role).length;

  int get activeLinksCount =>
      links.where((l) => l.consentStatus == ConsentStatus.active).length;

  int get pendingDoctorsCount => users
      .where(
        (u) =>
            u.role == UserRole.dokter &&
            u.doctorCredential?.verificationStatus ==
                DoctorVerificationStatus.pending,
      )
      .length;

  int get unreadNotificationsCount =>
      notifications.where((n) => !n.isRead).length;

  UserProfile? findUserById(String userId) {
    for (final u in users) {
      if (u.id == userId) return u;
    }
    return null;
  }

  Drug? findDrugById(String drugId) {
    for (final d in drugs) {
      if (d.id == drugId) return d;
    }
    return null;
  }

  List<PatientLink> linksForUser(String userId) => links
      .where((l) => l.patientId == userId || l.linkedUserId == userId)
      .toList();

  List<LinkToken> tokensForUser(String userId) =>
      tokens
          .where((t) => t.patientId == userId || t.usedByUserId == userId)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  AdminState copyWith({
    bool? isLoading,
    String? loadError,
    bool clearError = false,
    List<UserProfile>? users,
    List<PatientLink>? links,
    List<LinkToken>? tokens,
    List<Drug>? drugs,
    List<DrugInteractionRule>? rules,
    List<PartnerHospital>? hospitals,
    List<AuditLog>? auditLogs,
    List<NotificationItem>? notifications,
    int? activeTabIndex,
    int? activeCatalogSubTab,
  }) {
    return AdminState(
      isLoading: isLoading ?? this.isLoading,
      loadError: clearError ? null : loadError ?? this.loadError,
      users: users ?? this.users,
      links: links ?? this.links,
      tokens: tokens ?? this.tokens,
      drugs: drugs ?? this.drugs,
      rules: rules ?? this.rules,
      hospitals: hospitals ?? this.hospitals,
      auditLogs: auditLogs ?? this.auditLogs,
      notifications: notifications ?? this.notifications,
      activeTabIndex: activeTabIndex ?? this.activeTabIndex,
      activeCatalogSubTab: activeCatalogSubTab ?? this.activeCatalogSubTab,
    );
  }
}

class AdminController extends Notifier<AdminState> {
  int _loadVersion = 0;

  @override
  AdminState build() {
    ref.onDispose(() => _loadVersion++);
    final user = ref.watch(authControllerProvider).user;
    if (user != null && user.role.apiValue == 'admin') {
      Future<void>.microtask(() => loadAll());
    }
    return const AdminState(isLoading: true);
  }

  String get _adminId =>
      ref.read(authControllerProvider).user?.id ?? 'usr-admin-01';

  String get _adminName =>
      ref.read(authControllerProvider).user?.name ?? 'Admin Klinis ElderMed';

  void setTabIndex(int index) {
    state = state.copyWith(activeTabIndex: index);
    Future<void>.microtask(() => loadAll());
  }

  void openCatalogSubTab(int subTabIndex) {
    state = state.copyWith(activeTabIndex: 2, activeCatalogSubTab: subTabIndex);
    Future<void>.microtask(() => loadAll());
  }

  void setCatalogSubTab(int subTabIndex) {
    state = state.copyWith(activeCatalogSubTab: subTabIndex);
  }

  Future<void> loadAll() async {
    final version = ++_loadVersion;
    final owner = ref.read(authControllerProvider).user?.id;
    if (owner == null) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final linkRepo = ref.read(patientLinkRepositoryProvider);
      final drugRepo = ref.read(drugRepositoryProvider);
      final interactionRepo = ref.read(interactionRepositoryProvider);
      final hospitalRepo = ref.read(partnerHospitalRepositoryProvider);
      final auditRepo = ref.read(auditLogRepositoryProvider);
      final notifRepo = ref.read(notificationRepositoryProvider);

      final users = await authRepo.listAllUsers();
      final links = await linkRepo.getAllLinks();
      final tokens = await linkRepo.getAllTokens();
      final drugs = await drugRepo.getDrugs();
      final rules = await interactionRepo.getAllRules();
      final hospitals = await hospitalRepo.getPartnerHospitals();
      final auditLogs = await auditRepo.getAuditLogs();
      final notifications = await notifRepo.getNotifications(_adminId);

      if (version != _loadVersion ||
          ref.read(authControllerProvider).user?.id != owner) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        users: users,
        links: links,
        tokens: tokens,
        drugs: drugs,
        rules: rules,
        hospitals: hospitals,
        auditLogs: auditLogs,
        notifications: notifications,
      );
    } catch (e) {
      if (version == _loadVersion &&
          ref.read(authControllerProvider).user?.id == owner) {
        state = AdminState(loadError: e.toString());
      }
    }
  }

  Future<void> _logAudit({
    required String action,
    required String entity,
    required String entityId,
    required String details,
  }) async {
    if (!ref.read(offlineDemoProvider)) return;
    await ref
        .read(auditLogRepositoryProvider)
        .recordLog(
          AuditLog(
            id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
            actorId: _adminId,
            actorName: _adminName,
            actorRole: UserRole.admin,
            action: action,
            entity: entity,
            entityId: entityId,
            details: details,
            timestamp: DateTime.now(),
          ),
        );
  }

  // ==================== USER CRUD & DOCTOR VERIFICATION ====================

  Future<String?> createUser(
    UserProfile profile, {
    String password = 'eldermed123',
  }) async {
    try {
      await ref
          .read(authRepositoryProvider)
          .createUserAsAdmin(profile, password: password);
      await _logAudit(
        action: 'CREATE_USER',
        entity: 'profiles',
        entityId: profile.id,
        details:
            'Menambahkan pengguna baru ${profile.name} (${profile.role.label}).',
      );
      await loadAll();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> updateUser(UserProfile profile) async {
    await ref.read(authRepositoryProvider).updateUserProfile(profile);
    await _logAudit(
      action: 'UPDATE_USER',
      entity: 'profiles',
      entityId: profile.id,
      details:
          'Memperbarui profil ${profile.name} (${profile.role.label}, status: ${profile.isActive ? "Aktif" : "Nonaktif"}).',
    );
    await loadAll();
  }

  Future<void> deleteUser(UserProfile profile) async {
    await ref.read(authRepositoryProvider).deleteUser(profile.id);
    await _logAudit(
      action: 'DELETE_USER',
      entity: 'profiles',
      entityId: profile.id,
      details: 'Menghapus akun pengguna ${profile.name} (${profile.email}).',
    );
    await loadAll();
  }

  Future<void> verifyDoctor({
    required UserProfile doctor,
    required DoctorVerificationStatus status,
  }) async {
    await ref
        .read(authRepositoryProvider)
        .updateDoctorVerification(doctorUserId: doctor.id, status: status);

    final action = status == DoctorVerificationStatus.verified
        ? 'APPROVE_DOCTOR_STR_SIP'
        : 'REJECT_DOCTOR_STR_SIP';
    await _logAudit(
      action: action,
      entity: 'doctor_credentials',
      entityId: doctor.id,
      details:
          '${status == DoctorVerificationStatus.verified ? "Menyetujui" : "Menolak"} STR/SIP ${doctor.name} (${doctor.doctorCredential?.strNumber ?? "-"}).',
    );

    if (ref.read(offlineDemoProvider)) {
      // Notify the doctor about verification outcome
      final now = DateTime.now();
      await ref
          .read(notificationRepositoryProvider)
          .addNotification(
            NotificationItem(
              id: 'notif-doc-ver-${now.millisecondsSinceEpoch}',
              recipientId: doctor.id,
              patientId: doctor.id,
              type: NotificationType.system,
              title: status == DoctorVerificationStatus.verified
                  ? 'Kredensial STR/SIP Anda Disetujui'
                  : 'Verifikasi STR/SIP Anda Ditolak',
              body: status == DoctorVerificationStatus.verified
                  ? 'Admin ElderMed telah menyetujui kredensial STR/SIP Anda. Akses penuh resep pasien aktif.'
                  : 'Mohon periksa kembali nomor STR/SIP dan data Rumah Sakit Anda lalu hubungi Admin.',
              deliveryStatus: DeliveryStatus.delivered,
              severity: status == DoctorVerificationStatus.verified
                  ? InteractionSeverity.safe
                  : InteractionSeverity.dangerous,
              isRead: false,
              createdAt: now,
            ),
          );
    }
    await loadAll();
  }

  // ==================== DRUG CATALOG CRUD ====================

  Future<void> createDrug(Drug drug) async {
    await ref.read(drugRepositoryProvider).createDrug(drug);
    await _logAudit(
      action: 'CREATE_DRUG',
      entity: 'drugs',
      entityId: drug.id,
      details:
          'Menambahkan obat baru "${drug.displayName}" (${drug.genericName}) beserta konten suara TTS.',
    );
    await loadAll();
  }

  Future<void> updateDrug(Drug drug) async {
    await ref.read(drugRepositoryProvider).updateDrug(drug);
    await _logAudit(
      action: 'UPDATE_DRUG',
      entity: 'drugs',
      entityId: drug.id,
      details: 'Memperbarui informasi & konten TTS obat "${drug.displayName}".',
    );
    await loadAll();
  }

  Future<void> deleteDrug(Drug drug) async {
    await ref.read(drugRepositoryProvider).deleteDrug(drug.id);
    await _logAudit(
      action: 'DELETE_DRUG',
      entity: 'drugs',
      entityId: drug.id,
      details: 'Menghapus obat "${drug.displayName}" dari Master Katalog.',
    );
    await loadAll();
  }

  // ==================== INTERACTION RULES CRUD ====================

  Future<void> createRule(DrugInteractionRule rule) async {
    await ref.read(interactionRepositoryProvider).createRule(rule);
    await _logAudit(
      action: 'CREATE_INTERACTION_RULE',
      entity: 'drug_interaction_rules',
      entityId: rule.id,
      details:
          'Menambahkan aturan ${rule.severity.apiValue}: ${rule.drugAName ?? rule.drugAId} + ${rule.drugBName ?? rule.drugBId}.',
    );
    await loadAll();
  }

  Future<void> updateRule(DrugInteractionRule rule) async {
    await ref.read(interactionRepositoryProvider).updateRule(rule);
    await _logAudit(
      action: 'UPDATE_INTERACTION_RULE',
      entity: 'drug_interaction_rules',
      entityId: rule.id,
      details:
          'Memperbarui aturan ${rule.severity.apiValue}: ${rule.drugAName ?? rule.drugAId} + ${rule.drugBName ?? rule.drugBId}.',
    );
    await loadAll();
  }

  Future<void> deleteRule(DrugInteractionRule rule) async {
    await ref.read(interactionRepositoryProvider).deleteRule(rule.id);
    await _logAudit(
      action: 'DELETE_INTERACTION_RULE',
      entity: 'drug_interaction_rules',
      entityId: rule.id,
      details:
          'Menghapus aturan interaksi ${rule.drugAName ?? rule.drugAId} + ${rule.drugBName ?? rule.drugBId}.',
    );
    await loadAll();
  }

  // ==================== PARTNER HOSPITALS CRUD ====================

  Future<void> createHospital(PartnerHospital hospital) async {
    await ref.read(partnerHospitalRepositoryProvider).createHospital(hospital);
    await _logAudit(
      action: 'CREATE_HOSPITAL',
      entity: 'partner_hospitals',
      entityId: hospital.id,
      details:
          'Menambahkan RS Mitra "${hospital.name}" (${hospital.city}) — tersinkron ke Empty State Orang Tua.',
    );
    await loadAll();
  }

  Future<void> updateHospital(PartnerHospital hospital) async {
    await ref.read(partnerHospitalRepositoryProvider).updateHospital(hospital);
    await _logAudit(
      action: 'UPDATE_HOSPITAL',
      entity: 'partner_hospitals',
      entityId: hospital.id,
      details:
          'Memperbarui RS Mitra "${hospital.name}" (Status: ${hospital.isVerifiedPartner ? "Aktif" : "Nonaktif"}).',
    );
    await loadAll();
  }

  Future<void> deleteHospital(PartnerHospital hospital) async {
    await ref
        .read(partnerHospitalRepositoryProvider)
        .deleteHospital(hospital.id);
    await _logAudit(
      action: 'DELETE_HOSPITAL',
      entity: 'partner_hospitals',
      entityId: hospital.id,
      details: 'Menghapus RS Mitra "${hospital.name}".',
    );
    await loadAll();
  }

  // ==================== NOTIFICATIONS ====================

  Future<void> markNotificationRead(String notificationId) async {
    await ref.read(notificationRepositoryProvider).markAsRead(notificationId);
    await loadAll();
    await ref
        .read(notificationControllerProvider.notifier)
        .loadNotifications(_adminId);
  }

  Future<void> markAllNotificationsRead() async {
    await ref.read(notificationRepositoryProvider).markAllAsRead(_adminId);
    await loadAll();
    await ref
        .read(notificationControllerProvider.notifier)
        .loadNotifications(_adminId);
  }
}

final adminControllerProvider = NotifierProvider<AdminController, AdminState>(
  AdminController.new,
);
