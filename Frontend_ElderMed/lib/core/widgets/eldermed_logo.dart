import 'package:material_ui/material_ui.dart';
import '../constants/app_constants.dart';

class ElderMedLogo extends StatelessWidget {
  const ElderMedLogo({
    super.key,
    this.size = 76,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AppConstants.logoAssetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Logo ElderMed',
    );
  }
}
