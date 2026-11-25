import '../models/drug.dart';

/// Abstract repository for `GET /drugs`, `GET /drugs/{id}`, and `/admin/drugs` CRUD.
abstract class DrugRepository {
  Future<List<Drug>> getDrugs({String? query});

  Future<Drug?> getDrugById(String drugId);

  Future<Drug> createDrug(Drug drug);

  Future<Drug> updateDrug(Drug drug);

  Future<void> deleteDrug(String drugId);
}
