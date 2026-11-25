import '../enums/clinical_enums.dart';
import '../models/link_token.dart';
import '../models/patient_link.dart';

/// Abstract repository for `patient_links` and single-use `link_tokens` (code + QR).
abstract class PatientLinkRepository {
  /// Generates a strictly single-use 6-digit code & QR payload for [patientId].
  Future<LinkToken> generateSingleUseToken(String patientId);

  /// Returns the latest token for [patientId] (may be active, used, or expired).
  Future<LinkToken?> getLatestToken(String patientId);

  Future<LinkToken?> getActiveToken(String patientId);

  /// Marks a single-use token as consumed (e.g. after 1 successful connection).
  Future<LinkToken> consumeToken(String tokenId);

  /// Redeems a single-use 6-digit code or QR payload (`POST /links`).
  Future<PatientLink> linkByToken({
    required String linkedUserId,
    required String codeOrQrPayload,
    required String relation,
  });

  /// Lists links scoped to the authenticated user (`GET /links`).
  Future<List<PatientLink>> getLinksForUser(String userId);

  /// Admin inspection: lists all account links across the system.
  Future<List<PatientLink>> getAllLinks();

  /// Admin inspection: lists all single-use link tokens (active, used, expired).
  Future<List<LinkToken>> getAllTokens();

  Future<PatientLink> updateConsentStatus({
    required String linkId,
    required ConsentStatus status,
    bool? canScan,
    bool? canManageSchedules,
  });
}
