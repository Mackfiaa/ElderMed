import '../../domain/models/audit_log.dart';
import '../../domain/repositories/audit_log_repository.dart';
import 'mock_seed_data.dart';

class MockAuditLogRepository implements AuditLogRepository {
  MockAuditLogRepository()
      : _logs = List<AuditLog>.from(MockSeedData.auditLogs);

  final List<AuditLog> _logs;

  @override
  Future<List<AuditLog>> getAuditLogs({String? entityFilter}) async {
    final list = entityFilter == null || entityFilter.trim().isEmpty
        ? List<AuditLog>.from(_logs)
        : _logs.where((l) => l.entity == entityFilter).toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  @override
  Future<AuditLog> recordLog(AuditLog log) async {
    _logs.insert(0, log);
    return log;
  }
}
