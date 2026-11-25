import '../enums/clinical_enums.dart';

/// Supabase table: `notifications`
/// FastAPI endpoint: `GET /notifications`
/// Columns: `id, recipient_id, occurrence_id, type, delivery_status`
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.recipientId,
    this.occurrenceId,
    this.patientId,
    required this.type,
    required this.title,
    required this.body,
    required this.deliveryStatus,
    this.severity,
    this.isRead = false,
    required this.createdAt,
  });

  final String id;
  final String recipientId;
  final String? occurrenceId;
  final String? patientId;
  final NotificationType type;
  final String title;
  final String body;
  final DeliveryStatus deliveryStatus;
  final InteractionSeverity? severity;
  final bool isRead;
  final DateTime createdAt;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as String? ?? '',
      recipientId: json['recipient_id'] as String? ?? '',
      occurrenceId: json['occurrence_id'] as String?,
      patientId: json['patient_id'] as String?,
      type: NotificationType.fromApiValue(json['type'] as String? ?? 'SYSTEM'),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      deliveryStatus: DeliveryStatus.fromApiValue(
        json['delivery_status'] as String? ?? 'SENT',
      ),
      severity: json['severity'] != null
          ? InteractionSeverity.fromApiValue(json['severity'] as String)
          : null,
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'recipient_id': recipientId,
      'occurrence_id': occurrenceId,
      'patient_id': patientId,
      'type': type.apiValue,
      'title': title,
      'body': body,
      'delivery_status': deliveryStatus.apiValue,
      'severity': severity?.apiValue,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  NotificationItem copyWith({
    String? id,
    String? recipientId,
    String? occurrenceId,
    String? patientId,
    NotificationType? type,
    String? title,
    String? body,
    DeliveryStatus? deliveryStatus,
    InteractionSeverity? severity,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      recipientId: recipientId ?? this.recipientId,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      patientId: patientId ?? this.patientId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      severity: severity ?? this.severity,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
