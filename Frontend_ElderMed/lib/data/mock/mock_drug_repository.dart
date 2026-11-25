import '../../domain/models/drug.dart';
import '../../domain/repositories/drug_repository.dart';
import 'mock_seed_data.dart';

class MockDrugRepository implements DrugRepository {
  MockDrugRepository() : _drugs = List<Drug>.from(MockSeedData.drugs);

  final List<Drug> _drugs;

  @override
  Future<List<Drug>> getDrugs({String? query}) async {
    final q = query?.trim().toLowerCase() ?? '';
    if (q.isEmpty) return List<Drug>.unmodifiable(_drugs);
    return _drugs
        .where(
          (d) =>
              d.brand.toLowerCase().contains(q) ||
              d.genericName.toLowerCase().contains(q) ||
              d.strength.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Future<Drug?> getDrugById(String drugId) async {
    for (final drug in _drugs) {
      if (drug.id == drugId) return drug;
    }
    return null;
  }

  @override
  Future<Drug> createDrug(Drug drug) async {
    _drugs.insert(0, drug);
    return drug;
  }

  @override
  Future<Drug> updateDrug(Drug drug) async {
    final idx = _drugs.indexWhere((d) => d.id == drug.id);
    if (idx != -1) {
      _drugs[idx] = drug.copyWith(version: _drugs[idx].version + 1);
      return _drugs[idx];
    }
    _drugs.insert(0, drug);
    return drug;
  }

  @override
  Future<void> deleteDrug(String drugId) async {
    _drugs.removeWhere((d) => d.id == drugId);
  }
}
