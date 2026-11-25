import 'dart:convert';
import 'dart:io';

import 'package:eldermed/app.dart';
import 'package:eldermed/data/providers/repository_providers.dart';
import 'package:eldermed/data/remote/api_client.dart';
import 'package:eldermed/domain/enums/clinical_enums.dart';
import 'package:eldermed/domain/models/models.dart';
import 'package:eldermed/features/auth/presentation/providers/auth_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:eldermed/features/elderly/presentation/providers/elderly_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class LocalNetworkBinding extends LiveTestWidgetsFlutterBinding {
  @override
  bool get overrideHttpClient => false;
}

void main() {
  final input = Platform.environment['ELDERMED_FLUTTER_FIXTURE'];
  if (input == null) {
    test(
      'Flutter + FastAPI + GoTrue',
      () {},
      skip: 'Run tests/test_flutter_local.py with the local stack.',
    );
    return;
  }
  LocalNetworkBinding();
  final fixture = jsonDecode(input) as Map<String, dynamic>;
  final users = fixture['users'];
  Future<ProviderContainer> login(String role) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(offlineDemoProvider), isFalse);
    final account = users[role];
    final ok = await c
        .read(authControllerProvider.notifier)
        .login(identifier: account['email'], password: account['password']);
    expect(ok, isTrue, reason: c.read(authControllerProvider).errorMessage);
    expect(c.read(authControllerProvider).user?.id, account['id']);
    return c;
  }

  test(
    'Four roles share persisted catalog, scan, links, schedules and inbox',
    () async {
      final patient = await login('orang_tua'),
          admin = await login('admin'),
          family = await login('anak'),
          doctor = await login('dokter');
      final String pid = users['orang_tua']['id'],
          fid = users['anak']['id'],
          product = fixture['product'];
      // A real refresh token with an expiring local deadline exercises concurrent reads.
      final api = patient.read(apiClientProvider);
      final session = await api.auth(
        'token',
        {
          'email': users['orang_tua']['email'],
          'password': users['orang_tua']['password'],
        },
        query: {'grant_type': 'password'},
      );
      api.install({...session, 'expires_in': 1});
      final profiles = await Future.wait([
        patient.read(authRepositoryProvider).getCurrentUser(),
        patient.read(authRepositoryProvider).getCurrentUser(),
      ]);
      expect(profiles.map((p) => p?.id), [pid, pid]);
      final drugs = admin.read(drugRepositoryProvider);
      final drug = await drugs.createDrug(
        Drug(
          id: '',
          genericName: 'Fixture',
          brand: 'DEMOTEST',
          strength: '25 mg',
          form: 'TEST',
          activeIngredients: const ['TEST'],
          description: 'TEST ONLY',
          source: fixture['source'],
          verifiedAt: DateTime.now(),
        ),
      );
      final updated = await drugs.updateDrug(
        drug.copyWith(description: 'TEST ONLY updated'),
      );
      expect(
        (await patient.read(drugRepositoryProvider).getDrugById(drug.id))
            ?.description,
        updated.description,
      );
      expect(
        (await drugs.getDrugs(query: 'DEMOTEST')).map((d) => d.id),
        contains(drug.id),
      );
      final hospitals = admin.read(partnerHospitalRepositoryProvider);
      final hospital = await hospitals.createHospital(
        PartnerHospital(
          id: '',
          name: fixture['source'],
          type: 'TEST',
          address: 'TEST',
          city: 'TEST',
          phone: 'TEST',
        ),
      );
      expect(
        (await patient
                .read(partnerHospitalRepositoryProvider)
                .getHospitalById(hospital.id))
            ?.name,
        fixture['source'],
      );
      await hospitals.deleteHospital(hospital.id);
      final rules = admin.read(interactionRepositoryProvider);
      final rule = await rules.createRule(
        DrugInteractionRule(
          id: '',
          drugAId: drug.id,
          drugBId: product,
          severity: InteractionSeverity.caution,
          rationale: 'TEST ONLY',
          source: fixture['source'],
          reviewedAt: DateTime.now(),
        ),
      );
      final interaction = await patient
          .read(interactionRepositoryProvider)
          .checkInteractions(patientId: pid, medicineIds: [drug.id, product]);
      expect(interaction.status, InteractionSeverity.caution);
      final scans = patient.read(scanRepositoryProvider);
      final scan = await scans.recognizeSinglePackage(
        imagePath: fixture['photo'],
        patientId: pid,
      );
      expect(scan.candidates.map((c) => c.drugId), contains(drug.id));
      expect(
        (await scans.confirmScan(
          scanId: scan.scanId,
          drugId: drug.id,
          strength: drug.strength,
          patientId: pid,
        )).status,
        ScanStatus.confirmed,
      );

      final links = patient.read(patientLinkRepositoryProvider);
      final token = await links.generateSingleUseToken(pid);
      final link = await family
          .read(patientLinkRepositoryProvider)
          .linkByToken(
            linkedUserId: fid,
            codeOrQrPayload: token.qrPayload!,
            relation: 'TEST',
          );
      expect(link.consentStatus, ConsentStatus.pending);
      final familySchedules = family.read(scheduleRepositoryProvider);
      final forbidden = throwsA(
        isA<ApiException>().having((e) => e.status, 'status', 403),
      );
      await expectLater(familySchedules.getSchedules(pid), forbidden);
      final active = await links.updateConsentStatus(
        linkId: link.id,
        status: ConsentStatus.active,
        canScan: true,
        canManageSchedules: true,
      );
      expect(active.canManageSchedules, isTrue);
      final template = Schedule(
        id: '',
        patientId: pid,
        drugId: product,
        source: ScheduleSource.manual,
        dose: 'TEST',
        mealRule: MealRule.anytime,
        startDate: DateTime.now().add(const Duration(days: 1)),
        times: const [ScheduleTime(id: '', scheduleId: '', localTime: '10:00')],
      );
      final manual = await familySchedules.createSchedule(template);
      final schedules = patient.read(scheduleRepositoryProvider);
      expect(
        (await schedules.getSchedules(pid)).map((s) => s.id),
        contains(manual.id),
      );
      await familySchedules.updateSchedule(manual.copyWith(notes: 'TEST'));
      final prescriptions = doctor.read(scheduleRepositoryProvider);
      final rx = await prescriptions.createSchedule(
        template.copyWith(source: ScheduleSource.doctor),
      );
      expect(rx.prescriptionId, isNotNull);
      final now = DateTime.now();
      final dose = (await schedules.getDoseOccurrences(
        patientId: pid,
        startDate: now.subtract(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1)),
      )).firstWhere((d) => d.status == DoseStatus.due);
      Future<DoseOccurrence> taken() => schedules.markDoseTaken(
        occurrenceId: dose.id,
        idempotencyKey: dose.uniqueKey,
        timestamp: now,
      );
      final confirmed = await taken();
      expect(confirmed.status, DoseStatus.onTime);
      expect((await taken()).takenAt, confirmed.takenAt);
      expect(
        (await schedules.getAdherenceHistory(
          patientId: pid,
          range: 'daily',
        )).map((d) => d.id),
        contains(dose.id),
      );
      expect(
        (await schedules.getAdherenceStats(
          patientId: pid,
          range: 'daily',
        )).numerator,
        greaterThan(0),
      );
      final inbox = family.read(notificationRepositoryProvider);
      final notice = (await inbox.getNotifications(fid)).firstWhere(
        (n) =>
            n.occurrenceId == dose.id && n.type == NotificationType.doseTaken,
      );
      await inbox.markAsRead(notice.id);
      await inbox.markAllAsRead(fid);
      expect(
        (await inbox.getNotifications(fid))
            .firstWhere((n) => n.id == notice.id)
            .isRead,
        isTrue,
      );
      await schedules.deleteManualSchedule(manual.id);
      await prescriptions.deleteDoctorSchedule(rx.id);
      await links.updateConsentStatus(
        linkId: link.id,
        status: ConsentStatus.revoked,
      );
      await expectLater(familySchedules.getSchedules(pid), forbidden);
      expect(
        (await admin.read(authRepositoryProvider).listAllUsers()).map(
          (u) => u.id,
        ),
        contains(pid),
      );
      expect(
        await admin.read(auditLogRepositoryProvider).getAuditLogs(),
        isNotEmpty,
      );
      await rules.deleteRule(rule.id);
      await drugs.deleteDrug(drug.id);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  testWidgets('Patient home opens with real authentication and providers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final patient = ProviderContainer();
    addTearDown(patient.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: patient, child: const ElderMedApp()),
    );
    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), users['orang_tua']['email']);
    await tester.enterText(fields.at(1), users['orang_tua']['password']);
    final submit = find.text('Masuk');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    for (
      var i = 0;
      i < 100 &&
          find.byKey(const Key('elderly_account_menu')).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      patient.read(authControllerProvider).user?.id,
      users['orang_tua']['id'],
    );
    expect(find.byKey(const Key('elderly_account_menu')), findsOneWidget);
    for (
      var i = 0;
      i < 100 && patient.read(elderlyControllerProvider).isLoading;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(patient.read(elderlyControllerProvider).schedules, isNotEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
