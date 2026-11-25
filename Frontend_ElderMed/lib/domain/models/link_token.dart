/// Supabase table: `link_tokens`
/// Columns: `id, patient_id, code_hash, expires_at, used_at`
///
/// Priority Rule: Both the 6-digit family code and QR payload are strictly
/// single-use (`isSingleUse == true`) and expire after `expiresAt`.
class LinkToken {
  const LinkToken({
    required this.id,
    required this.patientId,
    required this.codeHash,
    required this.expiresAt,
    this.usedAt,
    this.invalidatedAt,
    this.displayCode,
    this.qrPayload,
    this.isSingleUse = true,
    required this.createdAt,
    this.patientName,
    this.usedByUserId,
    this.usedByUserName,
  });

  final String id;
  final String patientId;
  final String codeHash;
  final DateTime expiresAt;
  final DateTime? usedAt, invalidatedAt;

  /// Plain 6-digit code returned once by server for display to the elderly user.
  final String? displayCode;

  /// Single-use QR payload encoding the temporary link token.
  final String? qrPayload;
  final bool isSingleUse;
  final DateTime createdAt;

  /// Hydrated tracking metadata for Admin token audit & history views.
  final String? patientName;
  final String? usedByUserId;
  final String? usedByUserName;

  bool get isUsed => usedAt != null;
  bool get isExpired =>
      !isUsed && (invalidatedAt != null || !DateTime.now().isBefore(expiresAt));
  bool get isValid => !isUsed && !isExpired;

  String get statusLabel {
    if (isUsed) return 'Sudah Terpakai';
    if (isExpired) return 'Kedaluwarsa';
    return 'Aktif';
  }

  String get formattedDisplayCode {
    final raw = (displayCode ?? '').replaceAll(RegExp(r'[^0-9A-Za-z]'), '');
    if (raw.length == 6) {
      return '${raw.substring(0, 3)}-${raw.substring(3)}';
    }
    return displayCode ?? '------';
  }

  factory LinkToken.fromJson(Map<String, dynamic> json) {
    return LinkToken(
      id: json['id'] as String? ?? '',
      patientId: json['patient_id'] as String? ?? '',
      codeHash: json['code_hash'] as String? ?? '',
      expiresAt:
          DateTime.tryParse(json['expires_at'] as String? ?? '') ??
          DateTime.now().add(const Duration(minutes: 15)),
      invalidatedAt: DateTime.tryParse(json['invalidated_at'] as String? ?? ''),
      usedAt: json['used_at'] != null
          ? DateTime.tryParse(json['used_at'] as String)
          : null,
      displayCode: json['display_code'] as String?,
      qrPayload: json['qr_payload'] as String?,
      isSingleUse: json['is_single_use'] as bool? ?? true,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      patientName: json['patient_name'] as String?,
      usedByUserId: json['used_by_user_id'] as String?,
      usedByUserName: json['used_by_user_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      'code_hash': codeHash,
      'expires_at': expiresAt.toIso8601String(),
      'used_at': usedAt?.toIso8601String(),
      'invalidated_at': invalidatedAt?.toIso8601String(),
      'display_code': displayCode,
      'qr_payload': qrPayload,
      'is_single_use': isSingleUse,
      'created_at': createdAt.toIso8601String(),
      'patient_name': patientName,
      'used_by_user_id': usedByUserId,
      'used_by_user_name': usedByUserName,
    };
  }

  LinkToken copyWith({
    String? id,
    String? patientId,
    String? codeHash,
    DateTime? expiresAt,
    DateTime? usedAt,
    String? displayCode,
    String? qrPayload,
    bool? isSingleUse,
    DateTime? createdAt,
    String? patientName,
    String? usedByUserId,
    String? usedByUserName,
  }) {
    return LinkToken(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      codeHash: codeHash ?? this.codeHash,
      expiresAt: expiresAt ?? this.expiresAt,
      usedAt: usedAt ?? this.usedAt,
      invalidatedAt: invalidatedAt,
      displayCode: displayCode ?? this.displayCode,
      qrPayload: qrPayload ?? this.qrPayload,
      isSingleUse: isSingleUse ?? this.isSingleUse,
      createdAt: createdAt ?? this.createdAt,
      patientName: patientName ?? this.patientName,
      usedByUserId: usedByUserId ?? this.usedByUserId,
      usedByUserName: usedByUserName ?? this.usedByUserName,
    );
  }
}
