import '../enums/clinical_enums.dart';
import 'drug_interaction_rule.dart';

/// FastAPI endpoint: `POST /interactions/check`
/// Request: `{ patient_id, medicine_ids }`
/// Response: `SAFE/CAUTION/DANGEROUS/UNKNOWN, rules, references`
class InteractionCheckResponse {
  const InteractionCheckResponse({
    required this.patientId,
    required this.medicineIds,
    required this.status,
    required this.summaryMessage,
    required this.rules,
    required this.references,
    this.doctorAlertTriggered = false,
    required this.checkedAt,
  });

  final String patientId;
  final List<String> medicineIds;
  final InteractionSeverity status;
  final String summaryMessage;
  final List<DrugInteractionRule> rules;
  final List<String> references;
  final bool doctorAlertTriggered;
  final DateTime checkedAt;

  factory InteractionCheckResponse.fromJson(Map<String, dynamic> json) {
    final rawRules = (json['rules'] as List<dynamic>?) ?? const [];
    final rawRefs = (json['references'] as List<dynamic>?) ?? const [];
    final severity = InteractionSeverity.fromApiValue(
      (json['status'] ?? json['overall_status'] ?? 'UNKNOWN') as String,
    );

    return InteractionCheckResponse(
      patientId: json['patient_id'] as String? ?? '',
      medicineIds: (json['medicine_ids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      status: severity,
      summaryMessage:
          json['summary_message'] as String? ?? severity.clinicalNote,
      rules: rawRules
          .whereType<Map<String, dynamic>>()
          .map(DrugInteractionRule.fromJson)
          .toList(),
      references: rawRefs.map((e) => e.toString()).toList(),
      doctorAlertTriggered: json['doctor_alert_triggered'] as bool? ?? false,
      checkedAt: DateTime.tryParse(json['checked_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patient_id': patientId,
      'medicine_ids': medicineIds,
      'status': status.apiValue,
      'summary_message': summaryMessage,
      'rules': rules.map((r) => r.toJson()).toList(),
      'references': references,
      'doctor_alert_triggered': doctorAlertTriggered,
      'checked_at': checkedAt.toIso8601String(),
    };
  }
}
