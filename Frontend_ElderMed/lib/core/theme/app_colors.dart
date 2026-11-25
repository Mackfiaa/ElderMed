import 'package:material_ui/material_ui.dart';

/// ElderMed Soft-Clinical Healthcare Blue Design System Colors.
///
/// Explicitly avoids harsh neon colors for elderly eye comfort and
/// calm clinical clarity.
abstract final class AppColors {
  // Primary (Healthcare Blue)
  static const Color primary = Color(0xFF0284C7);
  static const Color primaryDark = Color(0xFF0369A1);
  static const Color softBlueBg = Color(0xFFF0F9FF);
  static const Color primaryBorder = Color(0xFFBAE6FD);

  // Surfaces & Typography
  static const Color scaffoldBg = Color(0xFFF8FAFC);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Soft-Clinical Status: Safe / Tepat Waktu (Hijau Lembut)
  static const Color safeAccent = Color(0xFF15803D);
  static const Color safeBg = Color(0xFFDCFCE7);
  static const Color safeText = Color(0xFF166534);

  // Soft-Clinical Status: Caution / Perhatian (Amber Lembut)
  static const Color cautionAccent = Color(0xFFD97706);
  static const Color cautionBg = Color(0xFFFEF3C7);
  static const Color cautionText = Color(0xFF92400E);

  // Soft-Clinical Status: Danger / Terlewat (Merah Lembut)
  static const Color dangerAccent = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color dangerText = Color(0xFF991B1B);

  // Soft-Clinical Status: Unknown (Netral)
  static const Color unknownAccent = Color(0xFF475569);
  static const Color unknownBg = Color(0xFFF1F5F9);
  static const Color unknownText = Color(0xFF334155);

  // Healthcare Blue Header Gradient (harmonizes with logo frame)
  static const LinearGradient primaryHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryDark],
  );
}
