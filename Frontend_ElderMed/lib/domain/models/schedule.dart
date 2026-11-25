import '../enums/clinical_enums.dart';

/// Supabase table: `schedule_times`
/// Columns: `id, schedule_id, local_time, weekday_pattern`
class ScheduleTime {
  const ScheduleTime({
    required this.id,
    required this.scheduleId,
    required this.localTime,
    this.weekdayPattern = const [1, 2, 3, 4, 5, 6, 7],
  });

  final String id;
  final String scheduleId;

  /// Local 24h time string in patient's timezone, e.g. `'07:00'`, `'19:00'`.
  final String localTime;

  /// ISO weekday numbers: 1 = Monday .. 7 = Sunday.
  final List<int> weekdayPattern;

  factory ScheduleTime.fromJson(Map<String, dynamic> json) {
    return ScheduleTime(
      id: json['id'] as String? ?? '',
      scheduleId: json['schedule_id'] as String? ?? '',
      localTime: json['local_time'] as String? ?? '08:00',
      weekdayPattern: (json['weekday_pattern'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [1, 2, 3, 4, 5, 6, 7],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'schedule_id': scheduleId,
      'local_time': localTime,
      'weekday_pattern': weekdayPattern,
    };
  }
}

/// Supabase table: `prescriptions`
/// Columns: `id, patient_id, doctor_id, version, active`
class Prescription {
  const Prescription({
    required this.id,
    required this.patientId,
    required this.doctorId,
    this.doctorName,
    this.version = 1,
    this.active = true,
  });

  final String id;
  final String patientId;
  final String doctorId;
  final String? doctorName;
  final int version;
  final bool active;

  factory Prescription.fromJson(Map<String, dynamic> json) {
    return Prescription(
      id: json['id'] as String? ?? '',
      patientId: json['patient_id'] as String? ?? '',
      doctorId: json['doctor_id'] as String? ?? '',
      doctorName: json['doctor_name'] as String?,
      version: (json['version'] as num?)?.toInt() ?? 1,
      active: json['active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      'doctor_id': doctorId,
      'doctor_name': doctorName,
      'version': version,
      'active': active,
    };
  }
}

/// Supabase table: `schedules` (joined with `schedule_times` & `prescriptions`)
/// FastAPI endpoints: `GET /schedules`, `POST /schedules`
/// Columns: `id, patient_id, drug_id, source, prescription_id, dose, meal_rule, start_date, end_date`
class Schedule {
  const Schedule({
    required this.id,
    required this.patientId,
    required this.drugId,
    required this.source,
    this.prescriptionId,
    required this.dose,
    required this.mealRule,
    required this.startDate,
    this.endDate,
    this.times = const [],
    this.drugName,
    this.drugStrength,
    this.doctorId,
    this.doctorName,
    this.prescriptionVersion,
    this.notes,
    this.active = true,
  });

  final String id;
  final String patientId;
  final String drugId;
  final ScheduleSource source;
  final String? prescriptionId;
  final String dose;
  final MealRule mealRule;
  final DateTime startDate;
  final DateTime? endDate;
  final List<ScheduleTime> times;
  final String? drugName;
  final String? drugStrength;
  final String? doctorId;
  final String? doctorName;
  final int? prescriptionVersion;
  final String? notes;
  final bool active;

  /// PRD F4/F5: Doctor-authored schedules are strictly read-only for elderly & family.
  bool get isReadOnlyForPatient => source == ScheduleSource.doctor;

  factory Schedule.fromJson(Map<String, dynamic> json) {
    final rawTimes = (json['schedule_times'] ?? json['times'] ?? const [])
        as List<dynamic>;

    return Schedule(
      id: json['id'] as String? ?? '',
      patientId: json['patient_id'] as String? ?? '',
      drugId: json['drug_id'] as String? ?? '',
      source: ScheduleSource.fromApiValue(json['source'] as String? ?? 'MANUAL'),
      prescriptionId: json['prescription_id'] as String?,
      dose: json['dose'] as String? ?? '',
      mealRule: MealRule.fromApiValue(
        json['meal_rule'] as String? ?? 'AFTER_MEAL',
      ),
      startDate: DateTime.tryParse(json['start_date'] as String? ?? '') ??
          DateTime.now(),
      endDate: json['end_date'] != null
          ? DateTime.tryParse(json['end_date'] as String)
          : null,
      times: rawTimes
          .whereType<Map<String, dynamic>>()
          .map(ScheduleTime.fromJson)
          .toList(),
      drugName: json['drug_name'] as String?,
      drugStrength: json['drug_strength'] as String?,
      doctorId: json['doctor_id'] as String?,
      doctorName: json['doctor_name'] as String?,
      prescriptionVersion: (json['prescription_version'] as num?)?.toInt(),
      notes: json['notes'] as String?,
      active: json['active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      'drug_id': drugId,
      'source': source.apiValue,
      'prescription_id': prescriptionId,
      'dose': dose,
      'meal_rule': mealRule.apiValue,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'schedule_times': times.map((t) => t.toJson()).toList(),
      'drug_name': drugName,
      'drug_strength': drugStrength,
      'doctor_id': doctorId,
      'doctor_name': doctorName,
      'prescription_version': prescriptionVersion,
      'notes': notes,
      'active': active,
    };
  }

  Schedule copyWith({
    String? id,
    String? patientId,
    String? drugId,
    ScheduleSource? source,
    String? prescriptionId,
    String? dose,
    MealRule? mealRule,
    DateTime? startDate,
    DateTime? endDate,
    List<ScheduleTime>? times,
    String? drugName,
    String? drugStrength,
    String? doctorId,
    String? doctorName,
    int? prescriptionVersion,
    String? notes,
    bool? active,
  }) {
    return Schedule(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      drugId: drugId ?? this.drugId,
      source: source ?? this.source,
      prescriptionId: prescriptionId ?? this.prescriptionId,
      dose: dose ?? this.dose,
      mealRule: mealRule ?? this.mealRule,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      times: times ?? this.times,
      drugName: drugName ?? this.drugName,
      drugStrength: drugStrength ?? this.drugStrength,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      prescriptionVersion: prescriptionVersion ?? this.prescriptionVersion,
      notes: notes ?? this.notes,
      active: active ?? this.active,
    );
  }
}
