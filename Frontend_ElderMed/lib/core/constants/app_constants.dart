/// Global application constants aligned with ElderMed PRD v2.0
/// and Tahap 1–Final priority overrides.
abstract final class AppConstants {
  static const String appName = 'ElderMed';
  static const String appTagline =
      'Pendamping Pengelolaan Obat Lansia, Keluarga & Dokter';

  /// Assets
  static const String logoAssetPath = 'assets/images/logo_eldermed.png';

  /// Default patient timezone for schedules & dose deadlines
  static const String defaultTimezone = 'Asia/Jakarta';

  /// Priority Rule: Maximum 1 medicine package scanned per session
  static const int maxScanPackagesPerSession = 1;

  /// Priority Rule: Family & doctor link code / QR is strictly single-use
  static const bool linkTokenSingleUse = true;
  static const int linkCodeLength = 6;
  static const Duration linkTokenTtl = Duration(minutes: 15);

  /// PRD F7/F8: Confirmation window is strictly 15 minutes (ON_TIME or MISSED)
  static const Duration doseConfirmationWindow = Duration(minutes: 15);

  /// REST API v1 paths (FastAPI monolith modular)
  static const String apiBaseUrlPlaceholder = 'https://api.eldermed.id/v1';
  static const String endpointAiRecognize = '/ai/recognize';
  static const String endpointScanConfirm = '/scans/{id}/confirm';
  static const String endpointInteractionsCheck = '/interactions/check';
  static const String endpointDrugs = '/drugs';
  static const String endpointLinks = '/links';
  static const String endpointLinkTokens = '/link-tokens';
  static const String endpointPartnerHospitals = '/partner-hospitals';
  static const String endpointSchedules = '/schedules';
  static const String endpointDoseOccurrences = '/dose-occurrences';
  static const String endpointAdherenceHistory = '/adherence/history';
  static const String endpointAdherenceStats = '/adherence/stats';
  static const String endpointNotifications = '/notifications';
  static const String endpointAdminDrugs = '/admin/drugs';
  static const String endpointAdminRules = '/admin/rules';
  static const String endpointAdminUsers = '/admin/users';
  static const String endpointAdminAuditLogs = '/admin/audit-logs';

  /// Legal & compliance versioning
  static const String termsVersion = 'v1.0-UU-PDP-2026';
  static const String medicalDisclaimerShort =
      'ElderMed adalah aplikasi pendamping pengelolaan obat, BUKAN alat '
      'diagnosis medis dan BUKAN pengganti konsultasi dokter atau apoteker.';
}
