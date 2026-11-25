import '../../domain/enums/clinical_enums.dart';
import '../../domain/enums/user_role.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import 'api_client.dart';

class RemoteAuth implements AuthRepository {
  RemoteAuth(this.api);
  final ApiClient api;
  Json? _pendingProfile;
  String? _pendingEmail;
  Future<UserProfile> _finish(Json draft) async {
    final profile = _profile(
      await api.request('POST', 'auth/register-profile', body: draft),
    );
    _pendingProfile = null;
    _pendingEmail = null;
    return profile;
  }

  UserProfile _profile(Json value) {
    final user = UserProfile.fromJson(value);
    api.role = user.role.apiValue;
    api.userId = user.id;
    return user;
  }

  @override
  Future<UserProfile?> getCurrentUser() async =>
      api.signedIn ? _profile(await api.request('GET', 'auth/me')) : null;
  @override
  Future<UserProfile> login({
    required String identifier,
    required String password,
  }) async {
    final email = identifier.trim().contains('@');
    var phone = identifier.replaceAll(RegExp(r'[^0-9]'), '');
    if (phone.startsWith('0')) phone = '62${phone.substring(1)}';
    final session = await api.auth(
      'token',
      {
        if (email) 'email': identifier.trim() else 'phone': '+$phone',
        'password': password,
      },
      query: {'grant_type': 'password'},
    );
    api.install(session);
    try {
      try {
        return (await getCurrentUser())!;
      } on ApiException catch (e) {
        if (e.status != 404) rethrow;
        final draft = _pendingProfile;
        if (draft == null ||
            _pendingEmail !=
                session['user']?['email']?.toString().toLowerCase()) {
          throw const AuthException(
            'Lengkapi formulir pendaftaran dengan akun terverifikasi ini.',
          );
        }
        return await _finish(draft);
      }
    } catch (_) {
      api.clear();
      rethrow;
    }
  }

  @override
  Future<UserProfile> register(RegistrationRequest r) async {
    final draft = {
      'role': r.role.apiValue,
      'name': r.name,
      'phone': r.phone,
      'timezone': r.timezone,
      'consent_accepted_at': r.consentAcceptedAt.toUtc().toIso8601String(),
      'family_relation': r.familyRelation,
      'str_number': r.strNumber,
      'sip_number': r.sipNumber,
      'hospital': r.hospital,
      'partner_hospital_id': r.partnerHospitalId,
      'specialization': r.specialization,
    };
    _pendingProfile = draft;
    _pendingEmail = r.email.trim().toLowerCase();
    // A verified identity can finish onboarding after confirmation or app restart.
    Json session;
    try {
      session = await api.auth(
        'token',
        {'email': r.email, 'password': r.password},
        query: {'grant_type': 'password'},
      );
    } on ApiException catch (e) {
      if (![400, 401].contains(e.status)) rethrow;
      session = await api.auth('signup', {
        'email': r.email,
        'password': r.password,
      });
    }
    if (session['access_token'] == null) {
      throw const AuthException(
        'Periksa email untuk konfirmasi, lalu masuk untuk menyelesaikan profil.',
      );
    }
    api.install(session);
    try {
      return await _finish(draft);
    } catch (_) {
      api.clear();
      rethrow;
    }
  }

  @override
  Future<void> requestPasswordReset(String identifier) async {
    if (!identifier.contains('@')) {
      throw const AuthException(
        'Gunakan email akun untuk pemulihan kata sandi.',
      );
    }
    await api.auth('recover', {'email': identifier.trim()});
  }

  @override
  Future<void> logout() async {
    try {
      if (api.signedIn) await api.auth('logout', {}, bearer: true);
    } finally {
      api.clear();
      _pendingProfile = null;
      _pendingEmail = null;
    }
  }

  @override
  Future<UserProfile> demoLogin(UserRole role) =>
      throw const AuthException('Gunakan build demo offline.');
  @override
  Future<List<UserProfile>> listAllUsers({UserRole? roleFilter}) async =>
      decodeList(
        await api.request(
          'GET',
          'admin/users',
          query: {if (roleFilter != null) 'role': roleFilter.apiValue},
        ),
        UserProfile.fromJson,
      );
  Json _input(UserProfile p) {
    final doctor = p.doctorCredential;
    return {
      'role': p.role.apiValue,
      'name': p.name,
      'email': p.email,
      'phone': p.phone,
      'timezone': p.timezone,
      'family_relation': p.familyRelation,
      'is_active': p.isActive,
      if (doctor != null) ...{
        'str_number': doctor.strNumber,
        'sip_number': doctor.sipNumber,
        'hospital': doctor.hospital,
        'partner_hospital_id': doctor.partnerHospitalId,
        'specialization': doctor.specialization,
      },
    };
  }

  @override
  Future<UserProfile> createUserAsAdmin(
    UserProfile profile, {
    String password = '',
  }) async => UserProfile.fromJson(
    await api.request('POST', 'admin/users', body: _input(profile)),
  );
  @override
  Future<UserProfile> updateUserProfile(UserProfile profile) async =>
      UserProfile.fromJson(
        await api.request(
          'PATCH',
          'admin/users/${profile.id}',
          body: _input(profile),
        ),
      );
  @override
  Future<UserProfile> updateDoctorVerification({
    required String doctorUserId,
    required DoctorVerificationStatus status,
  }) async => UserProfile.fromJson(
    await api.request(
      'PATCH',
      'admin/users/$doctorUserId/verification',
      body: {'verification_status': status.apiValue},
    ),
  );
  @override
  Future<void> deleteUser(String userId) async {
    await api.request('DELETE', 'admin/users/$userId');
  }
}
