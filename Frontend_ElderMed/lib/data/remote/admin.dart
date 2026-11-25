import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import 'api_client.dart';

class RemoteHospitals implements PartnerHospitalRepository {
  RemoteHospitals(this.api);
  final ApiClient api;
  @override
  Future<List<PartnerHospital>> getPartnerHospitals({String? query}) async {
    final admin = api.role == 'admin';
    return decodeList(
      await api.request(
        'GET',
        admin ? 'admin/partner-hospitals' : 'partner-hospitals',
        public: !admin,
        query: {'query': ?query},
      ),
      PartnerHospital.fromJson,
    );
  }

  @override
  Future<PartnerHospital?> getHospitalById(String id) => nullableDetail(
    api.request('GET', 'partner-hospitals/$id', public: true),
    PartnerHospital.fromJson,
  );
  @override
  Future<PartnerHospital> createHospital(PartnerHospital hospital) async =>
      PartnerHospital.fromJson(
        await api.request(
          'POST',
          'admin/partner-hospitals',
          body: hospital.toJson()..remove('id'),
        ),
      );
  @override
  Future<PartnerHospital> updateHospital(PartnerHospital hospital) async =>
      PartnerHospital.fromJson(
        await api.request(
          'PATCH',
          'admin/partner-hospitals/${hospital.id}',
          body: hospital.toJson()..remove('id'),
        ),
      );
  @override
  Future<void> deleteHospital(String id) async {
    await api.request('DELETE', 'admin/partner-hospitals/$id');
  }
}

class RemoteAudit implements AuditLogRepository {
  RemoteAudit(this.api);
  final ApiClient api;
  @override
  Future<List<AuditLog>> getAuditLogs({String? entityFilter}) async =>
      decodeList(
        await api.request(
          'GET',
          'admin/audit-logs',
          query: {'entity': ?entityFilter},
        ),
        AuditLog.fromJson,
      );
  @override
  Future<AuditLog> recordLog(AuditLog log) =>
      throw UnsupportedError('Audit dicatat server.');
}
