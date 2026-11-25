import '../enums/clinical_enums.dart';
import '../enums/user_role.dart';

/// Supabase table: `doctor_credentials`
/// Columns: `user_id, str_number, sip_number, hospital, verification_status`
class DoctorCredential {
  const DoctorCredential({
    required this.userId,
    required this.strNumber,
    required this.sipNumber,
    required this.hospital,
    required this.verificationStatus,
    this.partnerHospitalId,
    this.specialization,
  });

  final String userId;
  final String strNumber;
  final String sipNumber;
  final String hospital;
  final DoctorVerificationStatus verificationStatus;
  final String? partnerHospitalId;
  final String? specialization;

  bool get isVerified =>
      verificationStatus == DoctorVerificationStatus.verified;

  factory DoctorCredential.fromJson(Map<String, dynamic> json) {
    return DoctorCredential(
      userId: json['user_id'] as String? ?? '',
      strNumber: (json['str_number'] ?? json['str_sip'] ?? '') as String,
      sipNumber: json['sip_number'] as String? ?? '',
      hospital: json['hospital'] as String? ?? '',
      partnerHospitalId: json['partner_hospital_id'] as String?,
      specialization: json['specialization'] as String?,
      verificationStatus: DoctorVerificationStatus.fromApiValue(
        json['verification_status'] as String? ?? 'PENDING',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'str_number': strNumber,
      'sip_number': sipNumber,
      'hospital': hospital,
      'partner_hospital_id': partnerHospitalId,
      'specialization': specialization,
      'verification_status': verificationStatus.apiValue,
    };
  }

  DoctorCredential copyWith({
    String? userId,
    String? strNumber,
    String? sipNumber,
    String? hospital,
    DoctorVerificationStatus? verificationStatus,
    String? partnerHospitalId,
    String? specialization,
  }) {
    return DoctorCredential(
      userId: userId ?? this.userId,
      strNumber: strNumber ?? this.strNumber,
      sipNumber: sipNumber ?? this.sipNumber,
      hospital: hospital ?? this.hospital,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      partnerHospitalId: partnerHospitalId ?? this.partnerHospitalId,
      specialization: specialization ?? this.specialization,
    );
  }
}

/// Supabase table: `profiles` (linked to `auth.users`)
/// Columns: `id, role, name, email, phone, timezone, created_at`
class UserProfile {
  const UserProfile({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    required this.phone,
    this.timezone = 'Asia/Jakarta',
    required this.createdAt,
    this.avatarUrl,
    this.consentAcceptedAt,
    this.familyRelation,
    this.doctorCredential,
    this.isActive = true,
  });

  final String id;
  final UserRole role;
  final String name;
  final String email;
  final String phone;
  final String timezone;
  final DateTime createdAt;
  final String? avatarUrl;
  final DateTime? consentAcceptedAt;
  final String? familyRelation;
  final DoctorCredential? doctorCredential;
  final bool isActive;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String? ?? '',
      role: UserRole.fromApiValue(json['role'] as String? ?? 'orang_tua'),
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      timezone: json['timezone'] as String? ?? 'Asia/Jakarta',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      avatarUrl: json['avatar_url'] as String?,
      consentAcceptedAt: json['consent_accepted_at'] != null
          ? DateTime.tryParse(json['consent_accepted_at'] as String)
          : null,
      familyRelation: json['family_relation'] as String?,
      doctorCredential: json['doctor_credential'] is Map<String, dynamic>
          ? DoctorCredential.fromJson(
              json['doctor_credential'] as Map<String, dynamic>,
            )
          : null,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'role': role.apiValue,
      'name': name,
      'email': email,
      'phone': phone,
      'timezone': timezone,
      'created_at': createdAt.toIso8601String(),
      'avatar_url': avatarUrl,
      'consent_accepted_at': consentAcceptedAt?.toIso8601String(),
      'family_relation': familyRelation,
      'doctor_credential': doctorCredential?.toJson(),
      'is_active': isActive,
    };
  }

  UserProfile copyWith({
    String? id,
    UserRole? role,
    String? name,
    String? email,
    String? phone,
    String? timezone,
    DateTime? createdAt,
    String? avatarUrl,
    DateTime? consentAcceptedAt,
    String? familyRelation,
    DoctorCredential? doctorCredential,
    bool? isActive,
  }) {
    return UserProfile(
      id: id ?? this.id,
      role: role ?? this.role,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      timezone: timezone ?? this.timezone,
      createdAt: createdAt ?? this.createdAt,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      consentAcceptedAt: consentAcceptedAt ?? this.consentAcceptedAt,
      familyRelation: familyRelation ?? this.familyRelation,
      doctorCredential: doctorCredential ?? this.doctorCredential,
      isActive: isActive ?? this.isActive,
    );
  }
}
