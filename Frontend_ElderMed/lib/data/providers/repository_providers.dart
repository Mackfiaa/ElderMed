import 'package:http/http.dart' as http;

import '../remote/api_client.dart';
import '../remote/auth.dart';
import '../remote/catalog.dart';
import '../remote/monitoring.dart';
import '../remote/admin.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/repositories.dart';
import '../mock/mock_ai_scan_repository.dart';
import '../mock/mock_audit_log_repository.dart';
import '../mock/mock_auth_repository.dart';
import '../mock/mock_drug_repository.dart';
import '../mock/mock_hospital_repository.dart';
import '../mock/mock_interaction_repository.dart';
import '../mock/mock_notification_repository.dart';
import '../mock/mock_patient_link_repository.dart';
import '../mock/mock_schedule_repository.dart';

final offlineDemoProvider = Provider<bool>(
  (ref) => const bool.fromEnvironment('ELDERMED_OFFLINE_DEMO'),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final transport = http.Client();
  ref.onDispose(transport.close);
  return ApiClient(
    transport,
    apiBase: const String.fromEnvironment('ELDERMED_API_URL'),
    authBase: const String.fromEnvironment('ELDERMED_SUPABASE_URL'),
    publicKey: const String.fromEnvironment(
      'ELDERMED_SUPABASE_PUBLISHABLE_KEY',
    ),
  );
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ref.watch(offlineDemoProvider)
      ? MockAuthRepository()
      : RemoteAuth(ref.watch(apiClientProvider)),
);

final patientLinkRepositoryProvider = Provider<PatientLinkRepository>(
  (ref) => ref.watch(offlineDemoProvider)
      ? MockPatientLinkRepository()
      : RemoteLinks(ref.watch(apiClientProvider)),
);

final partnerHospitalRepositoryProvider = Provider<PartnerHospitalRepository>(
  (ref) => ref.watch(offlineDemoProvider)
      ? MockHospitalRepository()
      : RemoteHospitals(ref.watch(apiClientProvider)),
);

final drugRepositoryProvider = Provider<DrugRepository>(
  (ref) => ref.watch(offlineDemoProvider)
      ? MockDrugRepository()
      : RemoteDrugs(ref.watch(apiClientProvider)),
);

final interactionRepositoryProvider = Provider<InteractionRepository>(
  (ref) => ref.watch(offlineDemoProvider)
      ? MockInteractionRepository()
      : RemoteInteractions(ref.watch(apiClientProvider)),
);

final scanRepositoryProvider = Provider<ScanRepository>(
  (ref) => ref.watch(offlineDemoProvider)
      ? MockAiScanRepository()
      : RemoteScans(ref.watch(apiClientProvider)),
);

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ref.watch(offlineDemoProvider)
      ? MockScheduleRepository()
      : RemoteSchedules(ref.watch(apiClientProvider)),
);

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => ref.watch(offlineDemoProvider)
      ? MockNotificationRepository()
      : RemoteNotifications(ref.watch(apiClientProvider)),
);

final auditLogRepositoryProvider = Provider<AuditLogRepository>(
  (ref) => ref.watch(offlineDemoProvider)
      ? MockAuditLogRepository()
      : RemoteAudit(ref.watch(apiClientProvider)),
);
