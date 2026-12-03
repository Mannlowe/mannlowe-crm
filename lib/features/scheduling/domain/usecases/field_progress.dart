import '../../../../core/errors/failures.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../assignments/domain/usecases/assignment_guard.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/update_ticket_status.dart';
import '../../../workforce/domain/repositories/workforce_repository.dart';
import '../entities/visit.dart';
import '../repositories/scheduling_repository.dart';

/// Technician's on-the-day steps:
/// travel started -> arrived -> inspection -> repair started -> (waiting for parts)
/// -> testing -> repair completed.
/// Every step is limited to the engineer assigned to the ticket.
class FieldProgress {
  FieldProgress(this._tickets, this._visits, this._workforce, this._guard, this._updateStatus, this._notify,
      this._clock, this._uow);
  final TicketRepository _tickets;
  final SchedulingRepository _visits;
  final WorkforceRepository _workforce;
  final AssignmentGuard _guard;
  final UpdateTicketStatus _updateStatus;
  final NotifyUsers _notify;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<Visit> _visitIn(String ticketId, Set<VisitStatus> statuses, String error) async {
    final visits = await _visits.getVisits(ticketId: ticketId);
    final match = visits.where((v) => statuses.contains(v.status)).toList();
    if (match.isEmpty) throw RuleViolation(error);
    return match.last;
  }

  /// KT 9.18: the customer hears about every significant progress step.
  Future<void> _tellCustomer(String ticketId, String title, String body) async {
    final ticket = await _tickets.getById(ticketId);
    await _notify(userIds: [ticket.createdBy], type: NotificationType.ticket, title: title, body: body, ticketId: ticketId);
  }

  Future<Visit> startTravel({required Session actor, required String ticketId}) async {
    await _guard.requireAssignedEngineer(actor, ticketId);
    final visit = await _visitIn(ticketId, {VisitStatus.scheduled}, 'Schedule a visit before starting travel.');
    final ticket = await _tickets.getById(ticketId);
    return _uow.run(() async {
      final updated = await _visits.update(visit.copyWith(status: VisitStatus.enRoute, travelStartedAt: _clock.now()));
      await _updateStatus(
        actor: actor,
        ticketId: ticketId,
        to: TicketStatus.enRoute,
        message: '${actor.user.name} started travel to site',
      );
      final profile = await _workforce.getProfile(actor.user.id);
      await _workforce.update(profile.copyWith(availability: TechnicianAvailability.busy));
      await _notify(
        userIds: [ticket.createdBy],
        type: NotificationType.ticket,
        title: 'Technician on the way',
        body: '${actor.user.name} is travelling to site for ${ticket.number}.',
        ticketId: ticketId,
      );
      return updated;
    });
  }

  Future<Visit> confirmArrival({required Session actor, required String ticketId}) async {
    await _guard.requireAssignedEngineer(actor, ticketId);
    final visit = await _visitIn(ticketId, {VisitStatus.enRoute}, 'Start travel before confirming arrival.');
    return _uow.run(() async {
      final updated = await _visits.update(visit.copyWith(status: VisitStatus.arrived, arrivedAt: _clock.now()));
      await _updateStatus(
        actor: actor,
        ticketId: ticketId,
        to: TicketStatus.onSite,
        message: '${actor.user.name} arrived on site',
      );
      await _tellCustomer(ticketId, 'Engineer on site', '${actor.user.name} has reached your site.');
      return updated;
    });
  }

  /// Fault inspection after reaching the site (findings are logged as notes).
  Future<void> startInspection({required Session actor, required String ticketId}) async {
    await _guard.requireAssignedEngineer(actor, ticketId);
    await _visitIn(ticketId, {VisitStatus.arrived}, 'Confirm arrival before starting the inspection.');
    await _updateStatus(actor: actor, ticketId: ticketId, to: TicketStatus.inspection, message: 'Inspection started');
  }

  Future<void> startService({required Session actor, required String ticketId}) async {
    await _guard.requireAssignedEngineer(actor, ticketId);
    await _visitIn(ticketId, {VisitStatus.arrived}, 'Confirm arrival before starting service.');
    await _updateStatus(actor: actor, ticketId: ticketId, to: TicketStatus.inProgress, message: 'Repair started');
  }

  /// Verifying the repair before it is declared complete.
  Future<void> startTesting({required Session actor, required String ticketId}) async {
    await _guard.requireAssignedEngineer(actor, ticketId);
    await _updateStatus(actor: actor, ticketId: ticketId, to: TicketStatus.testing, message: 'Testing started');
  }

  /// Work is paused until spares arrive. The reason is mandatory.
  Future<void> waitForParts({required Session actor, required String ticketId, required String reason}) async {
    if (reason.trim().length < 3) throw const ValidationFailure('Say which parts are needed.');
    await _guard.requireAssignedEngineer(actor, ticketId);
    final ticket = await _tickets.getById(ticketId);
    await _uow.run(() async {
      await _updateStatus(
        actor: actor,
        ticketId: ticketId,
        to: TicketStatus.waitingParts,
        message: 'Waiting for parts: ${reason.trim()}',
      );
      await _tellCustomer(ticketId, 'Waiting for spare parts', 'Work on ${ticket.number} will resume when the part arrives.');
      await _notify(
        userIds: await _notify.idsWithRole([UserRole.manager, UserRole.admin]),
        type: NotificationType.inventory,
        title: 'Job waiting for parts',
        body: '${ticket.number}: ${reason.trim()}',
        ticketId: ticketId,
      );
    });
  }

  Future<void> resumeWork({required Session actor, required String ticketId}) async {
    await _guard.requireAssignedEngineer(actor, ticketId);
    await _updateStatus(actor: actor, ticketId: ticketId, to: TicketStatus.inProgress, message: 'Work resumed');
  }

  /// Marks the repair finished; the closure report can be submitted afterwards.
  Future<void> completeRepair({required Session actor, required String ticketId}) async {
    await _guard.requireAssignedEngineer(actor, ticketId);
    await _uow.run(() async {
      await _updateStatus(actor: actor, ticketId: ticketId, to: TicketStatus.repairCompleted, message: 'Repair completed');
      await _tellCustomer(ticketId, 'Repair completed', 'The engineer is preparing the closure report.');
    });
  }
}
