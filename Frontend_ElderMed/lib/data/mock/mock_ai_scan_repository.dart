import '../../domain/enums/clinical_enums.dart';
import '../../domain/models/scan_recognize_response.dart';
import '../../domain/repositories/scan_repository.dart';

/// AI-Ready Mock Scan Repository implementing `POST /ai/recognize` and
/// `POST /scans/{id}/confirm` for strictly 1 medicine package per session.
class MockAiScanRepository implements ScanRepository {
  @override
  Future<ScanRecognizeResponse> recognizeSinglePackage({
    required String imagePath,
    String? patientId,
    String? actorId,
    AiScanScenario? debugScenario,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 520));

    final scenario = debugScenario ?? AiScanScenario.highConfidenceMatch;
    final scanId = 'scan-${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();

    return switch (scenario) {
      AiScanScenario.blurryImage => ScanRecognizeResponse(
          scanId: scanId,
          actorId: actorId,
          patientId: patientId,
          imagePath: imagePath,
          ocrText: '...M..V.. 2.. G...',
          candidates: const [],
          confidence: 0.14,
          needsConfirmation: true,
          status: ScanStatus.retakeRequired,
          packageCountDetected: 1,
          imageQualityOk: false,
          qualityMessage:
              'Foto kemasan tampak buram atau kurang cahaya sehingga teks obat belum terbaca jelas.',
          createdAt: now,
        ),
      AiScanScenario.highConfidenceMatch => ScanRecognizeResponse(
          scanId: scanId,
          actorId: actorId,
          patientId: patientId,
          imagePath: imagePath,
          ocrText: 'PANADOL REGULAR PARACETAMOL 500 MG KAPLET',
          candidates: const [
            ScanCandidate(
              drugId: 'drug-para-500',
              genericName: 'Paracetamol',
              brand: 'Panadol',
              variant: 'Biru Regular',
              strength: '500 mg',
              confidence: 0.96,
            ),
          ],
          confidence: 0.96,
          needsConfirmation: false,
          status: ScanStatus.confirmed,
          packageCountDetected: 1,
          imageQualityOk: true,
          createdAt: now,
        ),
      AiScanScenario.lowConfidenceAmbiguous => ScanRecognizeResponse(
          scanId: scanId,
          actorId: actorId,
          patientId: patientId,
          imagePath: imagePath,
          ocrText: 'TABLET 20 MG / 500 MG (LABEL TERPOTONG SEBAGIAN)',
          candidates: const [
            ScanCandidate(
              drugId: 'drug-simva-20',
              genericName: 'Simvastatin',
              brand: 'Simvastatin Generik',
              strength: '20 mg',
              confidence: 0.64,
            ),
            ScanCandidate(
              drugId: 'drug-clarithro-500',
              genericName: 'Clarithromycin',
              brand: 'Abbotic',
              variant: 'XL',
              strength: '500 mg',
              confidence: 0.52,
            ),
            ScanCandidate(
              drugId: 'drug-para-500',
              genericName: 'Paracetamol',
              brand: 'Panadol',
              variant: 'Biru Regular',
              strength: '500 mg',
              confidence: 0.45,
            ),
            ScanCandidate(
              drugId: 'drug-calos-500',
              genericName: 'Calcium Carbonate',
              brand: 'Calos',
              variant: 'Chewable',
              strength: '500 mg',
              confidence: 0.39,
            ),
          ],
          confidence: 0.64,
          needsConfirmation: true,
          status: ScanStatus.pendingConfirmation,
          packageCountDetected: 1,
          imageQualityOk: true,
          qualityMessage:
              'Beberapa obat memiliki kemasan atau tulisan serupa. Mohon pilih obat yang tepat.',
          createdAt: now,
        ),
      AiScanScenario.drugNotFound => ScanRecognizeResponse(
          scanId: scanId,
          actorId: actorId,
          patientId: patientId,
          imagePath: imagePath,
          ocrText: 'KEMASAN OBAT TIDAK DIKENALI DI KATALOG OTOMATIS',
          candidates: const [],
          confidence: 0.0,
          needsConfirmation: true,
          status: ScanStatus.fallbackCatalog,
          packageCountDetected: 1,
          imageQualityOk: true,
          qualityMessage:
              'Obat tidak ditemukan otomatis. Silakan cari nama obat secara manual di Katalog Obat.',
          createdAt: now,
        ),
    };
  }

  @override
  Future<ScanRecognizeResponse> confirmScan({
    required String scanId,
    required String drugId,
    required String strength,
    required String patientId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));

    return ScanRecognizeResponse(
      scanId: scanId,
      patientId: patientId,
      ocrText: 'CONFIRMED: $drugId $strength',
      candidates: [
        ScanCandidate(
          drugId: drugId,
          genericName: drugId,
          brand: drugId,
          strength: strength,
          confidence: 1.0,
        ),
      ],
      confidence: 1.0,
      needsConfirmation: false,
      status: ScanStatus.confirmed,
      packageCountDetected: 1,
      imageQualityOk: true,
      createdAt: DateTime.now(),
    );
  }
}
