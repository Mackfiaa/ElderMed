import '../models/audit_log.dart';

/// Abstract repository for `audit_logs` (read-only for Admin UI, append-only for mutations).
abstract class AuditLogRepository {
  Future<List<AuditLog>> getAuditLogs({String? entityFilter});

  Future<AuditLog> recordLog(AuditLog log);
}
