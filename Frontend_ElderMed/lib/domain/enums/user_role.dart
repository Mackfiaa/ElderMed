/// User roles supported across ElderMed Auth, Supabase `profiles.role`,
/// and role-based GoRouter navigation.
enum UserRole {
  orangTua(
    apiValue: 'orang_tua',
    label: 'Orang Tua',
    shortLabel: 'Lansia',
    description: 'Scan obat, dengar informasi suara, dan terima pengingat minum obat.',
  ),
  anak(
    apiValue: 'anak',
    label: 'Anak / Keluarga',
    shortLabel: 'Anak',
    description: 'Hubungkan akun orang tua, pantau jadwal, riwayat, dan notifikasi dosis.',
  ),
  dokter(
    apiValue: 'dokter',
    label: 'Dokter',
    shortLabel: 'Dokter',
    description: 'Kelola resep jadwal pasien tertaut, pantau kepatuhan, dan alert interaksi.',
  ),
  admin(
    apiValue: 'admin',
    label: 'Admin',
    shortLabel: 'Admin',
    description: 'Kelola katalog obat, aturan interaksi, verifikasi pengguna, dan audit log.',
  );

  const UserRole({
    required this.apiValue,
    required this.label,
    required this.shortLabel,
    required this.description,
  });

  final String apiValue;
  final String label;
  final String shortLabel;
  final String description;

  /// Self-registration is available for 3 roles (Admin is provisioned server-side).
  static const List<UserRole> registrableRoles = [
    UserRole.orangTua,
    UserRole.anak,
    UserRole.dokter,
  ];

  static UserRole fromApiValue(String value) {
    final normalized = value.trim().toLowerCase();
    return switch (normalized) {
      'orang_tua' || 'orangtua' || 'elderly' || 'patient' => UserRole.orangTua,
      'anak' || 'family' || 'caregiver' => UserRole.anak,
      'dokter' || 'doctor' => UserRole.dokter,
      'admin' => UserRole.admin,
      _ => UserRole.orangTua,
    };
  }
}
