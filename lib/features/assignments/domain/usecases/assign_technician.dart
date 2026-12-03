import '../../../../core/errors/failures.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../authentication/domain/repositories/user_repository.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../scheduling/domain/repositories/scheduling_repository.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/log_activity.dart';
import '../../../tickets/domain/usecases/update_ticket_status.dart';
import '../entities/assignment.dart';
import '../repositories/assignment_repository.dart';

/// Assign or reassign a technician. Previous assignments are kept as history
/// (status `reassigned`); a scheduled visit is cancelled on reassignment.
class AssignTechnician {
  AssignTechnician(this._tickets, this._assignments, this._users, this._visits, this._updateStatus, this._log,
      this._notify, this._audit, this._clock, this._uow);
  final TicketRepository _tickets;
  final AssignmentRepository _assignments;
  final UserRepository _users;
  final SchedulingRepository _visits;
  final UpdateTicketStatus _updateStatus;
  final LogActivity _log;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final Clock _clock;
  final UnitOfWork _uow;

  static const assignable = {
    TicketStatus.open,
    TicketStatus.assigned,
    TicketStatus.accepted,
    TicketStatus.scheduled,
  };

  Future<Assignment> call({required Session actor, required String ticketId, required String technicianId}) async {
    final ticket = await _tickets.getById(ticketId);
    if (!assignable.contains(ticket.status)) {
      throw const RuleViolation('Work has already started on this ticket, so it cannot be reassigned.');
    }
    final tech = await _users.getById(technicianId);
    if (!tech.hasRole(UserRole.technician)) throw const ValidationFailure('The selected user is not a technician.');

    final history = await _assignments.getAll(ticketId: ticketId);
    final active = history.where((a) => a.status.isActive).toList();
    if (active.any((a) => a.technicianId == technicianId)) {
      throw RuleViolation('${tech.name} is already assigned to this ticket.');
    }

    return _uow.run(() async {
      final now = _clock.now();
      for (final a in active) {
        await _assignments.update(a.copyWith(status: AssignmentStatus.reassigned, respondedAt: now));
      }
      final created = await _assignments.create(Assignment(
        id: '',
        ticketId: ticketId,
        technicianId: technicianId,
        assignedBy: actor.user.id,
        assignedAt: now,
        status: AssignmentStatus.pending,
      ));
      for (final v in await _visits.getVisits(ticketId: ticketId)) {
        if (v.status == VisitStatus.scheduled) await _visits.update(v.copyWith(status: VisitStatus.cancelled));
      }

      final message = active.isEmpty ? 'Assigned to ${tech.name}' : 'Reassigned to ${tech.name}';
      if (ticket.status == TicketStatus.assigned) {
        await _log(ticketId: ticketId, actorId: actor.user.id, kind: ActivityKind.assignment, message: message);
      } else {
        await _updateStatus(actor: actor, ticketId: ticketId, to: TicketStatus.assigned, message: message);
      }

      await _notify(
        userIds: [technicianId],
        type: NotificationType.assignment,
        title: 'New job ${ticket.number}',
        body: ticket.title,
        ticketId: ticketId,
      );
      await _notify(
        userIds: [ticket.createdBy],
        type: NotificationType.ticket,
        title: 'Engineer assigned to ${ticket.number}',
        body: '${tech.name} has been assigned to your request.',
        ticketId: ticketId,
      );
      await _notify(
        userIds: active.map((a) => a.technicianId),
        type: NotificationType.assignment,
        title: 'Job ${ticket.number} reassigned',
        body: 'This job has been moved to another technician.',
        ticketId: ticketId,
      );
      await _audit(actor, 'assignment.created', 'assignment', created.id);
      return created;
    });
  }
}
