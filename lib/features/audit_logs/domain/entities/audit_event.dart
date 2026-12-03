/// Append-only audit record. There is deliberately no copyWith/update:
/// corrections are recorded as new compensating events.
class AuditEvent {
  const AuditEvent({
    required this.id,
    required this.actorId,
    required this.actorName,
    required this.actorRole,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.at,
    this.previousValue,
    this.newValue,
    this.remarks,
  });

  final String id;
  final String actorId;
  final String actorName;
  final String actorRole;
  final String action;
  final String entityType;
  final String entityId;
  final DateTime at;
  final String? previousValue;
  final String? newValue;
  final String? remarks;
}
