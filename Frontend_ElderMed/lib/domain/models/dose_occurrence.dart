import '../enums/clinical_enums.dart';

/// Supabase table: `dose_occurrences`
/// FastAPI endpoints:
/// - `GET /dose-occurrences`
/// - `POST /dose-occurrences/{id}/taken` (`idempotency_key`, `timestamp`)
/// Columns: `id, schedule_id, due_at, deadline_at, status, taken_at, unique_key`
class DoseOccurrence {
  const DoseOccurrence({
    required this.id,
    required this.scheduleId,
    required this.dueAt,
    required this.deadlineAt,
    required this.status,
    this.takenAt,
    required this.uniqueKey,
    this.patientId,
    this.drugId,
    this.drugName,
    this.dose,
    this.mealRule,
    this.source = ScheduleSource.doctor,
  });

  final String id;
  final String scheduleId;
  final DateTime dueAt;

  /// Strictly `dueAt + 15 minutes` per PRD F7/F8.
  final DateTime deadlineAt;
  final DoseStatus status;
  final DateTime? takenAt;

  /// Idempotency key preventing duplicate taken/missed logs on network retries.
  final String uniqueKey;
  final String? patientId;
  final String? drugId;
  final String? drugName;
  final String? dose;
  final MealRule? mealRule;
  final ScheduleSource source;

  bool get isFinalized =>
      status == DoseStatus.onTime || status == DoseStatus.missed;

  factory DoseOccurrence.fromJson(Map<String, dynamic> json) {
    final due =
        DateTime.tryParse(json['due_at'] as String? ?? '') ?? DateTime.now();
    final deadline =
        DateTime.tryParse(json['deadline_at'] as String? ?? '') ??
        due.add(const Duration(minutes: 15));
    final taken = json['taken_at'] != null
        ? DateTime.tryParse(json['taken_at'] as String)
        : null;
    return DoseOccurrence(
      id: json['id'] as String? ?? '',
      scheduleId: json['schedule_id'] as String? ?? '',
      dueAt: due.toLocal(),
      deadlineAt: deadline.toLocal(),
      status: DoseStatus.fromApiValue(json['status'] as String? ?? 'UPCOMING'),
      takenAt: taken?.toLocal(),
      uniqueKey: json['unique_key'] as String? ?? '',
      patientId: json['patient_id'] as String?,
      drugId: json['drug_id'] as String?,
      drugName: json['drug_name'] as String?,
      dose: json['dose'] as String?,
      mealRule: json['meal_rule'] != null
          ? MealRule.fromApiValue(json['meal_rule'] as String)
          : null,
      source: ScheduleSource.fromApiValue(
        json['source'] as String? ?? 'DOCTOR',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'schedule_id': scheduleId,
      'due_at': dueAt.toIso8601String(),
      'deadline_at': deadlineAt.toIso8601String(),
      'status': status.apiValue,
      'taken_at': takenAt?.toIso8601String(),
      'unique_key': uniqueKey,
      'patient_id': patientId,
      'drug_id': drugId,
      'drug_name': drugName,
      'dose': dose,
      'meal_rule': mealRule?.apiValue,
      'source': source.apiValue,
    };
  }

  DoseOccurrence copyWith({
    String? id,
    String? scheduleId,
    DateTime? dueAt,
    DateTime? deadlineAt,
    DoseStatus? status,
    DateTime? takenAt,
    String? uniqueKey,
    String? patientId,
    String? drugId,
    String? drugName,
    String? dose,
    MealRule? mealRule,
    ScheduleSource? source,
  }) {
    return DoseOccurrence(
      id: id ?? this.id,
      scheduleId: scheduleId ?? this.scheduleId,
      dueAt: dueAt ?? this.dueAt,
      deadlineAt: deadlineAt ?? this.deadlineAt,
      status: status ?? this.status,
      takenAt: takenAt ?? this.takenAt,
      uniqueKey: uniqueKey ?? this.uniqueKey,
      patientId: patientId ?? this.patientId,
      drugId: drugId ?? this.drugId,
      drugName: drugName ?? this.drugName,
      dose: dose ?? this.dose,
      mealRule: mealRule ?? this.mealRule,
      source: source ?? this.source,
    );
  }
}

/// FastAPI endpoint: `GET /adherence/stats`
/// PRD F9: `percentage = (ON_TIME / (ON_TIME + MISSED)) * 100`; upcoming doses excluded.
class AdherenceStats {
  const AdherenceStats({
    required this.patientId,
    required this.range,
    required this.numerator,
    required this.denominator,
    required this.percentage,
  });

  final String patientId;
  final String range;
  final int numerator;
  final int denominator;
  final double percentage;

  bool get hasData => denominator > 0;

  factory AdherenceStats.fromJson(Map<String, dynamic> json) {
    return AdherenceStats(
      patientId: json['patient_id'] as String? ?? '',
      range: json['range'] as String? ?? 'weekly',
      numerator: (json['numerator'] as num?)?.toInt() ?? 0,
      denominator: (json['denominator'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patient_id': patientId,
      'range': range,
      'numerator': numerator,
      'denominator': denominator,
      'percentage': percentage,
    };
  }
}
