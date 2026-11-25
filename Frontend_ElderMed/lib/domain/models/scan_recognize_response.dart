import '../enums/clinical_enums.dart';

/// Candidate drug item returned inside `POST /ai/recognize` (`candidates_json`).
class ScanCandidate {
  const ScanCandidate({
    required this.drugId,
    required this.genericName,
    required this.brand,
    this.variant,
    required this.strength,
    required this.confidence,
  });

  final String drugId;
  final String genericName;
  final String brand;
  final String? variant;
  final String strength;
  final double confidence;

  String get displayName {
    final variantPart =
        (variant != null && variant!.trim().isNotEmpty) ? ' $variant' : '';
    return '$brand$variantPart $strength';
  }

  factory ScanCandidate.fromJson(Map<String, dynamic> json) {
    return ScanCandidate(
      drugId: json['drug_id'] as String? ?? '',
      genericName: json['generic_name'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      variant: json['variant'] as String?,
      strength: json['strength'] as String? ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'drug_id': drugId,
      'generic_name': genericName,
      'brand': brand,
      'variant': variant,
      'strength': strength,
      'confidence': confidence,
    };
  }
}

/// FastAPI endpoint: `POST /ai/recognize` & `POST /scans/{id}/confirm`
/// Supabase table: `scan_events`
/// Columns: `id, actor_id, patient_id, image_path, ocr_text, candidates_json, status`
///
/// Priority Rule: Strictly 1 medicine package per scan session.
class ScanRecognizeResponse {
  const ScanRecognizeResponse({
    required this.scanId,
    this.actorId,
    this.patientId,
    this.imagePath,
    required this.ocrText,
    required this.candidates,
    required this.confidence,
    required this.needsConfirmation,
    required this.status,
    this.packageCountDetected = 1,
    this.imageQualityOk = true,
    this.qualityMessage,
    required this.createdAt,
  });

  final String scanId;
  final String? actorId;
  final String? patientId;
  final String? imagePath;
  final String ocrText;
  final List<ScanCandidate> candidates;
  final double confidence;
  final bool needsConfirmation;
  final ScanStatus status;

  /// Priority Rule enforcement: must be 1 package per session.
  final int packageCountDetected;
  final bool imageQualityOk;
  final String? qualityMessage;
  final DateTime createdAt;

  bool get exceedsSinglePackageLimit => packageCountDetected > 1;

  factory ScanRecognizeResponse.fromJson(Map<String, dynamic> json) {
    final rawCandidates = (json['candidate_drugs'] ??
            json['candidates_json'] ??
            json['candidates'] ??
            const []) as List<dynamic>;

    return ScanRecognizeResponse(
      scanId: (json['scan_id'] ?? json['id'] ?? '') as String,
      actorId: json['actor_id'] as String?,
      patientId: json['patient_id'] as String?,
      imagePath: json['image_path'] as String?,
      ocrText: json['ocr_text'] as String? ?? '',
      candidates: rawCandidates
          .whereType<Map<String, dynamic>>()
          .map(ScanCandidate.fromJson)
          .toList(),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      needsConfirmation: json['needs_confirmation'] as bool? ?? true,
      status: ScanStatus.fromApiValue(
        json['status'] as String? ?? 'PENDING_CONFIRMATION',
      ),
      packageCountDetected:
          (json['package_count_detected'] as num?)?.toInt() ?? 1,
      imageQualityOk: json['image_quality_ok'] as bool? ?? true,
      qualityMessage: json['quality_message'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'scan_id': scanId,
      'actor_id': actorId,
      'patient_id': patientId,
      'image_path': imagePath,
      'ocr_text': ocrText,
      'candidate_drugs': candidates.map((c) => c.toJson()).toList(),
      'confidence': confidence,
      'needs_confirmation': needsConfirmation,
      'status': status.apiValue,
      'package_count_detected': packageCountDetected,
      'image_quality_ok': imageQualityOk,
      'quality_message': qualityMessage,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
