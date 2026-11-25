import '../../../../data/providers/repository_providers.dart';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../domain/enums/clinical_enums.dart';
import '../../../../domain/models/scan_recognize_response.dart';
import '../../../../domain/repositories/scan_repository.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../providers/scan_controller.dart';

/// Reusable Single-Package Medicine Scanner (used by Role Orang Tua & Role Anak).
///
/// Enforces:
/// - Strictly 1 medicine package per scan session.
/// - Gallery (Left), Main Shutter (Center), Flash Toggle (Right).
/// - Live camera preview with graceful simulator fallback on emulators/tests.
/// - Top debug button to test all 4 AI response scenarios on physical devices.
class ScanMedicineScreen extends ConsumerStatefulWidget {
  const ScanMedicineScreen({
    super.key,
    this.targetPatientId,
    this.showBackButton = true,
  });

  final String? targetPatientId;
  final bool showBackButton;

  @override
  ConsumerState<ScanMedicineScreen> createState() => _ScanMedicineScreenState();
}

class _ScanMedicineScreenState extends ConsumerState<ScanMedicineScreen> {
  CameraController? _cameraController;
  bool _cameraReady = false;
  bool _cameraUnavailable = false;
  bool _flashOn = false;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _initCameraSafe();
  }

  Future<void> _initCameraSafe() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) setState(() => _cameraUnavailable = true);
        return;
      }
      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _cameraReady = true;
      });
    } catch (e) {
      debugPrint('ElderMed Camera fallback active: $e');
      if (mounted) {
        setState(() {
          _cameraReady = false;
          _cameraUnavailable = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  String get _effectivePatientId {
    final authUser = ref.read(authControllerProvider).user;
    return widget.targetPatientId ?? authUser?.id ?? 'usr-elderly-01';
  }

  String get _effectiveActorId {
    return ref.read(authControllerProvider).user?.id ?? 'usr-elderly-01';
  }

  Future<void> _toggleFlash() async {
    final nextFlash = !_flashOn;
    if (_cameraReady && _cameraController != null) {
      try {
        await _cameraController!.setFlashMode(
          nextFlash ? FlashMode.torch : FlashMode.off,
        );
      } catch (e) {
        debugPrint('Flash toggle fallback: $e');
      }
    }
    if (!mounted) return;
    setState(() => _flashOn = nextFlash);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        content: Text(
          nextFlash
              ? 'Lampu Flash kamera dinyalakan.'
              : 'Lampu Flash dimatikan.',
        ),
      ),
    );
  }

  Future<void> _captureAndRecognize({bool fromGallery = false}) async {
    final scanState = ref.read(scanControllerProvider);
    if (scanState.isProcessing) return;

    String imagePath =
        'simulated/single_pack_${DateTime.now().millisecondsSinceEpoch}.jpg';

    if (fromGallery) {
      try {
        final picked = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
        );
        if (picked != null) {
          imagePath = picked.path;
        } else {
          // User canceled gallery selection on a real device.
          if (!_cameraUnavailable) return;
        }
      } catch (_) {
        // Emulator/test environment fallback uses simulated gallery photo.
      }
    } else if (_cameraReady && _cameraController != null) {
      try {
        final file = await _cameraController!.takePicture();
        imagePath = file.path;
      } catch (_) {
        // Fallback to simulated path on emulator capture errors.
      }
    }

    if (!ref.read(offlineDemoProvider) && imagePath.startsWith('simulated/')) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ambil foto atau pilih gambar dari galeri.'),
          ),
        );
      }
      return;
    }
    final response = await ref
        .read(scanControllerProvider.notifier)
        .recognizePackage(
          imagePath: imagePath,
          patientId: _effectivePatientId,
          actorId: _effectiveActorId,
        );

    if (!mounted) return;
    if (response == null) {
      final message = ref.read(scanControllerProvider).errorMessage;
      if (message != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
      return;
    }
    await _handleAiResponse(response);
  }

  Future<void> _handleAiResponse(ScanRecognizeResponse response) async {
    // Scenario 1: Foto buram / gagal baca
    if (!response.imageQualityOk ||
        response.status == ScanStatus.retakeRequired) {
      await _showBlurryRetakeDialog(response);
      return;
    }

    // Scenario 4: Obat tidak ditemukan -> fallback Katalog Manual
    if (response.candidates.isEmpty ||
        response.status == ScanStatus.fallbackCatalog) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.cautionAccent,
          content: Text(
            'Obat belum ditemukan otomatis. Silakan cari di Katalog Obat Manual.',
          ),
        ),
      );
      await _openManualCatalog();
      return;
    }

    // Scenario 3: Confidence rendah / ambigu -> Bottom Sheet Konfirmasi Obat
    if (response.needsConfirmation) {
      await _showAmbiguousConfirmationSheet(response);
      return;
    }

    // Scenario 2: Confidence tinggi langsung cocok
    final top = response.candidates.first;
    await _confirmAndOpenResult(
      drugId: top.drugId,
      scanId: response.scanId,
      fromManualCatalog: false,
    );
  }

  Future<void> _confirmAndOpenResult({
    required String drugId,
    String? scanId,
    bool fromManualCatalog = false,
  }) async {
    final result = await ref
        .read(scanControllerProvider.notifier)
        .confirmAndCheckDrug(
          patientId: _effectivePatientId,
          drugId: drugId,
          scanId: scanId,
          fromManualCatalog: fromManualCatalog,
        );

    if (!mounted) return;
    if (result == null) {
      final message = ref.read(scanControllerProvider).errorMessage;
      if (message != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
      return;
    }
    context.push(AppRoutes.drugResult, extra: result);
  }

  Future<void> _openManualCatalog() async {
    final selectedDrugId = await context.push<String>(
      AppRoutes.manualCatalog,
      extra: _effectivePatientId,
    );
    if (!mounted || selectedDrugId == null || selectedDrugId.isEmpty) return;

    await _confirmAndOpenResult(
      drugId: selectedDrugId,
      fromManualCatalog: true,
    );
  }

  Future<void> _showBlurryRetakeDialog(ScanRecognizeResponse response) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.blur_on_rounded,
                color: AppColors.cautionAccent,
                size: 28,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Foto Kurang Jelas',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                response.qualityMessage ?? 'Tulisan pada kemasan obat belum terbaca jelas oleh kamera.',
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.softBlueBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tips Pencahayaan & Fokus:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      '• Pindai 1 kemasan obat saja di tempat terang.\n'
                      '• Nyalakan ikon Flash jika ruangan agak redup.\n'
                      '• Tahan kamera stabil berjarak 15–20 cm dari label.',
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          actions: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElderMedButton(
                  label: 'Ambil Ulang Foto',
                  icon: Icons.camera_alt_rounded,
                  height: AppSpacing.elderlyButtonHeight,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
                const SizedBox(height: 8),
                ElderMedButton(
                  label: _flashOn
                      ? 'Cari Manual di Katalog'
                      : 'Nyalakan Flash & Ulangi',
                  icon: _flashOn
                      ? Icons.menu_book_outlined
                      : Icons.flash_on_rounded,
                  variant: ElderMedButtonVariant.secondary,
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    if (_flashOn) {
                      _openManualCatalog();
                    } else {
                      _toggleFlash();
                    }
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAmbiguousConfirmationSheet(
    ScanRecognizeResponse response,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: ClinicalStatusBadge(
                    label: 'Perlu Konfirmasi Identitas Obat',
                    tone: ClinicalTone.caution,
                    icon: Icons.help_outline_rounded,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Konfirmasi Obat',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  response.qualityMessage ?? 'Pilih obat yang paling sesuai dengan kemasan di tangan Anda sebelum pengecekan interaksi.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: response.candidates.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final c = response.candidates[index];
                      final pct = (c.confidence * 100).round();
                      return Material(
                        color: AppColors.scaffoldBg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            _confirmAndOpenResult(
                              drugId: c.drugId,
                              scanId: response.scanId,
                              fromManualCatalog: false,
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusMd,
                              ),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.softBlueBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.medication_rounded,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.displayName,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Generik: ${c.genericName} • ${c.strength}',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.softBlueBg,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        '$pct%',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.textSecondary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ElderMedButton(
                  label: 'Cari Manual di Katalog',
                  icon: Icons.search_rounded,
                  variant: ElderMedButtonVariant.outline,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openManualCatalog();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openDebugScenarioSheet() {
    final current = ref.read(scanControllerProvider).debugScenario;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Simulasi Skenario Respon AI',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih skenario untuk menguji alur scan 1 kemasan di perangkat HP:',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                ...AiScanScenario.values.map((scenario) {
                  final selected = scenario == current;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: selected
                          ? AppColors.softBlueBg
                          : AppColors.scaffoldBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        onTap: () {
                          ref
                              .read(scanControllerProvider.notifier)
                              .setDebugScenario(scenario);
                          Navigator.of(sheetContext).pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusMd,
                            ),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: selected ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                selected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      scenario.label,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      scenario.description,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scanState = ref.watch(scanControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Column(
        children: [
          // Healthcare Blue curved top bar with compact Debug Scenario button
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: AppColors.primaryHeaderGradient,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(AppSpacing.radiusXl),
                bottomRight: Radius.circular(AppSpacing.radiusXl),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                child: Row(
                  children: [
                    if (widget.showBackButton && context.canPop())
                      IconButton(
                        tooltip: 'Kembali',
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.minTouchTarget,
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        onPressed: () => context.pop(),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                      )
                    else
                      const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scan Kemasan Obat',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Pindai 1 kemasan obat per sesi',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (ref.watch(offlineDemoProvider))
                      Semantics(
                        button: true,
                        label: 'Ubah skenario simulasi AI',
                        child: InkWell(
                          key: const Key('scan_debug_scenario_button'),
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                          onTap: _openDebugScenarioSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Test AI',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Camera Preview Area with Centered Scan Frame
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_cameraReady && _cameraController != null)
                      CameraPreview(_cameraController!)
                    else
                      _SimulatedCameraBackdrop(
                        flashOn: _flashOn,
                        isEmulatorFallback: _cameraUnavailable,
                      ),
                    // Center framing overlay
                    _ScanFrameOverlay(
                      scenarioLabel: ref.watch(offlineDemoProvider)
                          ? scanState.debugScenario.label
                          : "Satu kemasan obat",
                      flashOn: _flashOn,
                    ),
                    if (scanState.isProcessing)
                      Container(
                        color: AppColors.textPrimary.withValues(alpha: 0.65),
                        child: const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                              SizedBox(height: 16),
                              Text(
                                'Membaca 1 Kemasan Obat...',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Camera Controls: Gallery (Left) | Shutter (Center) | Flash (Right)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            decoration: const BoxDecoration(
              color: AppColors.cardBg,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // LEFT: Gallery
                      _CameraSideControl(
                        key: const Key('scan_gallery_button'),
                        icon: Icons.photo_library_outlined,
                        label: 'Galeri',
                        isActive: false,
                        onTap: scanState.isProcessing
                            ? null
                            : () => _captureAndRecognize(fromGallery: true),
                      ),
                      // CENTER: Primary Shutter
                      Semantics(
                        button: true,
                        label: 'Ambil foto 1 kemasan obat',
                        child: GestureDetector(
                          key: const Key('scan_shutter_button'),
                          onTap: scanState.isProcessing
                              ? null
                              : () => _captureAndRecognize(fromGallery: false),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 74,
                                height: 74,
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.softBlueBg,
                                  border: Border.all(
                                    color: AppColors.primary,
                                    width: 3,
                                  ),
                                ),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: AppColors.primaryHeaderGradient,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Scan Obat',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // RIGHT: Mandatory Flash Toggle
                      _CameraSideControl(
                        key: const Key('scan_flash_button'),
                        icon: _flashOn
                            ? Icons.flash_on_rounded
                            : Icons.flash_off_rounded,
                        label: _flashOn ? 'Flash Nyala' : 'Flash Mati',
                        isActive: _flashOn,
                        onTap: _toggleFlash,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: scanState.isProcessing
                        ? null
                        : _openManualCatalog,
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: const Text(
                      'Atau cari obat secara manual di Katalog',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraSideControl extends StatelessWidget {
  const _CameraSideControl({
    super.key,
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isActive ? AppColors.cautionBg : AppColors.softBlueBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isActive
                      ? AppColors.cautionAccent
                      : AppColors.primaryBorder,
                  width: 1.4,
                ),
              ),
              child: Icon(
                icon,
                size: 26,
                color: isActive
                    ? AppColors.cautionAccent
                    : AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isActive ? AppColors.cautionText : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SimulatedCameraBackdrop extends StatelessWidget {
  const _SimulatedCameraBackdrop({
    required this.flashOn,
    required this.isEmulatorFallback,
  });

  final bool flashOn;
  final bool isEmulatorFallback;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: flashOn
              ? const [Color(0xFF1E3A5F), Color(0xFF152942)]
              : const [Color(0xFF0F172A), Color(0xFF1E293B)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.medication_liquid_rounded,
              size: 74,
              color: Colors.white.withValues(alpha: flashOn ? 0.42 : 0.25),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: Text(
                isEmulatorFallback
                    ? 'Kamera tidak tersedia. Pilih foto dari galeri.'
                    : 'Menyiapkan Kamera...',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanFrameOverlay extends StatelessWidget {
  const _ScanFrameOverlay({required this.scenarioLabel, required this.flashOn});

  final String scenarioLabel;
  final bool flashOn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.filter_1_rounded,
                  size: 16,
                  color: Color(0xFFBAE6FD),
                ),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Posisikan 1 kemasan obat di tengah bingkai',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Crisp centered frame guide
          SizedBox(
            width: 240,
            height: 220,
            child: CustomPaint(
              painter: _CornerFramePainter(
                color: flashOn
                    ? const Color(0xFFFDE68A)
                    : const Color(0xFF7DD3FC),
              ),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.48),
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            ),
            child: Text(
              'Mode AI: $scenarioLabel',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFFE0F2FE),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerFramePainter extends CustomPainter {
  _CornerFramePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const corner = 30.0;
    const radius = 16.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, corner)
        ..lineTo(0, radius)
        ..quadraticBezierTo(0, 0, radius, 0)
        ..lineTo(corner, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - corner, 0)
        ..lineTo(size.width - radius, 0)
        ..quadraticBezierTo(size.width, 0, size.width, radius)
        ..lineTo(size.width, corner),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - corner)
        ..lineTo(0, size.height - radius)
        ..quadraticBezierTo(0, size.height, radius, size.height)
        ..lineTo(corner, size.height),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - corner, size.height)
        ..lineTo(size.width - radius, size.height)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          size.height - radius,
        )
        ..lineTo(size.width, size.height - corner),
      paint,
    );

    // Subtle horizontal guide line
    final guidePaint = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(18, size.height / 2),
      Offset(size.width - 18, size.height / 2),
      guidePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerFramePainter oldDelegate) =>
      oldDelegate.color != color;
}
