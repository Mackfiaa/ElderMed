import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../core/widgets/eldermed_header.dart';
import '../../../../data/providers/repository_providers.dart';

/// Reusable Single-Use QR Scanner Screen powered by `mobile_scanner`,
/// complete with built-in Simulator Mode so it works seamlessly on both
/// physical devices and emulators/tests.
class QrLinkScannerScreen extends ConsumerStatefulWidget {
  const QrLinkScannerScreen({super.key, this.title = 'Scan QR Sekali Pakai'});

  final String title;

  @override
  ConsumerState<QrLinkScannerScreen> createState() =>
      _QrLinkScannerScreenState();
}

class _QrLinkScannerScreenState extends ConsumerState<QrLinkScannerScreen> {
  MobileScannerController? _scannerController;
  bool _simulationMode = false;
  bool _torchOn = false;
  bool _alreadyReturned = false;

  bool get _supportsLiveCamera {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  void initState() {
    super.initState();
    if (_supportsLiveCamera) {
      try {
        _scannerController = MobileScannerController(
          detectionSpeed: DetectionSpeed.noDuplicates,
        );
      } catch (_) {
        _simulationMode = true;
      }
    } else {
      _simulationMode = true;
    }
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    super.dispose();
  }

  void _completeWithPayload(String payload) {
    if (_alreadyReturned || !mounted) return;
    _alreadyReturned = true;
    context.pop(payload);
  }

  Future<void> _simulateScanActivePatient(String patientId) async {
    final linkRepo = ref.read(patientLinkRepositoryProvider);
    final activeToken = await linkRepo.getActiveToken(patientId);
    if (!mounted) return;

    if (activeToken == null) {
      // Fall back to latest token (even if used) so tester can also witness
      // rejection of an already-used single-use QR!
      final latest = await linkRepo.getLatestToken(patientId);
      if (!mounted) return;
      if (latest?.qrPayload != null) {
        _completeWithPayload(latest!.qrPayload!);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.cautionAccent,
          content: Text(
            'Belum ada token QR aktif untuk pasien tersebut. Buat kode/QR baru di akun Orang Tua.',
          ),
        ),
      );
      return;
    }

    _completeWithPayload(
      activeToken.qrPayload ?? activeToken.displayCode ?? '512604',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: Column(
        children: [
          ElderMedHeader(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            child: Row(
              children: [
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
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Arahkan ke QR Sekali Pakai di HP Orang Tua',
                        style: TextStyle(fontSize: 13, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                if (ref.watch(offlineDemoProvider))
                  TextButton.icon(
                    key: const Key('qr_toggle_sim_mode'),
                    onPressed: () {
                      setState(() => _simulationMode = !_simulationMode);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                    ),
                    icon: Icon(
                      _simulationMode
                          ? Icons.camera_alt_outlined
                          : Icons.science_outlined,
                      size: 16,
                    ),
                    label: Text(
                      _simulationMode ? 'Kamera' : 'Simulasi',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Scanner Viewfinder / Simulator Panel
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (!_simulationMode && _scannerController != null)
                      MobileScanner(
                        controller: _scannerController,
                        onDetect: (capture) {
                          for (final barcode in capture.barcodes) {
                            final raw = barcode.rawValue;
                            if (raw != null && raw.trim().isNotEmpty) {
                              _completeWithPayload(raw.trim());
                              break;
                            }
                          }
                        },
                        errorBuilder: (context, error, child) {
                          return _QrSimulatorBackdrop(
                            message: ref.read(offlineDemoProvider)
                                ? 'Kamera tidak aktif. Gunakan simulasi di bawah.'
                                : 'Kamera tidak tersedia. Kembali untuk memasukkan kode.',
                          );
                        },
                      )
                    else
                      _QrSimulatorBackdrop(
                        message: !ref.watch(offlineDemoProvider)
                            ? 'Kamera tidak tersedia. Kembali untuk memasukkan kode.'
                            : 'Mode Simulasi Scan QR Aktif — pilih simulasi QR pasien di bawah untuk menguji koneksi sekali pakai.',
                      ),
                    // Crisp centered QR reticle
                    Center(
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFF7DD3FC),
                            width: 3.5,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 14,
                      left: 14,
                      right: 14,
                      child: Center(
                        child: ClinicalStatusBadge(
                          label: 'QR Otomatis Hangus Setelah 1x Terhubung',
                          tone: ClinicalTone.info,
                          icon: Icons.verified_user_outlined,
                          compact: true,
                        ),
                      ),
                    ),
                    if (!_simulationMode && _scannerController != null)
                      Positioned(
                        bottom: 16,
                        right: 16,
                        child: FloatingActionButton.small(
                          heroTag: 'qr_torch_fab',
                          backgroundColor: Colors.black.withValues(alpha: 0.6),
                          foregroundColor: Colors.white,
                          onPressed: () async {
                            try {
                              await _scannerController?.toggleTorch();
                              if (mounted) {
                                setState(() => _torchOn = !_torchOn);
                              }
                            } catch (_) {}
                          },
                          child: Icon(
                            _torchOn
                                ? Icons.flash_on_rounded
                                : Icons.flash_off_rounded,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          if (ref.watch(offlineDemoProvider))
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Simulasi Scan QR Sekali Pakai (Demo Cepat)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElderMedButton(
                      key: const Key('simulate_scan_qr_ratna'),
                      label: 'Simulasikan Scan QR Ibu Ratna (512-604)',
                      icon: Icons.qr_code_scanner_rounded,
                      height: 50,
                      onPressed: () =>
                          _simulateScanActivePatient('usr-elderly-03'),
                    ),
                    const SizedBox(height: 8),
                    ElderMedButton(
                      key: const Key('simulate_scan_qr_sari'),
                      label: 'Simulasikan Scan QR Aktif Ibu Sari',
                      icon: Icons.qr_code_2_rounded,
                      variant: ElderMedButtonVariant.secondary,
                      height: 48,
                      onPressed: () =>
                          _simulateScanActivePatient('usr-elderly-01'),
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

class _QrSimulatorBackdrop extends StatelessWidget {
  const _QrSimulatorBackdrop({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
        ),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Icon(
            Icons.qr_code_2_rounded,
            size: 64,
            color: Colors.white.withValues(alpha: 0.25),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
