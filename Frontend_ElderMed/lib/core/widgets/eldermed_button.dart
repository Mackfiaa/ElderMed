import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum ElderMedButtonVariant { primary, secondary, outline, danger }

/// Elderly-accessible action button with guaranteed minimum height (52–56px),
/// clear label typography, and built-in loading indicator.
class ElderMedButton extends StatelessWidget {
  const ElderMedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.variant = ElderMedButtonVariant.primary,
    this.height = AppSpacing.buttonHeight,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final ElderMedButtonVariant variant;
  final double height;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final child = _buildContent();

    final button = switch (variant) {
      ElderMedButtonVariant.primary => ElevatedButton(
          onPressed: effectiveOnPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textOnPrimary,
            disabledBackgroundColor: AppColors.border,
            disabledForegroundColor: AppColors.textSecondary,
            minimumSize: Size(expanded ? double.infinity : 0, height),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
          ),
          child: child,
        ),
      ElderMedButtonVariant.secondary => ElevatedButton(
          onPressed: effectiveOnPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.softBlueBg,
            foregroundColor: AppColors.primaryDark,
            disabledBackgroundColor: AppColors.unknownBg,
            disabledForegroundColor: AppColors.textSecondary,
            minimumSize: Size(expanded ? double.infinity : 0, height),
            elevation: 0,
            side: const BorderSide(color: AppColors.primaryBorder, width: 1.2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
          ),
          child: child,
        ),
      ElderMedButtonVariant.outline => OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            backgroundColor: AppColors.cardBg,
            minimumSize: Size(expanded ? double.infinity : 0, height),
            side: const BorderSide(color: AppColors.primary, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
          ),
          child: child,
        ),
      ElderMedButtonVariant.danger => ElevatedButton(
          onPressed: effectiveOnPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.dangerBg,
            foregroundColor: AppColors.dangerText,
            minimumSize: Size(expanded ? double.infinity : 0, height),
            elevation: 0,
            side: BorderSide(
              color: AppColors.dangerAccent.withValues(alpha: 0.35),
              width: 1.2,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
          ),
          child: child,
        ),
    };

    return button;
  }

  Widget _buildContent() {
    if (isLoading) {
      final indicatorColor = variant == ElderMedButtonVariant.primary
          ? Colors.white
          : AppColors.primaryDark;
      return SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(indicatorColor),
        ),
      );
    }

    return Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    );
  }
}
