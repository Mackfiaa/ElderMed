import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/models.dart';
import '../../features/admin/presentation/screens/admin_drug_detail_screen.dart';
import '../../features/admin/presentation/screens/admin_drug_form_screen.dart';
import '../../features/admin/presentation/screens/admin_hospital_form_screen.dart';
import '../../features/admin/presentation/screens/admin_rule_form_screen.dart';
import '../../features/admin/presentation/screens/admin_shell_screen.dart';
import '../../features/admin/presentation/screens/admin_user_detail_screen.dart';
import '../../features/admin/presentation/screens/admin_user_form_screen.dart';
import '../../features/auth/presentation/providers/auth_controller.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/terms_privacy_screen.dart';
import '../../features/doctor/presentation/screens/doctor_notifications_screen.dart';
import '../../features/doctor/presentation/screens/doctor_shell_screen.dart';
import '../../features/elderly/presentation/screens/elderly_shell_screen.dart';
import '../../features/elderly/presentation/screens/manual_schedule_screen.dart';
import '../../features/family/presentation/screens/family_shell_screen.dart';
import '../../features/hospitals/presentation/screens/partner_hospitals_screen.dart';
import '../../features/linking/presentation/screens/qr_link_scanner_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/scan/presentation/providers/scan_controller.dart';
import '../../features/scan/presentation/screens/drug_result_screen.dart';
import '../../features/scan/presentation/screens/manual_drug_catalog_screen.dart';
import '../../features/scan/presentation/screens/scan_medicine_screen.dart';
import 'app_routes.dart';

/// Bridges Riverpod [authControllerProvider] changes to GoRouter refresh events.
class _AuthRouterRefresh extends ChangeNotifier {
  _AuthRouterRefresh(Ref ref) {
    _subscription = ref.listen<AuthState>(
      authControllerProvider,
      (_, _) => notifyListeners(),
    );
  }

  late final ProviderSubscription<AuthState> _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _AuthRouterRefresh(ref);
  ref.onDispose(refreshListenable.dispose);

  const roleHomeRoutes = {
    AppRoutes.elderlyHome,
    AppRoutes.familyHome,
    AppRoutes.doctorHome,
    AppRoutes.adminHome,
  };

  return GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      final isTermsViewOnly =
          location == AppRoutes.terms &&
          state.uri.queryParameters['viewOnly'] == 'true';

      final isPublicAuthRoute =
          location == AppRoutes.login ||
          location == AppRoutes.terms ||
          location == AppRoutes.register;

      if (!authState.isAuthenticated) {
        if (location == AppRoutes.register &&
            !authState.hasAcceptedLegalConsent) {
          return AppRoutes.terms;
        }
        if (!isPublicAuthRoute) {
          return AppRoutes.login;
        }
        return null;
      }

      if (isTermsViewOnly) {
        return null;
      }

      final targetHome = AppRoutes.homeForRole(authState.user!.role);

      if (isPublicAuthRoute) {
        return targetHome;
      }

      if (location.startsWith('/admin') &&
          authState.user!.role.apiValue != 'admin') {
        return targetHome;
      }
      if (roleHomeRoutes.contains(location) && location != targetHome) {
        return targetHome;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.terms,
        name: 'terms',
        builder: (context, state) {
          final viewOnly = state.uri.queryParameters['viewOnly'] == 'true';
          return TermsPrivacyScreen(viewOnly: viewOnly);
        },
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.elderlyHome,
        name: 'elderlyHome',
        builder: (context, state) => const ElderlyShellScreen(),
      ),
      GoRoute(
        path: AppRoutes.familyHome,
        name: 'familyHome',
        builder: (context, state) => const FamilyShellScreen(),
      ),
      GoRoute(
        path: AppRoutes.doctorHome,
        name: 'doctorHome',
        builder: (context, state) => const DoctorShellScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminHome,
        name: 'adminHome',
        builder: (context, state) => const AdminShellScreen(),
      ),
      // Reusable Single-Pack Scan Flow (Orang Tua & Anak)
      GoRoute(
        path: AppRoutes.scanMedicine,
        name: 'scanMedicine',
        builder: (context, state) {
          final patientId = state.extra as String?;
          return ScanMedicineScreen(targetPatientId: patientId);
        },
      ),
      GoRoute(
        path: AppRoutes.manualCatalog,
        name: 'manualCatalog',
        builder: (context, state) => const ManualDrugCatalogScreen(),
      ),
      GoRoute(
        path: AppRoutes.drugResult,
        name: 'drugResult',
        builder: (context, state) {
          final result = state.extra as ConfirmedDrugResult?;
          if (result == null) {
            return const ElderlyShellScreen();
          }
          return DrugResultScreen(result: result);
        },
      ),
      // Reusable Manual Schedule Form (Orang Tua & Anak)
      GoRoute(
        path: AppRoutes.manualScheduleForm,
        name: 'manualScheduleForm',
        builder: (context, state) {
          final extra = state.extra;
          Drug? prefillDrug;
          Schedule? existingSchedule;
          String? targetPatientId;
          if (extra is Map<String, dynamic>) {
            prefillDrug = extra['prefillDrug'] as Drug?;
            existingSchedule = extra['existingSchedule'] as Schedule?;
            targetPatientId = extra['targetPatientId'] as String?;
          }
          return ManualScheduleScreen(
            prefillDrug: prefillDrug,
            existingSchedule: existingSchedule,
            targetPatientId: targetPatientId,
          );
        },
      ),
      // Reusable Single-Use QR Link Scanner (Anak & Dokter)
      GoRoute(
        path: AppRoutes.qrLinkScanner,
        name: 'qrLinkScanner',
        builder: (context, state) {
          final title = state.extra as String? ?? 'Scan QR Sekali Pakai';
          return QrLinkScannerScreen(title: title);
        },
      ),
      // Partner Hospitals Directory (RS Mitra)
      GoRoute(
        path: AppRoutes.partnerHospitals,
        name: 'partnerHospitals',
        builder: (context, state) => const PartnerHospitalsScreen(),
      ),
      // Notifications Center (Elderly & General)
      GoRoute(
        path: AppRoutes.notifications,
        name: 'notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      // Doctor Notifications Center
      GoRoute(
        path: AppRoutes.doctorNotifications,
        name: 'doctorNotifications',
        builder: (context, state) => const DoctorNotificationsScreen(),
      ),
      // ==================== ADMIN CRUD SUB-ROUTES ====================
      GoRoute(
        path: AppRoutes.adminUserDetail,
        name: 'adminUserDetail',
        builder: (context, state) {
          final userId = state.extra as String? ?? '';
          return AdminUserDetailScreen(userId: userId);
        },
      ),
      GoRoute(
        path: AppRoutes.adminUserForm,
        name: 'adminUserForm',
        builder: (context, state) {
          final existingUser = state.extra as UserProfile?;
          return AdminUserFormScreen(existingUser: existingUser);
        },
      ),
      GoRoute(
        path: AppRoutes.adminDrugDetail,
        name: 'adminDrugDetail',
        builder: (context, state) {
          final drugId = state.extra as String? ?? '';
          return AdminDrugDetailScreen(drugId: drugId);
        },
      ),
      GoRoute(
        path: AppRoutes.adminDrugForm,
        name: 'adminDrugForm',
        builder: (context, state) {
          final existingDrug = state.extra as Drug?;
          return AdminDrugFormScreen(existingDrug: existingDrug);
        },
      ),
      GoRoute(
        path: AppRoutes.adminRuleForm,
        name: 'adminRuleForm',
        builder: (context, state) {
          final existingRule = state.extra as DrugInteractionRule?;
          return AdminRuleFormScreen(existingRule: existingRule);
        },
      ),
      GoRoute(
        path: AppRoutes.adminHospitalForm,
        name: 'adminHospitalForm',
        builder: (context, state) {
          final existingHospital = state.extra as PartnerHospital?;
          return AdminHospitalFormScreen(existingHospital: existingHospital);
        },
      ),
    ],
  );
});
