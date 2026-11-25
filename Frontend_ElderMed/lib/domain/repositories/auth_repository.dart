import '../enums/clinical_enums.dart';
import '../enums/user_role.dart';
import '../models/user_profile.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Registration payload aligned with Supabase Auth + `profiles` + `doctor_credentials`.
class RegistrationRequest {
  const RegistrationRequest({
    required this.role,
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.consentAcceptedAt,
    this.timezone = 'Asia/Jakarta',
    this.familyRelation,
    this.strNumber,
    this.sipNumber,
    this.hospital,
    this.partnerHospitalId,
    this.specialization,
  });

  final UserRole role;
  final String name;
  final String email;
  final String phone;
  final String password;
  final DateTime consentAcceptedAt;
  final String timezone;
  final String? familyRelation;
  final String? strNumber;
  final String? sipNumber;
  final String? hospital;
  final String? partnerHospitalId;
  final String? specialization;
}

/// Abstract repository for authentication, onboarding, and Admin user management.
abstract class AuthRepository {
  Future<UserProfile?> getCurrentUser();

  Future<UserProfile> login({
    required String identifier,
    required String password,
  });

  Future<UserProfile> demoLogin(UserRole role);

  Future<UserProfile> register(RegistrationRequest request);

  Future<void> requestPasswordReset(String identifier);

  Future<void> logout();

  // Admin CRUD & doctor credential verification
  Future<List<UserProfile>> listAllUsers({UserRole? roleFilter});

  Future<UserProfile> createUserAsAdmin(
    UserProfile profile, {
    String password = 'eldermed123',
  });

  Future<UserProfile> updateUserProfile(UserProfile profile);

  Future<UserProfile> updateDoctorVerification({
    required String doctorUserId,
    required DoctorVerificationStatus status,
  });

  Future<void> deleteUser(String userId);
}
