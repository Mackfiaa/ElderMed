import '../models/scan_recognize_response.dart';

/// Debug simulation scenarios for testing all 4 AI scan response paths on mobile.
enum AiScanScenario {
  highConfidenceMatch(
    'Confidence Tinggi (Langsung Cocok)',
    'Langsung mengenali 1 kemasan obat dengan akurasi tinggi.',
  ),
  lowConfidenceAmbiguous(
    'Confidence Rendah / Ambigu',
    'Menampilkan pilihan kandidat obat untuk dikonfirmasi pengguna.',
  ),
  blurryImage(
    'Foto Buram / Gagal Baca',
    'Meminta pengguna memperbaiki pencahayaan dan mengambil ulang foto.',
  ),
  drugNotFound(
    'Obat Tidak Ditemukan',
    'Mengarahkan pengguna mencari obat secara manual di Katalog.',
  );

  const AiScanScenario(this.label, this.description);
  final String label;
  final String description;
}

/// Abstract repository for F1 medicine scan (`POST /ai/recognize`, `POST /scans/{id}/confirm`).
/// Priority Rule: Strictly 1 medicine package per scan session.
abstract class ScanRepository {
  Future<ScanRecognizeResponse> recognizeSinglePackage({
    required String imagePath,
    String? patientId,
    String? actorId,
    AiScanScenario? debugScenario,
  });

  Future<ScanRecognizeResponse> confirmScan({
    required String scanId,
    required String drugId,
    required String strength,
    required String patientId,
  });
}
