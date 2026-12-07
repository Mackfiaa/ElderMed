import 'package:eldermed/app.dart';
import 'package:eldermed/data/mock/mock_seed_data.dart';
import 'package:eldermed/domain/enums/clinical_enums.dart';
import 'package:eldermed/domain/models/models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eldermed/data/providers/repository_providers.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  void setMobileViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('Domain Models FastAPI/Supabase JSON Contract', () {
    test('all 12 core models round-trip cleanly via toJson/fromJson', () {
      final doctorSeed = MockSeedData.users.firstWhere(
        (u) => u.id == 'usr-doctor-01',
      );
      final user = UserProfile.fromJson(doctorSeed.toJson());
      expect(user.id, 'usr-doctor-01');
      expect(user.doctorCredential?.strNumber, 'STR-3111100422019845');

      final link = PatientLink.fromJson(MockSeedData.patientLinks.first.toJson());
      expect(link.consentStatus, ConsentStatus.active);

      final token = LinkToken.fromJson(MockSeedData.initialLinkToken.toJson());
      expect(token.isSingleUse, isTrue);
      expect(token.formattedDisplayCode, '894-201');

      final hospital = PartnerHospital.fromJson(
        MockSeedData.partnerHospitals.first.toJson(),
      );
      expect(hospital.isVerifiedPartner, isTrue);
      expect(hospital.specialties, isNotEmpty);

      final drug = Drug.fromJson(MockSeedData.drugs.first.toJson());
      expect(drug.genericName, 'Amlodipine Besylate');

      final rule = DrugInteractionRule.fromJson(
        MockSeedData.interactionRules.first.toJson(),
      );
      expect(rule.severity, InteractionSeverity.dangerous);

      final scan = ScanRecognizeResponse.fromJson(
        ScanRecognizeResponse(
          scanId: 'scan-1',
          ocrText: 'NORVASK 5 MG',
          candidates: const [
            ScanCandidate(
              drugId: 'drug-amlo-5',
              genericName: 'Amlodipine Besylate',
              brand: 'Norvask',
              strength: '5 mg',
              confidence: 0.94,
            ),
          ],
          confidence: 0.94,
          needsConfirmation: true,
          status: ScanStatus.pendingConfirmation,
          packageCountDetected: 1,
          createdAt: DateTime(2026, 11, 22, 10, 0),
        ).toJson(),
      );
      expect(scan.packageCountDetected, 1);
      expect(scan.exceedsSinglePackageLimit, isFalse);

      final interaction = InteractionCheckResponse.fromJson(
        InteractionCheckResponse(
          patientId: 'usr-elderly-01',
          medicineIds: const ['drug-asp-80', 'drug-warf-2'],
          status: InteractionSeverity.dangerous,
          summaryMessage: InteractionSeverity.dangerous.clinicalNote,
          rules: [MockSeedData.interactionRules.first],
          references: const ['BPOM RI'],
          doctorAlertTriggered: true,
          checkedAt: DateTime(2026, 11, 22, 10, 5),
        ).toJson(),
      );
      expect(interaction.doctorAlertTriggered, isTrue);

      final schedule = Schedule.fromJson(MockSeedData.schedules.first.toJson());
      expect(schedule.isReadOnlyForPatient, isTrue);

      final occurrence = DoseOccurrence.fromJson(
        MockSeedData.buildTodayOccurrences().first.toJson(),
      );
      expect(occurrence.status, DoseStatus.onTime);

      final notif = NotificationItem.fromJson(
        MockSeedData.notifications.first.toJson(),
      );
      expect(notif.deliveryStatus, DeliveryStatus.delivered);

      final audit = AuditLog.fromJson(MockSeedData.auditLogs.first.toJson());
      expect(audit.action, 'VERIFY_DOCTOR');
    });
  });

  group('Stage 1 Auth & Compliance UI Flow', () {
    testWidgets('Login -> Mandatory T&C Consent Gate -> Register (Dokter fields)',
        (tester) async {
      setMobileViewport(tester);

      await tester.pumpWidget(ProviderScope(overrides:[offlineDemoProvider.overrideWithValue(true)], child: const ElderMedApp()));
      await tester.pumpAndSettle();

      expect(find.text('ElderMed'), findsOneWidget);
      expect(find.text('Demo Login Cepat'), findsOneWidget);
      expect(find.text('Scan 1 Kemasan'), findsNothing);
      expect(find.text('Suara TTS'), findsNothing);
      expect(find.text('Pengingat 15 Menit'), findsNothing);

      final registerBtn = find.text('Daftar Akun Baru');
      await tester.ensureVisible(registerBtn);
      await tester.tap(registerBtn);
      await tester.pumpAndSettle();

      expect(find.text('Syarat, Privasi & Medis'), findsOneWidget);
      final proceedButton = find.widgetWithText(
        ElevatedButton,
        'Setuju & Lanjut ke Pendaftaran',
      );
      expect(tester.widget<ElevatedButton>(proceedButton).onPressed, isNull);

      final consent1 =
          find.text('Setuju Kebijakan Privasi & Data Kesehatan (UU PDP)');
      await tester.ensureVisible(consent1);
      await tester.tap(consent1);
      await tester.pumpAndSettle();

      final consent2 =
          find.text('Memahami Medical Disclaimer & Syarat Ketentuan');
      await tester.ensureVisible(consent2);
      await tester.tap(consent2);
      await tester.pumpAndSettle();

      expect(tester.widget<ElevatedButton>(proceedButton).onPressed, isNotNull);
      await tester.tap(proceedButton);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dokter'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Nomor STR (Surat Tanda Registrasi)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Nomor SIP (Surat Izin Praktik)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Nama Rumah Sakit / Faskes Praktik'),
        findsOneWidget,
      );
    });
  });

  group('Stage 2 Role Orang Tua Features', () {
    testWidgets(
      'Beranda Orang Tua: Single-use Code & QR expire/regenerate, Active schedules & Empty State RS Mitra',
      (tester) async {
        setMobileViewport(tester);

        await tester.pumpWidget(ProviderScope(overrides:[offlineDemoProvider.overrideWithValue(true)], child: const ElderMedApp()));
        await tester.pumpAndSettle();

        final elderlyCard = find.text('Ibu Sari Wijaya');
        await tester.ensureVisible(elderlyCard);
        await tester.tap(elderlyCard);
        await tester.pumpAndSettle();

        expect(find.text('Profil Orang Tua'), findsOneWidget);
        expect(find.text('894-201'), findsOneWidget);
        expect(find.textContaining('Resep Dokter'), findsWidgets);
        expect(find.text('Pagi'), findsOneWidget);
        expect(find.text('Siang'), findsOneWidget);
        expect(find.text('Malam'), findsOneWidget);
        expect(find.textContaining('Pengingat 15 menit'), findsWidgets);
        expect(find.widgetWithText(ElevatedButton, 'Sudah Diminum'), findsWidgets);
        expect(find.byKey(const Key('elderly_menu_schedule')), findsOneWidget);
        expect(find.text('Jadwal Obat'), findsOneWidget);
        expect(find.text('Jadwal Mandiri'), findsNothing);
        expect(find.text('Tambah Jadwal Mandiri'), findsNothing);
        expect(find.byType(FloatingActionButton), findsNothing);

        await tester.tap(find.byKey(const Key('elderly_menu_schedule')));
        await tester.pumpAndSettle();
        expect(find.text('Jadwal Minum Obat'), findsOneWidget);
        expect(find.text('Pagi'), findsOneWidget);
        expect(find.text('Siang'), findsOneWidget);
        expect(find.text('Malam'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsNothing);

        final confirmScheduleBtn =
            find.widgetWithText(ElevatedButton, 'Sudah Diminum').first;
        await tester.ensureVisible(confirmScheduleBtn);
        await tester.tap(confirmScheduleBtn);
        await tester.pumpAndSettle();
        expect(find.text('Sudah Diminum'), findsWidgets);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        final qrButton = find.byKey(const Key('show_qr_button'));
        await tester.ensureVisible(qrButton);
        await tester.tap(qrButton);
        await tester.pumpAndSettle();

        expect(find.text('Tunjukkan QR ke Anak atau Dokter'), findsOneWidget);
        await tester.tap(find.byKey(const Key('simulate_token_used_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('generate_new_token_button')), findsOneWidget);
        await tester.tap(find.byKey(const Key('generate_new_token_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('show_qr_button')), findsOneWidget);

        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        final emptyPreviewBtn =
            find.byKey(const Key('toggle_empty_state_preview'));
        await tester.ensureVisible(emptyPreviewBtn);
        await tester.tap(emptyPreviewBtn);
        await tester.pumpAndSettle();

        expect(find.text('Rekomendasi Rumah Sakit Mitra'), findsOneWidget);
        expect(
          find.text('RSUP Nasional Dr. Cipto Mangunkusumo (RSCM)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Single-Pack Scan: Flash toggle, Blurry dialog, Ambiguous sheet -> DANGEROUS Interaction Result',
      (tester) async {
        setMobileViewport(tester);

        await tester.pumpWidget(ProviderScope(overrides:[offlineDemoProvider.overrideWithValue(true)], child: const ElderMedApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Ibu Sari Wijaya'));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.qr_code_scanner_outlined));
        await tester.pumpAndSettle();

        expect(find.text('Scan Kemasan Obat'), findsOneWidget);
        expect(find.byKey(const Key('scan_gallery_button')), findsOneWidget);
        expect(find.byKey(const Key('scan_shutter_button')), findsOneWidget);
        expect(find.byKey(const Key('scan_flash_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('scan_flash_button')));
        await tester.pumpAndSettle();
        expect(find.text('Flash Nyala'), findsOneWidget);

        await tester.tap(find.byKey(const Key('scan_debug_scenario_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Foto Buram / Gagal Baca'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('scan_shutter_button')));
        await tester.pumpAndSettle();

        expect(find.text('Foto Kurang Jelas'), findsOneWidget);
        await tester.tap(find.text('Ambil Ulang Foto'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('scan_debug_scenario_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confidence Rendah / Ambigu'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('scan_shutter_button')));
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi Obat'), findsOneWidget);
        await tester.tap(find.text('Abbotic XL 500 mg'));
        await tester.pumpAndSettle();

        expect(find.text('Peringatan Interaksi Berbahaya'), findsOneWidget);
        expect(
          find.text('Peringatan tercatat di kotak masuk dokter tertaut'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('drug_result_tts_button')), findsOneWidget);
      },
    );

    testWidgets(
      '15-Min Alarm Reminder (ON TIME & MISSED), Riwayat Calendar, and Complete Notifications Center',
      (tester) async {
        setMobileViewport(tester);

        await tester.pumpWidget(ProviderScope(overrides:[offlineDemoProvider.overrideWithValue(true)], child: const ElderMedApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Ibu Sari Wijaya'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('elderly_notification_bell')));
        await tester.pumpAndSettle();
        expect(find.text('Pusat Notifikasi'), findsOneWidget);

        await tester.tap(find.text('Koneksi Akun'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Akun Keluarga Terhubung'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('mark_all_read_button')));
        await tester.pumpAndSettle();
        expect(find.text('Semua notifikasi sudah dibaca'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.alarm_outlined));
        await tester.pumpAndSettle();

        final confirmTakenBtn =
            find.byKey(const Key('confirm_dose_taken_button'));
        await tester.ensureVisible(confirmTakenBtn);
        await tester.tap(confirmTakenBtn);
        await tester.pumpAndSettle();
        expect(find.text('Tercatat ON TIME'), findsOneWidget);

        final newAlarmBtn =
            find.byKey(const Key('trigger_new_demo_alarm_button'));
        await tester.ensureVisible(newAlarmBtn);
        await tester.tap(newAlarmBtn);
        await tester.pumpAndSettle();

        final missedBtn =
            find.byKey(const Key('simulate_timeout_missed_button'));
        await tester.ensureVisible(missedBtn);
        await tester.tap(missedBtn);
        await tester.pumpAndSettle();
        expect(find.text('TERLEWAT'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.history_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Riwayat Minum Obat'), findsOneWidget);

        await tester.tap(find.byKey(const Key('toggle_calendar_view_button')));
        await tester.pumpAndSettle();
        expect(find.text('Harian'), findsOneWidget);
      },
    );
  });

  group('Stage 3 Role Anak & Role Dokter Features', () {
    testWidgets(
      'Role Anak: Single-use 6-digit link (rejects reuse!), Reusable Scan, History & Silent Reminder Notifications',
      (tester) async {
        setMobileViewport(tester);

        await tester.pumpWidget(ProviderScope(overrides:[offlineDemoProvider.overrideWithValue(true)], child: const ElderMedApp()));
        await tester.pumpAndSettle();

        final familyCard = find.text('Raka Pratama');
        await tester.ensureVisible(familyCard);
        await tester.tap(familyCard);
        await tester.pumpAndSettle();

        expect(find.text('Halo, Raka Pratama'), findsOneWidget);
        expect(find.byKey(const Key('family_menu_schedule')), findsOneWidget);
        expect(find.text('Sudah Diminum'), findsWidgets);
        expect(find.text('Belum Diminum'), findsWidgets);
        expect(find.text('Tambah Jadwal Mandiri Orang Tua'), findsNothing);
        expect(find.byType(FloatingActionButton), findsNothing);

        await tester.tap(find.byKey(const Key('family_menu_schedule')));
        await tester.pumpAndSettle();
        expect(find.text('Jadwal Obat Orang Tua'), findsOneWidget);
        expect(find.text('Pagi'), findsOneWidget);
        expect(find.text('Siang'), findsOneWidget);
        expect(find.text('Malam'), findsOneWidget);
        expect(find.text('Sudah Diminum'), findsWidgets);
        expect(find.text('Belum Diminum'), findsWidgets);
        expect(find.byType(FloatingActionButton), findsNothing);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('link_code_input_field')),
          '512604',
        );
        await tester.tap(find.byKey(const Key('submit_link_code_button')));
        await tester.pumpAndSettle();

        expect(find.text('Ibu Ratna Dewi'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('link_code_input_field')),
          '512604',
        );
        await tester.tap(find.byKey(const Key('submit_link_code_button')));
        await tester.pumpAndSettle();

        expect(find.textContaining('hangus'), findsWidgets);

        await tester.tap(find.byIcon(Icons.qr_code_scanner_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Scan Kemasan Obat'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.history_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Riwayat Minum Obat Orang Tua'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.notifications_outlined).last);
        await tester.pumpAndSettle();
        expect(
          find.text('Notifikasi Pengingat Sekali • Tidak Berisik'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Role Dokter: QR Single-Use Link, Prescription Authoring, History, fl_chart Stats (+ Empty State) & Doctor Notifications',
      (tester) async {
        setMobileViewport(tester);

        await tester.pumpWidget(ProviderScope(overrides:[offlineDemoProvider.overrideWithValue(true)], child: const ElderMedApp()));
        await tester.pumpAndSettle();

        final docCard = find.text('dr. Hendra, Sp.PD');
        await tester.ensureVisible(docCard);
        await tester.tap(docCard);
        await tester.pumpAndSettle();

        expect(find.text('dr. Hendra Wijaya, Sp.PD'), findsOneWidget);
        expect(
          find.text('Alert Interaksi DANGEROUS • Ketuk untuk tinjau'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('open_qr_link_scanner_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('simulate_scan_qr_ratna')));
        await tester.pumpAndSettle();
        expect(find.text('Ibu Ratna Dewi'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.edit_calendar_outlined));
        await tester.pumpAndSettle();
        final saveRxBtn = find.byKey(const Key('save_doctor_prescription_btn'));
        await tester.ensureVisible(saveRxBtn);
        await tester.tap(saveRxBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.bar_chart_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ibu Sari Wijaya'));
        await tester.pumpAndSettle();
        expect(find.text('Tingkat Kepatuhan'), findsOneWidget);
        expect(find.text('Grafik Perbandingan Mingguan'), findsOneWidget);

        await tester.tap(find.byKey(const Key('stats_empty_preview_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Belum Ada Data Kepatuhan'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.people_outline_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('doctor_notification_bell')));
        await tester.pumpAndSettle();

        expect(
          find.text('Ringkasan Pasien Kepatuhan Rendah (< 75%)'),
          findsOneWidget,
        );
      },
    );
  });

  group('Stage 4 Role Admin Full CRUD & Cross-Role Sync', () {
    testWidgets(
      'Admin Dashboard, User CRUD, Doctor STR/SIP Approve & Code/QR Token History Tracking',
      (tester) async {
        setMobileViewport(tester);

        await tester.pumpWidget(ProviderScope(overrides:[offlineDemoProvider.overrideWithValue(true)], child: const ElderMedApp()));
        await tester.pumpAndSettle();

        final adminCard = find.text('Admin Klinis');
        await tester.ensureVisible(adminCard);
        await tester.tap(adminCard);
        await tester.pumpAndSettle();

        expect(find.text('Pusat Kontrol ElderMed'), findsOneWidget);
        expect(find.text('Menu Pengelolaan Sistem'), findsOneWidget);
        expect(
          find.textContaining('Dokter Menunggu Verifikasi STR/SIP'),
          findsOneWidget,
        );

        // Open Users Tab -> Filter Dokter -> Verify Pending Doctor STR/SIP
        await tester.tap(find.byIcon(Icons.people_outline_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Kelola Pengguna'), findsOneWidget);

        await tester.tap(find.text('Dokter'));
        await tester.pumpAndSettle();
        expect(find.text('dr. Nadia Kusuma, Sp.JP'), findsOneWidget);

        // Tap Detail & Kode for dr. Nadia (2nd card or search her first)
        await tester.enterText(
          find.byKey(const Key('admin_user_search_field')),
          'Nadia',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Detail & Kode'));
        await tester.pumpAndSettle();

        expect(find.text('Verifikasi Kredensial Dokter'), findsOneWidget);
        expect(find.text('STR-3171200525091122'), findsOneWidget);

        await tester.tap(find.byKey(const Key('admin_approve_doctor_button')));
        await tester.pumpAndSettle();
        expect(find.text('Terverifikasi'), findsOneWidget);

        // Go back, search Ibu Sari Wijaya -> verify Connected Accounts & Single-Use Code/QR History
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Semua'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('admin_user_search_field')),
          'Sari Wijaya',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Detail & Kode'));
        await tester.pumpAndSettle();

        expect(find.text('Akun Terhubung'), findsOneWidget);
        expect(
          find.text('Riwayat Kode 6 Digit & QR Sekali Pakai'),
          findsOneWidget,
        );
        expect(find.text('894-201'), findsOneWidget);
        expect(find.text('341-902'), findsOneWidget);
      },
    );

    testWidgets(
      'Admin Drug CRUD, Rule CRUD, Hospital CRUD (syncs live to Orang Tua Empty State!) & Audit Log',
      (tester) async {
        setMobileViewport(tester);

        await tester.pumpWidget(ProviderScope(overrides:[offlineDemoProvider.overrideWithValue(true)], child: const ElderMedApp()));
        await tester.pumpAndSettle();

        final adminCard = find.text('Admin Klinis');
        await tester.ensureVisible(adminCard);
        await tester.tap(adminCard);
        await tester.pumpAndSettle();

        // 1. Catalog -> Add Drug
        await tester.tap(find.byIcon(Icons.inventory_2_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('admin_add_drug_button')));
        await tester.pumpAndSettle();

        final drugFields = find.byType(TextFormField);
        await tester.enterText(drugFields.at(0), 'Candesartan Cilexetil');
        await tester.enterText(drugFields.at(1), 'Candefion');
        await tester.enterText(drugFields.at(3), '8 mg');
        await tester.enterText(drugFields.at(5), 'Candesartan Cilexetil 8 mg');
        await tester.enterText(
          drugFields.at(6),
          'Obat antihipertensi golongan ARB untuk lansia.',
        );
        final saveDrugBtn = find.byKey(const Key('admin_save_drug_button'));
        await tester.ensureVisible(saveDrugBtn);
        await tester.tap(saveDrugBtn);
        await tester.pumpAndSettle();

        expect(find.text('Candefion 8 mg'), findsOneWidget);

        // 2. Interaction Rules Sub-Tab -> Add Rule
        await tester.tap(find.byKey(const Key('admin_subtab_rules')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('admin_add_rule_button')));
        await tester.pumpAndSettle();

        final ruleFields = find.byType(TextFormField);
        await tester.enterText(
          ruleFields.at(0),
          'Pemantauan klinis tambahan diperlukan bila dikonsumsi bersamaan.',
        );
        final saveRuleBtn = find.byKey(const Key('admin_save_rule_button'));
        await tester.ensureVisible(saveRuleBtn);
        await tester.tap(saveRuleBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('Pemantauan klinis tambahan'), findsOneWidget);

        // 3. Partner Hospitals Sub-Tab -> Add Hospital (synced to Orang Tua Empty State!)
        await tester.tap(find.byKey(const Key('admin_subtab_hospitals')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('admin_add_hospital_button')));
        await tester.pumpAndSettle();

        final hospFields = find.byType(TextFormField);
        await tester.enterText(hospFields.at(0), 'RS Harapan Lansia Nusantara');
        await tester.enterText(hospFields.at(2), 'Jl. Kesehatan No. 99');
        await tester.enterText(hospFields.at(3), 'Jakarta Selatan');
        await tester.enterText(hospFields.at(4), '(021) 888-9900');

        final saveHospBtn = find.byKey(const Key('admin_save_hospital_button'));
        await tester.ensureVisible(saveHospBtn);
        await tester.tap(saveHospBtn);
        await tester.pumpAndSettle();
        expect(find.text('RS Harapan Lansia Nusantara'), findsOneWidget);

        // 4. Verify Audit Log captured CREATE_HOSPITAL, CREATE_DRUG, CREATE_INTERACTION_RULE
        await tester.tap(find.byIcon(Icons.fact_check_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('admin_section_audit_logs')));
        await tester.pumpAndSettle();

        expect(find.text('CREATE_HOSPITAL'), findsOneWidget);
        expect(find.text('CREATE_DRUG'), findsOneWidget);

        // 5. Logout Admin -> Demo Login Orang Tua -> Verify new RS Mitra appears in Empty State!
        await tester.tap(find.byIcon(Icons.dashboard_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('admin_account_menu')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Keluar dari Akun'));
        await tester.pumpAndSettle();

        final elderlyLoginCard = find.text('Ibu Sari Wijaya');
        await tester.ensureVisible(elderlyLoginCard);
        await tester.tap(elderlyLoginCard);
        await tester.pumpAndSettle();

        final emptyToggle =
            find.byKey(const Key('toggle_empty_state_preview'));
        await tester.ensureVisible(emptyToggle);
        await tester.tap(emptyToggle);
        await tester.pumpAndSettle();

        expect(find.text('RS Harapan Lansia Nusantara'), findsOneWidget);
      },
    );
  });
}
