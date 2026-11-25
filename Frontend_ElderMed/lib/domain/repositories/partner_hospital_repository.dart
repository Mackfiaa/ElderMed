import '../models/partner_hospital.dart';

/// Abstract repository for Partner Hospitals (RS Mitra).
/// Shared between Empty State recommendations, Doctor registration, and Admin CRUD.
abstract class PartnerHospitalRepository {
  Future<List<PartnerHospital>> getPartnerHospitals({String? query});

  Future<PartnerHospital?> getHospitalById(String id);

  Future<PartnerHospital> createHospital(PartnerHospital hospital);

  Future<PartnerHospital> updateHospital(PartnerHospital hospital);

  Future<void> deleteHospital(String id);
}
