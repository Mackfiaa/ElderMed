import '../enums/clinical_enums.dart';
import '../enums/user_role.dart';

/// Supabase table: `patient_links`
/// FastAPI endpoints: `POST /links`, `GET /links`
/// Columns: `id, patient_id, linked_user_id, relation, consent_status, created_at`
class PatientLink {
  const PatientLink({
    required this.id,
    required this.patientId,
    required this.linkedUserId,
    required this.relation,
    required this.consentStatus,
    required this.createdAt,
    this.linkedRole = UserRole.anak,
    this.canScan = false,
    this.canManageSchedules = false,
    this.patientName,
    this.linkedUserName,
    this.linkedUserHospital,
  });

  final String id;
  final String patientId;
  final String linkedUserId;
  final String relation;
  final ConsentStatus consentStatus;
  final DateTime createdAt;
  final UserRole linkedRole;
  final bool canScan, canManageSchedules;
  final String? patientName;
  final String? linkedUserName;
  final String? linkedUserHospital;

  bool get isActive => consentStatus == ConsentStatus.active;

  factory PatientLink.fromJson(Map<String, dynamic> json) {
    return PatientLink(
      id: json['id'] as String? ?? '',
      patientId: json['patient_id'] as String? ?? '',
      linkedUserId: json['linked_user_id'] as String? ?? '',
      relation: json['relation'] as String? ?? '',
      consentStatus: ConsentStatus.fromApiValue(
        json['consent_status'] as String? ?? 'PENDING',
      ),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      linkedRole: UserRole.fromApiValue(
        json['linked_role'] as String? ?? 'anak',
      ),
      canScan: json['can_scan'] == true,
      canManageSchedules: json['can_manage_schedules'] == true,
      patientName: json['patient_name'] as String?,
      linkedUserName: json['linked_user_name'] as String?,
      linkedUserHospital: json['linked_user_hospital'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      'linked_user_id': linkedUserId,
      'relation': relation,
      'consent_status': consentStatus.apiValue,
      'created_at': createdAt.toIso8601String(),
      'linked_role': linkedRole.apiValue,
      'can_scan': canScan,
      'can_manage_schedules': canManageSchedules,
      'patient_name': patientName,
      'linked_user_name': linkedUserName,
      'linked_user_hospital': linkedUserHospital,
    };
  }

  PatientLink copyWith({
    String? id,
    String? patientId,
    String? linkedUserId,
    String? relation,
    ConsentStatus? consentStatus,
    DateTime? createdAt,
    UserRole? linkedRole,
    bool? canScan,
    bool? canManageSchedules,
    String? patientName,
    String? linkedUserName,
    String? linkedUserHospital,
  }) {
    return PatientLink(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      linkedUserId: linkedUserId ?? this.linkedUserId,
      relation: relation ?? this.relation,
      consentStatus: consentStatus ?? this.consentStatus,
      createdAt: createdAt ?? this.createdAt,
      linkedRole: linkedRole ?? this.linkedRole,
      canScan: canScan ?? this.canScan,
      canManageSchedules: canManageSchedules ?? this.canManageSchedules,
      patientName: patientName ?? this.patientName,
      linkedUserName: linkedUserName ?? this.linkedUserName,
      linkedUserHospital: linkedUserHospital ?? this.linkedUserHospital,
    );
  }
}
