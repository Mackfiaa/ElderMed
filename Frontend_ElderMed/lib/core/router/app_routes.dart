import '../../../../domain/enums/user_role.dart';

/// Centralized GoRouter paths for ElderMed mobile app across all 4 roles.
abstract final class AppRoutes {
  static const String login = '/login';
  static const String terms = '/terms';
  static const String register = '/register';

  // Role-scoped home routes
  static const String elderlyHome = '/elderly';
  static const String elderlySchedule = '/elderly/schedule';
  static const String familyHome = '/family';
  static const String familySchedule = '/family/schedule';
  static const String doctorHome = '/doctor';
  static const String adminHome = '/admin';

  // Shared feature routes (Orang Tua, Anak, Dokter)
  static const String scanMedicine = '/scan';
  static const String manualCatalog = '/scan/catalog';
  static const String drugResult = '/scan/result';
  static const String partnerHospitals = '/hospitals';
  static const String notifications = '/notifications';
  static const String qrLinkScanner = '/qr-link-scanner';
  static const String doctorNotifications = '/doctor/notifications';

  // Admin CRUD & Detail routes
  static const String adminUserDetail = '/admin/users/detail';
  static const String adminUserForm = '/admin/users/form';
  static const String adminDrugDetail = '/admin/drugs/detail';
  static const String adminDrugForm = '/admin/drugs/form';
  static const String adminRuleForm = '/admin/rules/form';
  static const String adminHospitalForm = '/admin/hospitals/form';

  static String homeForRole(UserRole role) {
    return switch (role) {
      UserRole.orangTua => elderlyHome,
      UserRole.anak => familyHome,
      UserRole.dokter => doctorHome,
      UserRole.admin => adminHome,
    };
  }
}
