import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/clinical_status_badge.dart';
import '../../../../core/widgets/eldermed_button.dart';
import '../../../../domain/models/partner_hospital.dart';

/// Reusable Partner Hospital (RS Mitra) card displaying name, address,
/// specialties, Detail button, and Call/Telephone button.
class PartnerHospitalCard extends StatelessWidget {
  const PartnerHospitalCard({
    super.key,
    required this.hospital,
  });

  final PartnerHospital hospital;

  void _showHospitalDetailSheet(BuildContext context) {
    showModalBottomSheet<void>(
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
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ClinicalStatusBadge(
                      label: hospital.type,
                      tone: ClinicalTone.info,
                      icon: Icons.verified_rounded,
                      compact: true,
                    ),
                    if (hospital.bpjsSupported)
                      const ClinicalStatusBadge(
                        label: 'Melayani BPJS',
                        tone: ClinicalTone.safe,
                        compact: true,
                      ),
                    if (hospital.geriatricClinicAvailable)
                      const ClinicalStatusBadge(
                        label: 'Poli Geriatri',
                        tone: ClinicalTone.caution,
                        compact: true,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  hospital.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                if (hospital.description != null) ...[
                  Text(
                    hospital.description!,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                _InfoLine(
                  icon: Icons.location_on_outlined,
                  label: 'Alamat',
                  value: hospital.address,
                ),
                const SizedBox(height: 8),
                _InfoLine(
                  icon: Icons.access_time_rounded,
                  label: 'Jam Layanan',
                  value: hospital.operatingHours,
                ),
                const SizedBox(height: 8),
                _InfoLine(
                  icon: Icons.medical_services_outlined,
                  label: 'Spesialisasi',
                  value: hospital.specialtiesSummary,
                ),
                const SizedBox(height: 8),
                _InfoLine(
                  icon: Icons.call_outlined,
                  label: 'Telepon',
                  value: hospital.phone,
                ),
                if (hospital.emergencyPhone != null) ...[
                  const SizedBox(height: 8),
                  _InfoLine(
                    icon: Icons.emergency_outlined,
                    label: 'IGD Darurat',
                    value: hospital.emergencyPhone!,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ElderMedButton(
                  label: 'Salin & Hubungi ${hospital.phone}',
                  icon: Icons.call_rounded,
                  height: AppSpacing.elderlyButtonHeight,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _handleCallAction(context, hospital);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleCallAction(
    BuildContext context,
    PartnerHospital hospital,
  ) async {
    await Clipboard.setData(ClipboardData(text: hospital.phone));
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.call_rounded, color: AppColors.primary),
            SizedBox(width: 10),
            Expanded(child: Text('Hubungi Rumah Sakit')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hospital.name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Nomor telepon ${hospital.phone} telah disalin ke papan klip (clipboard) sehingga Anda dapat langsung memanggil melalui aplikasi Telepon di HP.',
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
            if (hospital.emergencyPhone != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Nomor IGD Darurat: ${hospital.emergencyPhone}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dangerText,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          ElderMedButton(
            label: 'Tutup',
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.softBlueBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: const Icon(
                  Icons.local_hospital_rounded,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hospital.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hospital.address,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ...hospital.specialties.take(3).map(
                    (spec) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.softBlueBg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                      child: Text(
                        spec,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
              if (hospital.distanceKm != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.unknownBg,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    '${hospital.distanceKm!.toStringAsFixed(1)} km',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.unknownText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElderMedButton(
                  label: 'Detail',
                  icon: Icons.info_outline_rounded,
                  variant: ElderMedButtonVariant.secondary,
                  height: 48,
                  onPressed: () => _showHospitalDetailSheet(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElderMedButton(
                  label: 'Telepon',
                  icon: Icons.call_rounded,
                  variant: ElderMedButtonVariant.primary,
                  height: 48,
                  onPressed: () => _handleCallAction(context, hospital),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: AppColors.primaryDark),
        const SizedBox(width: 10),
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
