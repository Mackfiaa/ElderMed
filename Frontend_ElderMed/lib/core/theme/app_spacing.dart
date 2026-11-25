import 'package:material_ui/material_ui.dart';

/// Generous spacing and elderly-accessible touch targets.
abstract final class AppSpacing {
  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  /// Accessible touch target heights (minimum 48–52px per ElderMed standard)
  static const double minTouchTarget = 48.0;
  static const double buttonHeight = 52.0;
  static const double elderlyButtonHeight = 56.0;
  static const double inputMinHeight = 54.0;

  /// Border radii
  static const double radiusSm = 10.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 18.0;
  static const double radiusXl = 24.0;
  static const double radiusPill = 999.0;

  /// Standard mobile screen padding
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: 20.0,
    vertical: 16.0,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(20.0);
}
