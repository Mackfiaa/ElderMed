/// Form validators with clear, elderly-friendly Bahasa Indonesia messages.
abstract final class AppValidators {
  static String? requiredField(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel wajib diisi.';
    }
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Alamat email wajib diisi.';
    }
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(trimmed)) {
      return 'Format email tidak valid (contoh: nama@email.com).';
    }
    return null;
  }

  static String? emailOrPhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Masukkan email atau nomor HP Anda.';
    }
    if (trimmed.contains('@')) {
      return email(trimmed);
    }
    return indonesianPhone(trimmed);
  }

  static String? indonesianPhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) {
      return 'Nomor HP / WhatsApp wajib diisi.';
    }
    final normalized = digits.startsWith('+62')
        ? '0${digits.substring(3)}'
        : digits.startsWith('62')
            ? '0${digits.substring(2)}'
            : digits;
    if (!normalized.startsWith('08') ||
        normalized.length < 10 ||
        normalized.length > 15) {
      return 'Masukkan nomor HP Indonesia yang valid (mulai 08, 10–15 digit).';
    }
    return null;
  }

  static String? password(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Kata sandi wajib diisi.';
    }
    if (raw.length < 6) {
      return 'Kata sandi minimal 6 karakter agar akun tetap aman.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String originalPassword) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi.';
    }
    if (value != originalPassword) {
      return 'Konfirmasi kata sandi tidak cocok.';
    }
    return null;
  }

  static String? strOrSipNumber(String? value, String label) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nomor $label wajib diisi untuk verifikasi dokter.';
    }
    if (trimmed.length < 6) {
      return 'Nomor $label minimal 6 karakter.';
    }
    return null;
  }
}
