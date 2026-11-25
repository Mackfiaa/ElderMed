import '../../domain/enums/clinical_enums.dart';
import '../../domain/enums/user_role.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import 'mock_seed_data.dart';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository() : _users = List<UserProfile>.from(MockSeedData.users);

  final List<UserProfile> _users;
  final Map<String, String> _passwords = {
    'usr-elderly-01': 'eldermed123',
    'usr-family-01': 'eldermed123',
    'usr-doctor-01': 'eldermed123',
    'usr-admin-01': 'admin123',
  };

  UserProfile? _currentUser;

  @override
  Future<UserProfile?> getCurrentUser() async {
    return _currentUser;
  }

  @override
  Future<UserProfile> login({
    required String identifier,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final normalized = identifier.trim().toLowerCase();
    final digitsOnly = normalized.replaceAll(RegExp(r'[^0-9]'), '');

    final matchedIndex = _users.indexWhere((user) {
      final userPhoneDigits = user.phone.replaceAll(RegExp(r'[^0-9]'), '');
      return user.email.toLowerCase() == normalized ||
          (digitsOnly.isNotEmpty && userPhoneDigits == digitsOnly);
    });

    if (matchedIndex == -1) {
      throw const AuthException(
        'Akun tidak ditemukan. Periksa email/nomor HP Anda atau gunakan tombol Demo Login Cepat.',
      );
    }

    final user = _users[matchedIndex];
    final storedPassword = _passwords[user.id];
    if (storedPassword != null && storedPassword != password) {
      throw const AuthException(
        'Kata sandi belum sesuai. Untuk akun demo, gunakan sandi "eldermed123" atau tombol Demo Login Cepat.',
      );
    }

    _currentUser = user;
    return user;
  }

  @override
  Future<UserProfile> demoLogin(UserRole role) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final demoUser = _users.firstWhere(
      (u) => u.role == role,
      orElse: () => MockSeedData.users.first,
    );
    _currentUser = demoUser;
    return demoUser;
  }

  @override
  Future<UserProfile> register(RegistrationRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 420));

    if (request.role == UserRole.admin) {
      throw const AuthException(
        'Akun Admin hanya dapat dibuat melalui otorisasi sistem.',
      );
    }

    final emailExists = _users.any(
      (u) => u.email.toLowerCase() == request.email.trim().toLowerCase(),
    );
    if (emailExists) {
      throw const AuthException(
        'Alamat email sudah terdaftar. Silakan masuk menggunakan akun yang ada.',
      );
    }

    if (request.role == UserRole.dokter) {
      if ((request.strNumber ?? '').trim().isEmpty ||
          (request.sipNumber ?? '').trim().isEmpty ||
          (request.hospital ?? '').trim().isEmpty) {
        throw const AuthException(
          'Dokter wajib mengisi nomor STR, nomor SIP, dan nama Rumah Sakit.',
        );
      }
    }

    final newId =
        'usr-${request.role.apiValue}-${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();

    final newProfile = UserProfile(
      id: newId,
      role: request.role,
      name: request.name.trim(),
      email: request.email.trim().toLowerCase(),
      phone: request.phone.trim(),
      timezone: request.timezone,
      consentAcceptedAt: request.consentAcceptedAt,
      createdAt: now,
      familyRelation: request.role == UserRole.anak
          ? (request.familyRelation?.trim().isNotEmpty == true
                ? request.familyRelation!.trim()
                : 'Anak / Keluarga')
          : null,
      doctorCredential: request.role == UserRole.dokter
          ? DoctorCredential(
              userId: newId,
              strNumber: request.strNumber!.trim(),
              sipNumber: request.sipNumber!.trim(),
              hospital: request.hospital!.trim(),
              partnerHospitalId: request.partnerHospitalId,
              specialization: request.specialization?.trim(),
              verificationStatus: DoctorVerificationStatus.pending,
            )
          : null,
    );

    _users.add(newProfile);
    _passwords[newId] = request.password;
    _currentUser = newProfile;
    return newProfile;
  }

  @override
  Future<void> requestPasswordReset(String identifier) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (identifier.trim().isEmpty) {
      throw const AuthException('Masukkan email atau nomor HP terdaftar.');
    }
  }

  @override
  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    _currentUser = null;
  }

  @override
  Future<List<UserProfile>> listAllUsers({UserRole? roleFilter}) async {
    if (roleFilter == null) {
      return List<UserProfile>.unmodifiable(_users);
    }
    return _users.where((u) => u.role == roleFilter).toList();
  }

  @override
  Future<UserProfile> createUserAsAdmin(
    UserProfile profile, {
    String password = 'eldermed123',
  }) async {
    final emailExists = _users.any(
      (u) => u.email.toLowerCase() == profile.email.trim().toLowerCase(),
    );
    if (emailExists) {
      throw const AuthException(
        'Email sudah digunakan oleh akun lain. Gunakan alamat email berbeda.',
      );
    }
    _users.insert(0, profile);
    _passwords[profile.id] = password;
    return profile;
  }

  @override
  Future<UserProfile> updateUserProfile(UserProfile profile) async {
    final index = _users.indexWhere((u) => u.id == profile.id);
    if (index != -1) {
      _users[index] = profile;
      if (_currentUser?.id == profile.id) {
        _currentUser = profile;
      }
    }
    return profile;
  }

  @override
  Future<UserProfile> updateDoctorVerification({
    required String doctorUserId,
    required DoctorVerificationStatus status,
  }) async {
    final index = _users.indexWhere((u) => u.id == doctorUserId);
    if (index == -1) {
      throw const AuthException('Akun dokter tidak ditemukan.');
    }
    final existing = _users[index];
    final updated = existing.copyWith(
      doctorCredential: existing.doctorCredential?.copyWith(
        verificationStatus: status,
      ),
    );
    _users[index] = updated;
    if (_currentUser?.id == updated.id) {
      _currentUser = updated;
    }
    return updated;
  }

  @override
  Future<void> deleteUser(String userId) async {
    _users.removeWhere((u) => u.id == userId);
    _passwords.remove(userId);
  }
}
