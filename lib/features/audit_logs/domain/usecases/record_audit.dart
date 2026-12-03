import '../../../../core/utils/clock.dart';
import '../../../role_management/domain/entities/session.dart';
import '../entities/audit_event.dart';
import '../repositories/audit_log_repository.dart';

/// Appends an immutable audit record for an action taken by the actor.
class RecordAudit {
  RecordAudit(this._repo, this._clock);
  final AuditLogRepository _repo;
  final Clock _clock;

  Future<void> call(
    Session actor,
    String action,
    String entityType,
    String entityId, {
    String? previousValue,
    String? newValue,
    String? remarks,
  }) async {
    await _repo.append(AuditEvent(
      id: '',
      actorId: actor.user.id,
      actorName: actor.user.name,
      actorRole: actor.activeRole.name,
      action: action,
      entityType: entityType,
      entityId: entityId,
      at: _clock.now(),
      previousValue: previousValue,
      newValue: newValue,
      remarks: remarks,
    ));
  }
}
