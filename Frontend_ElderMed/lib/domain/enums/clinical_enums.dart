// Domain enums aligned 100% with Supabase PostgreSQL schema & FastAPI API v1.

enum ConsentStatus {
  pending('PENDING', 'Menunggu Persetujuan'),
  active('ACTIVE', 'Aktif Terhubung'),
  rejected('REJECTED', 'Ditolak'),
  revoked('REVOKED', 'Dicabut');

  const ConsentStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static ConsentStatus fromApiValue(String value) {
    return switch (value.toUpperCase()) {
      'ACTIVE' => ConsentStatus.active,
      'REJECTED' => ConsentStatus.rejected,
      'REVOKED' => ConsentStatus.revoked,
      _ => ConsentStatus.pending,
    };
  }
}

enum DoctorVerificationStatus {
  pending('PENDING', 'Menunggu Verifikasi STR/SIP'),
  verified('VERIFIED', 'Terverifikasi'),
  rejected('REJECTED', 'Verifikasi Ditolak');

  const DoctorVerificationStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static DoctorVerificationStatus fromApiValue(String value) {
    return switch (value.toUpperCase()) {
      'VERIFIED' => DoctorVerificationStatus.verified,
      'REJECTED' => DoctorVerificationStatus.rejected,
      _ => DoctorVerificationStatus.pending,
    };
  }
}

/// F2 Interaction Check & Master Rules severity.
/// Note PRD rule: `SAFE` means "tidak ditemukan interaksi pada aturan yang tersedia",
/// NOT an absolute clinical guarantee. `UNKNOWN` is explicitly distinct from `SAFE`.
enum InteractionSeverity {
  safe(
    'SAFE',
    'Tidak Ditemukan Interaksi',
    'Tidak ditemukan interaksi pada aturan yang tersedia (bukan jaminan aman klinis).',
  ),
  caution(
    'CAUTION',
    'Perlu Perhatian',
    'Terdapat potensi interaksi ringan–sedang. Konsultasikan dengan dokter atau apoteker.',
  ),
  dangerous(
    'DANGEROUS',
    'Interaksi Berbahaya',
    'Terdeteksi interaksi berat. Hindari konsumsi bersamaan dan segera hubungi dokter.',
  ),
  unknown(
    'UNKNOWN',
    'Data Belum Tersedia',
    'Belum tersedia data interaksi yang cukup pada basis data aturan saat ini.',
  );

  const InteractionSeverity(this.apiValue, this.label, this.clinicalNote);
  final String apiValue;
  final String label;
  final String clinicalNote;

  static InteractionSeverity fromApiValue(String value) {
    return switch (value.toUpperCase()) {
      'SAFE' => InteractionSeverity.safe,
      'CAUTION' => InteractionSeverity.caution,
      'DANGEROUS' => InteractionSeverity.dangerous,
      _ => InteractionSeverity.unknown,
    };
  }
}

/// F1 Scan recognition lifecycle (1 package per session).
enum ScanStatus {
  pendingConfirmation('PENDING_CONFIRMATION', 'Perlu Konfirmasi Obat'),
  confirmed('CONFIRMED', 'Terkonfirmasi'),
  retakeRequired('RETAKE_REQUIRED', 'Ambil Ulang Foto'),
  fallbackCatalog('FALLBACK_CATALOG', 'Pilih dari Katalog');

  const ScanStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static ScanStatus fromApiValue(String value) {
    return switch (value.toUpperCase()) {
      'CONFIRMED' => ScanStatus.confirmed,
      'RETAKE_REQUIRED' => ScanStatus.retakeRequired,
      'FALLBACK_CATALOG' => ScanStatus.fallbackCatalog,
      _ => ScanStatus.pendingConfirmation,
    };
  }
}

/// F4/F5 Schedule source separation: Doctor schedules are read-only for elderly & family.
enum ScheduleSource {
  doctor('DOCTOR', 'Resep Dokter'),
  manual('MANUAL', 'Jadwal Mandiri');

  const ScheduleSource(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static ScheduleSource fromApiValue(String value) {
    return switch (value.toUpperCase()) {
      'DOCTOR' => ScheduleSource.doctor,
      _ => ScheduleSource.manual,
    };
  }
}

enum MealRule {
  beforeMeal('BEFORE_MEAL', 'Sebelum Makan'),
  afterMeal('AFTER_MEAL', 'Sesudah Makan'),
  withMeal('WITH_MEAL', 'Saat Makan'),
  anytime('ANYTIME', 'Bebas / Kapan Saja');

  const MealRule(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static MealRule fromApiValue(String value) {
    return switch (value.toUpperCase()) {
      'BEFORE_MEAL' => MealRule.beforeMeal,
      'AFTER_MEAL' => MealRule.afterMeal,
      'WITH_MEAL' => MealRule.withMeal,
      _ => MealRule.anytime,
    };
  }
}

/// F7/F8 Dose occurrence status.
/// Strictly NO "late" status per PRD: confirmed within 15 minutes => ON_TIME, else MISSED.
enum DoseStatus {
  upcoming('UPCOMING', 'Akan Datang'),
  due('DUE', 'Waktunya Minum'),
  onTime('ON_TIME', 'Tepat Waktu'),
  missed('MISSED', 'Terlewat');

  const DoseStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static DoseStatus fromApiValue(String value) {
    return switch (value.toUpperCase()) {
      'DUE' => DoseStatus.due,
      'ON_TIME' => DoseStatus.onTime,
      'MISSED' => DoseStatus.missed,
      _ => DoseStatus.upcoming,
    };
  }
}

enum NotificationType {
  doseReminder('DOSE_REMINDER', 'Pengingat Obat'),
  doseTaken('DOSE_TAKEN', 'Obat Diminum'),
  doseMissed('DOSE_MISSED', 'Dosis Terlewat'),
  dangerousInteraction('DANGEROUS_INTERACTION', 'Peringatan Interaksi Berat'),
  linkRequest('LINK_REQUEST', 'Permintaan Tautan Akun'),
  linkApproved('LINK_APPROVED', 'Tautan Akun Disetujui'),
  prescriptionUpdated('PRESCRIPTION_UPDATED', 'Pembaruan Resep Dokter'),
  system('SYSTEM', 'Informasi Sistem');

  const NotificationType(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static NotificationType fromApiValue(String value) {
    return switch (value.toUpperCase()) {
      'DOSE_REMINDER' => NotificationType.doseReminder,
      'DOSE_TAKEN' => NotificationType.doseTaken,
      'DOSE_MISSED' => NotificationType.doseMissed,
      'DANGEROUS_INTERACTION' => NotificationType.dangerousInteraction,
      'LINK_REQUEST' => NotificationType.linkRequest,
      'LINK_APPROVED' => NotificationType.linkApproved,
      'PRESCRIPTION_UPDATED' => NotificationType.prescriptionUpdated,
      _ => NotificationType.system,
    };
  }
}

enum DeliveryStatus {
  queued('QUEUED', 'Dalam Antrean'),
  sent('SENT', 'Terkirim'),
  delivered('DELIVERED', 'Diterima'),
  failed('FAILED', 'Gagal Terkirim');

  const DeliveryStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static DeliveryStatus fromApiValue(String value) {
    return switch (value.toUpperCase()) {
      'SENT' => DeliveryStatus.sent,
      'DELIVERED' => DeliveryStatus.delivered,
      'FAILED' => DeliveryStatus.failed,
      _ => DeliveryStatus.queued,
    };
  }
}
