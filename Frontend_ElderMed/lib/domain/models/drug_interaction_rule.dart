import '../enums/clinical_enums.dart';

/// Supabase table: `drug_interaction_rules`
/// FastAPI endpoint: `/admin/rules`
/// Columns: `id, drug_a_id, drug_b_id, severity, rationale, source, reviewed_at`
class DrugInteractionRule {
  const DrugInteractionRule({
    required this.id,
    required this.drugAId,
    required this.drugBId,
    required this.severity,
    required this.rationale,
    required this.source,
    this.reviewedAt,
    this.drugAName,
    this.drugBName,
    this.recommendation,
  });

  final String id;
  final String drugAId;
  final String drugBId;
  final InteractionSeverity severity;
  final String rationale;
  final String source;
  final DateTime? reviewedAt;
  final String? drugAName;
  final String? drugBName;
  final String? recommendation;

  factory DrugInteractionRule.fromJson(Map<String, dynamic> json) {
    return DrugInteractionRule(
      id: json['id'] as String? ?? '',
      drugAId: json['drug_a_id'] as String? ?? '',
      drugBId: json['drug_b_id'] as String? ?? '',
      severity: InteractionSeverity.fromApiValue(
        json['severity'] as String? ?? 'UNKNOWN',
      ),
      rationale: json['rationale'] as String? ?? '',
      source: json['source'] as String? ?? '',
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.tryParse(json['reviewed_at'] as String)
          : null,
      drugAName: json['drug_a_name'] as String?,
      drugBName: json['drug_b_name'] as String?,
      recommendation: json['recommendation'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'drug_a_id': drugAId,
      'drug_b_id': drugBId,
      'severity': severity.apiValue,
      'rationale': rationale,
      'source': source,
      'reviewed_at': reviewedAt?.toIso8601String(),
      'drug_a_name': drugAName,
      'drug_b_name': drugBName,
      'recommendation': recommendation,
    };
  }

  DrugInteractionRule copyWith({
    String? id,
    String? drugAId,
    String? drugBId,
    InteractionSeverity? severity,
    String? rationale,
    String? source,
    DateTime? reviewedAt,
    String? drugAName,
    String? drugBName,
    String? recommendation,
  }) {
    return DrugInteractionRule(
      id: id ?? this.id,
      drugAId: drugAId ?? this.drugAId,
      drugBId: drugBId ?? this.drugBId,
      severity: severity ?? this.severity,
      rationale: rationale ?? this.rationale,
      source: source ?? this.source,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      drugAName: drugAName ?? this.drugAName,
      drugBName: drugBName ?? this.drugBName,
      recommendation: recommendation ?? this.recommendation,
    );
  }
}
