import '../../../../core/errors/failures.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/update_ticket_status.dart';
import '../entities/assignment.dart';
import '../repositories/assignment_repository.dart';

/// Technician accepts or rejects an offered job.
/// Rejection requires a reason and returns the ticket to the open queue.
class RespondToAssignment {
  RespondToAssignment(this._assignments, this._tickets, this._updateStatus, this._notify, this._audit, this._clock, this._uow);
  final AssignmentRepository _assignments;
  final TicketRepository _tickets;
  final UpdateTicketStatus _updateStatus;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<Assignment> _pendingFor(Session actor, String assignmentId) async {
    final a = await _assignments.getById(assignmentId);
    if (a.technicianId != actor.user.id) throw const RuleViolation('This assignment belongs to another technician.');
    if (a.status != AssignmentStatus.pending) throw const RuleViolation('This assignment has already been answered.');
    return a;
  }

  Future<Assignment> accept({required Session actor, required String assignmentId}) async {
    final a = await _pendingFor(actor, assignmentId);
    return _uow.run(() async {
      final updated = await _assignments.update(a.copyWith(status: AssignmentStatus.accepted, respondedAt: _clock.now()));
      final ticket = await _tickets.getById(a.ticketId);
      await _updateStatus(
        actor: actor,
        ticketId: a.ticketId,
        to: TicketStatus.accepted,
        message: '${actor.user.name} accepted the assignment',
      );
      await _notify(
        userIds: [a.assignedBy],
        type: NotificationType.assignment,
        title: 'Assignment accepted',
        body: '${actor.user.name} accepted ${ticket.number}. You can now schedule the visit.',
        ticketId: a.ticketId,
      );
      await _notify(
        userIds: [ticket.createdBy],
        type: NotificationType.ticket,
        title: 'Engineer accepted ${ticket.number}',
        body: '${actor.user.name} will schedule your visit.',
        ticketId: a.ticketId,
      );
      await _audit(actor, 'assignment.accepted', 'assignment', a.id);
      return updated;
    });
  }

  Future<Assignment> reject({required Session actor, required String assignmentId, required String reason}) async {
    final trimmed = reason.trim();
    if (trimmed.length < 3) throw const ValidationFailure('A reason is required to reject an assignment.');
    final a = await _pendingFor(actor, assignmentId);
    return _uow.run(() async {
      final updated = await _assignments.update(
        a.copyWith(status: AssignmentStatus.rejected, respondedAt: _clock.now(), reason: trimmed),
      );
      final ticket = await _tickets.getById(a.ticketId);
      await _updateStatus(
        actor: actor,
        ticketId: a.ticketId,
        to: TicketStatus.open,
        message: '${actor.user.name} declined the assignment: $trimmed',
      );
      final supervisors = await _notify.idsWithRole([UserRole.supervisor]);
      await _notify(
        userIds: [a.assignedBy, ...supervisors],
        type: NotificationType.assignment,
        title: 'Assignment rejected',
        body: '${actor.user.name} declined ${ticket.number}: $trimmed',
        ticketId: a.ticketId,
      );
      await _audit(actor, 'assignment.rejected', 'assignment', a.id);
      return updated;
    });
  }
}
