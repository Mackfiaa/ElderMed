import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import 'api_client.dart';

class RemoteDrugs implements DrugRepository {
  RemoteDrugs(this.api);
  final ApiClient api;
  @override
  Future<List<Drug>> getDrugs({String? query}) async => decodeList(
    await api.request('GET', 'drugs', query: {'query': ?query}),
    Drug.fromJson,
  );
  @override
  Future<Drug?> getDrugById(String drugId) =>
      nullableDetail(api.request('GET', 'drugs/$drugId'), Drug.fromJson);
  Json _fields(Drug item) => item.toJson()
    ..remove('id')
    ..remove('verified_at')
    ..['is_verified'] = item.verifiedAt != null;
  @override
  Future<Drug> createDrug(Drug drug) async => Drug.fromJson(
    await api.request(
      'POST',
      'admin/drugs',
      body: _fields(drug)..remove('version'),
    ),
  );
  @override
  Future<Drug> updateDrug(Drug drug) async => Drug.fromJson(
    await api.request('PATCH', 'admin/drugs/${drug.id}', body: _fields(drug)),
  );
  @override
  Future<void> deleteDrug(String drugId) async {
    await api.request('DELETE', 'admin/drugs/$drugId');
  }
}

class RemoteInteractions implements InteractionRepository {
  RemoteInteractions(this.api);
  final ApiClient api;
  @override
  Future<InteractionCheckResponse> checkInteractions({
    required String patientId,
    required List<String> medicineIds,
  }) async => InteractionCheckResponse.fromJson(
    await api.request(
      'POST',
      'interactions/check',
      body: {'patient_id': patientId, 'medicine_ids': medicineIds},
    ),
  );
  @override
  Future<List<DrugInteractionRule>> getAllRules() async => decodeList(
    await api.request('GET', 'admin/rules'),
    DrugInteractionRule.fromJson,
  );
  Json _fields(DrugInteractionRule r) => {
    'drug_a_id': r.drugAId,
    'drug_b_id': r.drugBId,
    'severity': r.severity.apiValue,
    'rationale': r.rationale,
    'source': r.source,
    'recommendation': r.recommendation,
    'is_reviewed': r.reviewedAt != null,
  };
  @override
  Future<DrugInteractionRule> createRule(DrugInteractionRule rule) async =>
      DrugInteractionRule.fromJson(
        await api.request('POST', 'admin/rules', body: _fields(rule)),
      );
  @override
  Future<DrugInteractionRule> updateRule(DrugInteractionRule rule) async =>
      DrugInteractionRule.fromJson(
        await api.request(
          'PATCH',
          'admin/rules/${rule.id}',
          body: _fields(rule),
        ),
      );
  @override
  Future<void> deleteRule(String ruleId) async {
    await api.request('DELETE', 'admin/rules/$ruleId');
  }
}

class RemoteScans implements ScanRepository {
  RemoteScans(this.api);
  final ApiClient api;
  @override
  Future<ScanRecognizeResponse> recognizeSinglePackage({
    required String imagePath,
    String? patientId,
    String? actorId,
    AiScanScenario? debugScenario,
  }) async {
    final image = XFile(imagePath);
    if (await image.length() > 8 * 1024 * 1024) {
      throw const ApiException(413, 'Ukuran gambar melebihi 8 MB.');
    }
    final bytes = await image.readAsBytes();
    final type = bytes.length >= 3 && bytes[0] == 255 && bytes[1] == 216
        ? 'jpeg'
        : bytes.length >= 8 && bytes[0] == 137 && bytes[1] == 80
        ? 'png'
        : null;
    if (type == null) {
      throw const ApiException(415, 'Pilih foto JPEG atau PNG.');
    }
    final file = http.MultipartFile.fromBytes(
      'file',
      bytes,
      filename: 'kemasan.$type',
      contentType: http.MediaType('image', type),
    );
    return ScanRecognizeResponse.fromJson(
      await api.request(
        'POST',
        'ai/recognize',
        file: file,
        body: {'patient_id': ?patientId},
      ),
    );
  }

  @override
  Future<ScanRecognizeResponse> confirmScan({
    required String scanId,
    required String drugId,
    required String strength,
    required String patientId,
  }) async => ScanRecognizeResponse.fromJson(
    await api.request(
      'POST',
      'scans/$scanId/confirm',
      body: {'drug_id': drugId, 'strength': strength, 'patient_id': patientId},
    ),
  );
}
