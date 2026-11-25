import 'package:material_ui/material_ui.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';

/// Official ElderMed logo widget using `assets/images/logo_eldermed.png`,
/// framed with Healthcare Blue (#0284C7–#0369A1) accents.
class ElderMedLogo extends StatelessWidget {
  const ElderMedLogo({
    super.key,
    this.size = 76,
    this.onDarkHeader = true,
  });

  final double size;
  final bool onDarkHeader;

  @override
  Widget build(BuildContext context) {
    final outerRadius = size * 0.26;
    final innerRadius = size * 0.21;

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.055),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(outerRadius),
        gradient: onDarkHeader
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.28),
                  AppColors.primaryDark.withValues(alpha: 0.45),
                ],
              )
            : AppColors.primaryHeaderGradient,
        border: Border.all(
          color: onDarkHeader
              ? Colors.white.withValues(alpha: 0.65)
              : AppColors.primaryBorder,
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(
              alpha: onDarkHeader ? 0.32 : 0.16,
            ),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(innerRadius),
          color: AppColors.softBlueBg,
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          AppConstants.logoAssetPath,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
          semanticLabel: 'Logo ElderMed',
        ),
      ),
    );
  }
}
