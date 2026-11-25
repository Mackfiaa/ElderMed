import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';

/// Reusable Connect Patient/Parent Card shared by Role Anak & Role Dokter.
/// Supports BOTH "Input Kode 6 Digit" and "Scan QR Sekali Pakai".
class ConnectPatientCard extends StatefulWidget {
  const ConnectPatientCard({
    super.key,
    required this.title,
    required this.buttonLabel,
    required this.onConnectWithCodeOrQr,
    this.isSubmitting = false,
  });

  final String title;
  final String buttonLabel;
  final Future<String?> Function(String codeOrQrPayload) onConnectWithCodeOrQr;
  final bool isSubmitting;

  @override
  State<ConnectPatientCard> createState() => _ConnectPatientCardState();
}

class _ConnectPatientCardState extends State<ConnectPatientCard> {
  final _codeController = TextEditingController();
  String? _inlineError;
  bool _localBusy = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submitPayload(String payload) async {
    final cleaned = payload.trim();
    if (cleaned.isEmpty) {
      setState(() {
        _inlineError = 'Masukkan 6 digit kode sekali pakai terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _inlineError = null;
      _localBusy = true;
    });

    try {
      final error = await widget.onConnectWithCodeOrQr(cleaned);
      if (!mounted) return;
      if (error != null) {
        setState(() => _inlineError = error);
      } else {
        _codeController.clear();
        setState(() => _inlineError = null);
      }
    } finally {
      if (mounted) setState(() => _localBusy = false);
    }
  }

  Future<void> _openQrScanner() async {
    final scannedPayload = await context.push<String>(
      AppRoutes.qrLinkScanner,
      extra: 'Scan QR Sekali Pakai',
    );
    if (!mounted || scannedPayload == null || scannedPayload.trim().isEmpty) {
      return;
    }
    await _submitPayload(scannedPayload);
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.isSubmitting || _localBusy;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.primaryBorder, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.link_rounded, color: AppColors.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const ClinicalStatusBadge(
                label: 'Sekali Pakai',
                tone: ClinicalTone.info,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Masukkan kode 6 digit atau pindai QR sekali pakai milik Orang Tua (kode demo siap uji: 512604 — Ibu Ratna Dewi).',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('link_code_input_field'),
            controller: _codeController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 6,
              color: AppColors.primaryDark,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: '5 1 2 6 0 4',
              hintStyle: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                letterSpacing: 6,
                color: AppColors.textSecondary.withValues(alpha: 0.45),
              ),
              filled: true,
              fillColor: AppColors.softBlueBg,
            ),
            onSubmitted: (_) => _submitPayload(_codeController.text),
          ),
          if (_inlineError != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.dangerBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.dangerAccent.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppColors.dangerAccent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _inlineError!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.dangerText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ElderMedButton(
                  key: const Key('submit_link_code_button'),
                  label: widget.buttonLabel,
                  icon: Icons.person_add_alt_1_rounded,
                  height: 50,
                  isLoading: busy,
                  onPressed: () => _submitPayload(_codeController.text),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElderMedButton(
                  key: const Key('open_qr_link_scanner_button'),
                  label: 'Scan QR',
                  icon: Icons.qr_code_scanner_rounded,
                  variant: ElderMedButtonVariant.secondary,
                  height: 50,
                  onPressed: busy ? null : _openQrScanner,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
