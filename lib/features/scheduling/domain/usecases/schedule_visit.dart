import '../../../../core/errors/failures.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../assignments/domain/repositories/assignment_repository.dart';
import '../../../authentication/domain/repositories/user_repository.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/log_activity.dart';
import '../../../tickets/domain/usecases/update_ticket_status.dart';
import '../entities/visit.dart';
import '../repositories/scheduling_repository.dart';

/// Schedules (or reschedules) a site visit. Only possible after the
/// technician has accepted the job; double-booking a technician is refused.
class ScheduleVisit {
  ScheduleVisit(this._tickets, this._assignments, this._visits, this._users, this._updateStatus, this._log,
      this._notify, this._clock, this._uow);
  final TicketRepository _tickets;
  final AssignmentRepository _assignments;
  final SchedulingRepository _visits;
  final UserRepository _users;
  final UpdateTicketStatus _updateStatus;
  final LogActivity _log;
  final NotifyUsers _notify;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<Visit> call({
    required Session actor,
    required String ticketId,
    required DateTime start,
    required DateTime end,
    String? note,
  }) async {
    final ticket = await _tickets.getById(ticketId);
    if (ticket.status != TicketStatus.accepted && ticket.status != TicketStatus.scheduled) {
      throw const RuleViolation('Scheduling is available after the technician accepts the job.');
    }
    if (!end.isAfter(start)) throw const ValidationFailure('The visit must end after it starts.');
    if (start.isBefore(_clock.now())) throw const ValidationFailure('Choose a start time in the future.');

    final assignments = await _assignments.getAll(ticketId: ticketId);
    final accepted = assignments.where((a) => a.status == AssignmentStatus.accepted).toList();
    if (accepted.isEmpty) throw const RuleViolation('No technician has accepted this job yet.');
    final techId = accepted.first.technicianId;

    final techVisits = await _visits.getVisits(technicianId: techId);
    final live = techVisits.where((v) => v.ticketId != ticketId && (v.status == VisitStatus.scheduled || v.status == VisitStatus.enRoute || v.status == VisitStatus.arrived));
    if (live.any((v) => start.isBefore(v.end) && end.isAfter(v.start))) {
      final tech = await _users.getById(techId);
      throw RuleViolation('${tech.name} already has a visit during that time.');
    }

    return _uow.run(() async {
      final mine = await _visits.getVisits(ticketId: ticketId);
      final existing = mine.where((v) => v.status == VisitStatus.scheduled).toList();
      final Visit visit;
      if (existing.isNotEmpty) {
        visit = await _visits.update(existing.first.copyWith(start: start, end: end));
      } else {
        visit = await _visits.create(Visit(
          id: '',
          ticketId: ticketId,
          technicianId: techId,
          start: start,
          end: end,
          status: VisitStatus.scheduled,
          note: note,
        ));
      }
      if (ticket.status == TicketStatus.accepted) {
        await _updateStatus(
          actor: actor,
          ticketId: ticketId,
          to: TicketStatus.scheduled,
          message: 'Visit scheduled for ${start.dateTimeLabel}',
        );
      } else {
        await _log(
          ticketId: ticketId,
          actorId: actor.user.id,
          kind: ActivityKind.scheduling,
          message: 'Visit rescheduled to ${start.dateTimeLabel}',
        );
      }
      await _notify(
        userIds: [ticket.createdBy, if (actor.user.id != techId) techId],
        type: NotificationType.ticket,
        title: 'Visit scheduled – ${ticket.number}',
        body: '${start.dateTimeLabel} – ${end.timeLabel}',
        ticketId: ticketId,
      );
      return visit;
    });
  }
}
