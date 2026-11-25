import '../models/drug_interaction_rule.dart';
import '../models/interaction_check_response.dart';

/// Abstract repository for `POST /interactions/check` and `/admin/rules` CRUD.
abstract class InteractionRepository {
  Future<InteractionCheckResponse> checkInteractions({
    required String patientId,
    required List<String> medicineIds,
  });

  Future<List<DrugInteractionRule>> getAllRules();

  Future<DrugInteractionRule> createRule(DrugInteractionRule rule);

  Future<DrugInteractionRule> updateRule(DrugInteractionRule rule);

  Future<void> deleteRule(String ruleId);
}
