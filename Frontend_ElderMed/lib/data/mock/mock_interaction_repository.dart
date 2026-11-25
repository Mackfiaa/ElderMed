import '../../domain/enums/clinical_enums.dart';
import '../../domain/models/drug_interaction_rule.dart';
import '../../domain/models/interaction_check_response.dart';
import '../../domain/repositories/interaction_repository.dart';
import 'mock_seed_data.dart';

class MockInteractionRepository implements InteractionRepository {
  MockInteractionRepository()
      : _rules = List<DrugInteractionRule>.from(MockSeedData.interactionRules);

  final List<DrugInteractionRule> _rules;

  @override
  Future<InteractionCheckResponse> checkInteractions({
    required String patientId,
    required List<String> medicineIds,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));

    final uniqueIds = medicineIds.toSet().toList();
    if (uniqueIds.length < 2) {
      return InteractionCheckResponse(
        patientId: patientId,
        medicineIds: uniqueIds,
        status: InteractionSeverity.unknown,
        summaryMessage:
            'Belum cukup obat pembanding pada jadwal aktif untuk memeriksa interaksi.',
        rules: const [],
        references: const ['Master Aturan Interaksi ElderMed'],
        doctorAlertTriggered: false,
        checkedAt: DateTime.now(),
      );
    }

    final matched = <DrugInteractionRule>[];
    for (final rule in _rules) {
      final matchesDirect =
          uniqueIds.contains(rule.drugAId) && uniqueIds.contains(rule.drugBId);
      if (matchesDirect) {
        matched.add(rule);
      }
    }

    if (matched.isEmpty) {
      return InteractionCheckResponse(
        patientId: patientId,
        medicineIds: uniqueIds,
        status: InteractionSeverity.unknown,
        summaryMessage: InteractionSeverity.unknown.clinicalNote,
        rules: const [],
        references: const ['Master Aturan Interaksi ElderMed'],
        doctorAlertTriggered: false,
        checkedAt: DateTime.now(),
      );
    }

    InteractionSeverity overall = InteractionSeverity.safe;
    if (matched.any((r) => r.severity == InteractionSeverity.dangerous)) {
      overall = InteractionSeverity.dangerous;
    } else if (matched.any((r) => r.severity == InteractionSeverity.caution)) {
      overall = InteractionSeverity.caution;
    } else if (matched.any((r) => r.severity == InteractionSeverity.unknown)) {
      overall = InteractionSeverity.unknown;
    }

    return InteractionCheckResponse(
      patientId: patientId,
      medicineIds: uniqueIds,
      status: overall,
      summaryMessage: overall.clinicalNote,
      rules: matched,
      references: matched.map((r) => r.source).toSet().toList(),
      doctorAlertTriggered: overall == InteractionSeverity.dangerous,
      checkedAt: DateTime.now(),
    );
  }

  @override
  Future<List<DrugInteractionRule>> getAllRules() async {
    return List<DrugInteractionRule>.unmodifiable(_rules);
  }

  @override
  Future<DrugInteractionRule> createRule(DrugInteractionRule rule) async {
    _rules.insert(0, rule);
    return rule;
  }

  @override
  Future<DrugInteractionRule> updateRule(DrugInteractionRule rule) async {
    final idx = _rules.indexWhere((r) => r.id == rule.id);
    if (idx != -1) {
      _rules[idx] = rule;
    }
    return rule;
  }

  @override
  Future<void> deleteRule(String ruleId) async {
    _rules.removeWhere((r) => r.id == ruleId);
  }
}
