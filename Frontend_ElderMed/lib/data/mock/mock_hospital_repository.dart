import '../../domain/models/partner_hospital.dart';
import '../../domain/repositories/partner_hospital_repository.dart';
import 'mock_seed_data.dart';

/// Shared Mock Hospital Repository connected to Empty State recommendations,
/// Doctor registration hospital picker, and Admin CRUD.
class MockHospitalRepository implements PartnerHospitalRepository {
  MockHospitalRepository()
      : _hospitals = List<PartnerHospital>.from(MockSeedData.partnerHospitals);

  final List<PartnerHospital> _hospitals;

  @override
  Future<List<PartnerHospital>> getPartnerHospitals({String? query}) async {
    final q = query?.trim().toLowerCase() ?? '';
    if (q.isEmpty) {
      return List<PartnerHospital>.unmodifiable(_hospitals);
    }
    return _hospitals
        .where(
          (h) =>
              h.name.toLowerCase().contains(q) ||
              h.city.toLowerCase().contains(q) ||
              h.address.toLowerCase().contains(q) ||
              h.specialties.any((s) => s.toLowerCase().contains(q)),
        )
        .toList();
  }

  @override
  Future<PartnerHospital?> getHospitalById(String id) async {
    for (final h in _hospitals) {
      if (h.id == id) return h;
    }
    return null;
  }

  @override
  Future<PartnerHospital> createHospital(PartnerHospital hospital) async {
    _hospitals.insert(0, hospital);
    return hospital;
  }

  @override
  Future<PartnerHospital> updateHospital(PartnerHospital hospital) async {
    final idx = _hospitals.indexWhere((h) => h.id == hospital.id);
    if (idx != -1) {
      _hospitals[idx] = hospital;
    } else {
      _hospitals.insert(0, hospital);
    }
    return hospital;
  }

  @override
  Future<void> deleteHospital(String id) async {
    _hospitals.removeWhere((h) => h.id == id);
  }
}
