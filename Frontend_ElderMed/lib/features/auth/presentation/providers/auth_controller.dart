import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/remote/api_client.dart';
import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/enums/user_role.dart';
import '../../../../domain/models/audit_log.dart';
import '../../../../domain/models/notification_item.dart';
import '../../../../domain/models/partner_hospital.dart';
import '../../../../domain/models/user_profile.dart';
import '../../../../domain/repositories/auth_repository.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
    this.legalConsentAcceptedAt,
    this.rememberMe = true,
  });

  final UserProfile? user;
  final bool isLoading;
  final String? errorMessage;
  final DateTime? legalConsentAcceptedAt;
  final bool rememberMe;

  bool get isAuthenticated => user != null;
  bool get hasAcceptedLegalConsent => legalConsentAcceptedAt != null;

  AuthState copyWith({
    UserProfile? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    DateTime? legalConsentAcceptedAt,
    bool clearConsent = false,
    bool? rememberMe,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      legalConsentAcceptedAt: clearConsent
          ? null
          : (legalConsentAcceptedAt ?? this.legalConsentAcceptedAt),
      rememberMe: rememberMe ?? this.rememberMe,
    );
  }
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    if (!ref.watch(offlineDemoProvider)) {
      final api = ref.watch(apiClientProvider);
      api.onSessionExpired = () => state = const AuthState(
        errorMessage: 'Sesi berakhir. Silakan masuk kembali.',
      );
      ref.onDispose(() => api.onSessionExpired = null);
    }
    return const AuthState();
  }

  void toggleRememberMe(bool value) {
    state = state.copyWith(rememberMe: value);
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  void acceptLegalConsent() {
    state = state.copyWith(
      legalConsentAcceptedAt: DateTime.now(),
      clearError: true,
    );
  }

  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final user = await authRepo.login(
        identifier: identifier,
        password: password,
      );
      state = state.copyWith(user: user, isLoading: false, clearError: true);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Terjadi kendala saat masuk. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<bool> demoLogin(UserRole role) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final user = await authRepo.demoLogin(role);
      state = state.copyWith(user: user, isLoading: false, clearError: true);
      return true;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal masuk dengan akun demo. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<bool> register({
    required UserRole role,
    required String name,
    required String email,
    required String phone,
    required String password,
    String? familyRelation,
    String? strNumber,
    String? sipNumber,
    String? hospital,
    String? partnerHospitalId,
    String? specialization,
  }) async {
    final consentTime = state.legalConsentAcceptedAt;
    if (consentTime == null) {
      state = state.copyWith(
        errorMessage: 'Persetujuan Syarat & Ketentuan serta Kebijakan Privasi wajib disetujui terlebih dahulu.',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final auditRepo = ref.read(auditLogRepositoryProvider);

      final user = await authRepo.register(
        RegistrationRequest(
          role: role,
          name: name,
          email: email,
          phone: phone,
          password: password,
          consentAcceptedAt: consentTime,
          familyRelation: familyRelation,
          strNumber: strNumber,
          sipNumber: sipNumber,
          hospital: hospital,
          partnerHospitalId: partnerHospitalId,
          specialization: specialization,
        ),
      );

      if (!ref.read(offlineDemoProvider)) {
        state = state.copyWith(user: user, isLoading: false, clearError: true);
        return true;
      }
      await auditRepo.recordLog(
        AuditLog(
          id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
          actorId: user.id,
          actorName: user.name,
          actorRole: user.role,
          action: 'USER_REGISTERED',
          entity: 'profiles',
          entityId: user.id,
          details: role == UserRole.dokter
              ? 'Registrasi Dokter (${user.doctorCredential?.hospital}) dengan status verifikasi STR/SIP PENDING.'
              : 'Registrasi akun baru peran ${role.label} dengan persetujuan UU PDP.',
          timestamp: DateTime.now(),
        ),
      );

      if (role == UserRole.dokter) {
        final notifRepo = ref.read(notificationRepositoryProvider);
        final now = DateTime.now();
        await notifRepo.addNotification(
          NotificationItem(
            id: 'notif-admin-doc-${now.millisecondsSinceEpoch}',
            recipientId: 'usr-admin-01',
            patientId: user.id,
            type: NotificationType.linkRequest,
            title: 'Pendaftaran Dokter Baru Menunggu Verifikasi STR/SIP',
            body:
                '${user.name} (${user.doctorCredential?.hospital ?? "-"}) mendaftar dengan STR ${user.doctorCredential?.strNumber ?? "-"} & SIP ${user.doctorCredential?.sipNumber ?? "-"}.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.caution,
            isRead: false,
            createdAt: now,
          ),
        );
      }

      state = state.copyWith(user: user, isLoading: false, clearError: true);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Pendaftaran gagal diproses. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<String> requestPasswordReset(String identifier) async {
    final authRepo = ref.read(authRepositoryProvider);
    await authRepo.requestPasswordReset(identifier);
    return 'Instruksi pengaturan ulang kata sandi telah dikirim ke $identifier.';
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    final authRepo = ref.read(authRepositoryProvider);
    try {
      await authRepo.logout();
    } finally {
      state = const AuthState();
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

final partnerHospitalsProvider = FutureProvider<List<PartnerHospital>>((ref) {
  ref.watch(authControllerProvider.select((s) => s.user?.id));
  final repo = ref.watch(partnerHospitalRepositoryProvider);
  return repo.getPartnerHospitals();
});
