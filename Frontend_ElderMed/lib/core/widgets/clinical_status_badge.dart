import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum ClinicalTone { safe, caution, danger, unknown, info }

/// Soft-Clinical status pill badge strictly following ElderMed color tokens.
class ClinicalStatusBadge extends StatelessWidget {
  const ClinicalStatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.compact = false,
  });

  final String label;
  final ClinicalTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (bg, accent, text) = switch (tone) {
      ClinicalTone.safe => (
          AppColors.safeBg,
          AppColors.safeAccent,
          AppColors.safeText,
        ),
      ClinicalTone.caution => (
          AppColors.cautionBg,
          AppColors.cautionAccent,
          AppColors.cautionText,
        ),
      ClinicalTone.danger => (
          AppColors.dangerBg,
          AppColors.dangerAccent,
          AppColors.dangerText,
        ),
      ClinicalTone.unknown => (
          AppColors.unknownBg,
          AppColors.unknownAccent,
          AppColors.unknownText,
        ),
      ClinicalTone.info => (
          AppColors.softBlueBg,
          AppColors.primary,
          AppColors.primaryDark,
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: accent.withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 14 : 16, color: accent),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: compact ? 12 : 13,
                fontWeight: FontWeight.w700,
                color: text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
