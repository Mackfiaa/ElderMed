import '../enums/user_role.dart';

/// Supabase table: `audit_logs` (immutable on client per RLS policy)
/// Columns: `id, actor_id, action, entity, entity_id, timestamp`
class AuditLog {
  const AuditLog({
    required this.id,
    required this.actorId,
    required this.action,
    required this.entity,
    required this.entityId,
    required this.timestamp,
    this.actorName,
    this.actorRole,
    this.details,
  });

  final String id;
  final String actorId;
  final String action;
  final String entity;
  final String entityId;
  final DateTime timestamp;
  final String? actorName;
  final UserRole? actorRole;
  final String? details;

  factory AuditLog.fromJson(Map<String, dynamic> json) {
    return AuditLog(
      id: json['id'] as String? ?? '',
      actorId: json['actor_id'] as String? ?? '',
      action: json['action'] as String? ?? '',
      entity: json['entity'] as String? ?? '',
      entityId: json['entity_id'] as String? ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      actorName: json['actor_name'] as String?,
      actorRole: json['actor_role'] != null
          ? UserRole.fromApiValue(json['actor_role'] as String)
          : null,
      details: json['details'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'actor_id': actorId,
      'action': action,
      'entity': entity,
      'entity_id': entityId,
      'timestamp': timestamp.toIso8601String(),
      'actor_name': actorName,
      'actor_role': actorRole?.apiValue,
      'details': details,
    };
  }
}
