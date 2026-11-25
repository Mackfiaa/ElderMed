import '../../../../data/remote/api_client.dart';
import '../../../auth/presentation/providers/auth_controller.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/tts_service.dart';
import '../../../../data/providers/repository_providers.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/models.dart';
import '../../../../domain/repositories/scan_repository.dart';

/// Immutable bundle passed to DrugResultScreen after confirmation + interaction check.
class ConfirmedDrugResult {
  const ConfirmedDrugResult({
    required this.patientId,
    required this.drug,
    required this.interaction,
    required this.activeScheduleDrugNames,
    this.scanId,
    this.fromManualCatalog = false,
  });

  final String patientId;
  final Drug drug;
  final InteractionCheckResponse interaction;
  final List<String> activeScheduleDrugNames;
  final String? scanId;
  final bool fromManualCatalog;
}

class ScanSessionState {
  const ScanSessionState({
    this.debugScenario = AiScanScenario.highConfidenceMatch,
    this.isProcessing = false,
    this.lastRecognizeResponse,
    this.lastResult,
    this.errorMessage,
  });

  final AiScanScenario debugScenario;
  final bool isProcessing;
  final ScanRecognizeResponse? lastRecognizeResponse;
  final ConfirmedDrugResult? lastResult;
  final String? errorMessage;

  ScanSessionState copyWith({
    AiScanScenario? debugScenario,
    bool? isProcessing,
    ScanRecognizeResponse? lastRecognizeResponse,
    bool clearRecognize = false,
    ConfirmedDrugResult? lastResult,
    bool clearResult = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ScanSessionState(
      debugScenario: debugScenario ?? this.debugScenario,
      isProcessing: isProcessing ?? this.isProcessing,
      lastRecognizeResponse: clearRecognize
          ? null
          : (lastRecognizeResponse ?? this.lastRecognizeResponse),
      lastResult: clearResult ? null : (lastResult ?? this.lastResult),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Reusable scan controller shared by Role Orang Tua and Role Anak.
/// Enforces 1 medicine package per session.
class ScanController extends Notifier<ScanSessionState> {
  @override
  ScanSessionState build() {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    return const ScanSessionState();
  }

  void setDebugScenario(AiScanScenario scenario) {
    state = state.copyWith(debugScenario: scenario, clearError: true);
  }

  void resetSession() {
    state = state.copyWith(
      isProcessing: false,
      clearRecognize: true,
      clearResult: true,
      clearError: true,
    );
  }

  /// Step 1: Call `POST /ai/recognize` for 1 single medicine package.
  Future<ScanRecognizeResponse?> recognizePackage({
    required String imagePath,
    required String patientId,
    required String actorId,
  }) async {
    state = state.copyWith(isProcessing: true, clearError: true);
    try {
      final scanRepo = ref.read(scanRepositoryProvider);
      final response = await scanRepo.recognizeSinglePackage(
        imagePath: imagePath,
        patientId: patientId,
        actorId: actorId,
        debugScenario: state.debugScenario,
      );
      state = state.copyWith(
        isProcessing: false,
        lastRecognizeResponse: response,
      );
      return response;
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: e is ApiException
            ? e.message
            : 'Gagal memproses gambar kemasan obat. Silakan coba lagi.',
      );
      return null;
    }
  }

  /// Step 2 & 3: Call `POST /scans/{id}/confirm` (when from scan) and
  /// automatically run `POST /interactions/check` against patient's active schedules.
  Future<ConfirmedDrugResult?> confirmAndCheckDrug({
    required String patientId,
    required String drugId,
    String? scanId,
    bool fromManualCatalog = false,
  }) async {
    state = state.copyWith(isProcessing: true, clearError: true);
    try {
      final drugRepo = ref.read(drugRepositoryProvider);
      final scanRepo = ref.read(scanRepositoryProvider);
      final scheduleRepo = ref.read(scheduleRepositoryProvider);
      final interactionRepo = ref.read(interactionRepositoryProvider);
      final notificationRepo = ref.read(notificationRepositoryProvider);

      final drug = await drugRepo.getDrugById(drugId);
      if (drug == null) {
        state = state.copyWith(
          isProcessing: false,
          errorMessage: 'Data obat tidak ditemukan pada Master Katalog.',
        );
        return null;
      }

      if (scanId != null && !fromManualCatalog) {
        await scanRepo.confirmScan(
          scanId: scanId,
          drugId: drug.id,
          strength: drug.strength,
          patientId: patientId,
        );
      }

      final activeSchedules = await scheduleRepo.getSchedules(patientId);
      final activeDrugIds = activeSchedules
          .map((s) => s.drugId)
          .toSet()
          .toList();
      final activeDrugNames = activeSchedules
          .map((s) => s.drugName ?? s.drugId)
          .toSet()
          .toList();

      final checkMedicineIds = {...activeDrugIds, drug.id}.toList();
      final interaction = await interactionRepo.checkInteractions(
        patientId: patientId,
        medicineIds: checkMedicineIds,
      );

      // PRD F2: Auto-alert linked doctor & log patient notification when DANGEROUS.
      if (ref.read(offlineDemoProvider) &&
          interaction.status == InteractionSeverity.dangerous) {
        final now = DateTime.now();
        await notificationRepo.addNotification(
          NotificationItem(
            id: 'notif-danger-patient-${now.millisecondsSinceEpoch}',
            recipientId: patientId,
            patientId: patientId,
            type: NotificationType.dangerousInteraction,
            title: 'Peringatan Interaksi Obat Berbahaya',
            body:
                '${drug.displayName} berinteraksi berat dengan obat aktif Anda. Notifikasi otomatis telah dikirim ke Dokter tertaut.',
            deliveryStatus: DeliveryStatus.delivered,
            severity: InteractionSeverity.dangerous,
            isRead: false,
            createdAt: now,
          ),
        );
        await notificationRepo.addNotification(
          NotificationItem(
            id: 'notif-danger-doc-${now.millisecondsSinceEpoch}',
            recipientId: 'usr-doctor-01',
            patientId: patientId,
            type: NotificationType.dangerousInteraction,
            title: 'Alert Interaksi Berat Pasien Tertaut',
            body:
                'Pemeriksaan obat baru ${drug.displayName} memicu status DANGEROUS terhadap obat aktif pasien.',
            deliveryStatus: DeliveryStatus.sent,
            severity: InteractionSeverity.dangerous,
            isRead: false,
            createdAt: now,
          ),
        );
      }

      final confirmed = ConfirmedDrugResult(
        patientId: patientId,
        drug: drug,
        interaction: interaction,
        activeScheduleDrugNames: activeDrugNames,
        scanId: scanId,
        fromManualCatalog: fromManualCatalog,
      );

      state = state.copyWith(isProcessing: false, lastResult: confirmed);
      return confirmed;
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: e is ApiException
            ? e.message
            : 'Gagal memeriksa interaksi obat. Silakan coba lagi.',
      );
      return null;
    }
  }
}

final scanControllerProvider =
    NotifierProvider<ScanController, ScanSessionState>(ScanController.new);

final ttsServiceProvider = Provider<TtsService>((ref) => TtsService());

final drugCatalogProvider = FutureProvider.family<List<Drug>, String>((
  ref,
  query,
) {
  return ref.watch(drugRepositoryProvider).getDrugs(query: query);
});
