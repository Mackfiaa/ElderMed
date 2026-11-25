import 'dart:math';

import '../../core/constants/app_constants.dart';
import '../../domain/enums/clinical_enums.dart';
import '../../domain/enums/user_role.dart';
import '../../domain/models/link_token.dart';
import '../../domain/models/patient_link.dart';
import '../../domain/repositories/patient_link_repository.dart';
import 'mock_seed_data.dart';

class MockPatientLinkRepository implements PatientLinkRepository {
  MockPatientLinkRepository()
    : _links = List<PatientLink>.from(MockSeedData.patientLinks),
      _tokens = List<LinkToken>.from(MockSeedData.initialTokens);

  final List<PatientLink> _links;
  final List<LinkToken> _tokens;
  final Random _random = Random();

  @override
  Future<LinkToken> generateSingleUseToken(String patientId) async {
    final code = List.generate(
      AppConstants.linkCodeLength,
      (_) => _random.nextInt(10).toString(),
    ).join();

    final now = DateTime.now();
    final tokenId = 'tok-${now.millisecondsSinceEpoch}';

    final token = LinkToken(
      id: tokenId,
      patientId: patientId,
      codeHash: 'sha256_mock_$code',
      displayCode: code,
      qrPayload: 'eldermed://link?token=$tokenId&code=$code&single_use=true',
      isSingleUse: true,
      expiresAt: now.add(AppConstants.linkTokenTtl),
      createdAt: now,
    );
    _tokens.insert(0, token);
    return token;
  }

  @override
  Future<LinkToken?> getLatestToken(String patientId) async {
    for (final token in _tokens) {
      if (token.patientId == patientId) {
        return token;
      }
    }
    return null;
  }

  @override
  Future<LinkToken?> getActiveToken(String patientId) async {
    for (final token in _tokens) {
      if (token.patientId == patientId && token.isValid) {
        return token;
      }
    }
    return null;
  }

  @override
  Future<LinkToken> consumeToken(String tokenId) async {
    final idx = _tokens.indexWhere((t) => t.id == tokenId);
    if (idx == -1) {
      throw Exception('Token koneksi tidak ditemukan.');
    }
    final consumed = _tokens[idx].copyWith(usedAt: DateTime.now());
    _tokens[idx] = consumed;
    return consumed;
  }

  String _extractNormalizedCode(String rawInput) {
    final trimmed = rawInput.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.queryParameters.containsKey('code')) {
      return uri.queryParameters['code']!.replaceAll(RegExp(r'[^0-9]'), '');
    }
    return trimmed.replaceAll(RegExp(r'[^0-9]'), '');
  }

  @override
  Future<PatientLink> linkByToken({
    required String linkedUserId,
    required String codeOrQrPayload,
    required String relation,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 260));

    final trimmed = codeOrQrPayload.trim();
    final normalizedCode = _extractNormalizedCode(trimmed);

    final idx = _tokens.indexWhere(
      (t) =>
          (t.displayCode != null && t.displayCode == normalizedCode) ||
          (t.qrPayload != null && t.qrPayload == trimmed),
    );
    if (idx == -1) {
      throw Exception(
        'Kode atau QR tidak ditemukan. Pastikan 6 digit kode benar.',
      );
    }

    final token = _tokens[idx];
    if (token.isUsed) {
      throw Exception(
        'Kode/QR sekali pakai ini sudah pernah digunakan (hangus). Minta Orang Tua membuat Kode & QR baru.',
      );
    }
    if (token.isExpired) {
      throw Exception(
        'Kode/QR telah kedaluwarsa. Minta Orang Tua membuat Kode & QR baru.',
      );
    }

    // Look up patient & actor display names from seed profiles (fallback cleanly)
    String patientName = token.patientName ?? 'Orang Tua ElderMed';
    String linkedUserName = 'Pengguna ElderMed';
    String? linkedHospital;
    for (final u in MockSeedData.users) {
      if (u.id == token.patientId) patientName = u.name;
      if (u.id == linkedUserId) {
        linkedUserName = u.name;
        linkedHospital = u.doctorCredential?.hospital;
      }
    }

    // Strictly invalidate single-use token immediately so no other account can reuse it.
    _tokens[idx] = token.copyWith(
      usedAt: DateTime.now(),
      patientName: patientName,
      usedByUserId: linkedUserId,
      usedByUserName: linkedUserName,
    );

    // Avoid duplicate active link if already connected to the same patient
    final existingIdx = _links.indexWhere(
      (l) =>
          l.patientId == token.patientId &&
          l.linkedUserId == linkedUserId &&
          l.consentStatus == ConsentStatus.active,
    );
    if (existingIdx != -1) {
      return _links[existingIdx];
    }

    final isDoctor = relation.toLowerCase().contains('dokter');
    final newLink = PatientLink(
      id: 'lnk-${DateTime.now().millisecondsSinceEpoch}',
      patientId: token.patientId,
      linkedUserId: linkedUserId,
      relation: relation,
      linkedRole: isDoctor ? UserRole.dokter : UserRole.anak,
      consentStatus: ConsentStatus.active,
      createdAt: DateTime.now(),
      patientName: patientName,
      linkedUserName: linkedUserName,
      linkedUserHospital: linkedHospital,
    );
    _links.insert(0, newLink);
    return newLink;
  }

  @override
  Future<List<PatientLink>> getLinksForUser(String userId) async {
    return _links
        .where((l) => l.patientId == userId || l.linkedUserId == userId)
        .toList();
  }

  @override
  Future<List<PatientLink>> getAllLinks() async {
    return List<PatientLink>.unmodifiable(_links);
  }

  @override
  Future<List<LinkToken>> getAllTokens() async {
    final sorted = List<LinkToken>.from(_tokens)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  @override
  Future<PatientLink> updateConsentStatus({
    required String linkId,
    required ConsentStatus status,
    bool? canScan,
    bool? canManageSchedules,
  }) async {
    final idx = _links.indexWhere((l) => l.id == linkId);
    if (idx == -1) {
      throw Exception('Data tautan tidak ditemukan.');
    }
    final updated = _links[idx].copyWith(
      consentStatus: status,
      canScan: canScan,
      canManageSchedules: canManageSchedules,
    );
    _links[idx] = updated;
    return updated;
  }
}
