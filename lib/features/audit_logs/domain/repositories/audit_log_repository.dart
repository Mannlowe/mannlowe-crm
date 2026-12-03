import '../entities/audit_event.dart';

/// Append-only: there is deliberately no update or delete.
abstract interface class AuditLogRepository {
  Future<List<AuditEvent>> getAll();
  Future<AuditEvent> append(AuditEvent event);
}
