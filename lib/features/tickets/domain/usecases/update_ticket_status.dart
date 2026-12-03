import '../../../../core/errors/failures.dart';
import '../../../../core/utils/clock.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../role_management/domain/entities/session.dart';
import '../entities/ticket.dart';
import '../repositories/ticket_repository.dart';
import 'log_activity.dart';

/// The single place a ticket's status changes.
///
/// Enforces the transition table in [TicketStatus.allowedNext] and writes
/// the mandatory timeline event ("every status change adds an activity
/// event") plus an audit record.
class UpdateTicketStatus {
  UpdateTicketStatus(this._tickets, this._log, this._audit, this._clock);
  final TicketRepository _tickets;
  final LogActivity _log;
  final RecordAudit _audit;
  final Clock _clock;

  static ActivityKind kindFor(TicketStatus s) => switch (s) {
        TicketStatus.assigned || TicketStatus.accepted => ActivityKind.assignment,
        TicketStatus.scheduled => ActivityKind.scheduling,
        TicketStatus.inspection ||
        TicketStatus.inProgress ||
        TicketStatus.waitingParts ||
        TicketStatus.testing ||
        TicketStatus.repairCompleted =>
          ActivityKind.work,
        TicketStatus.pendingClosure || TicketStatus.closed => ActivityKind.closure,
        _ => ActivityKind.statusChange,
      };

  Future<Ticket> call({
    required Session actor,
    required String ticketId,
    required TicketStatus to,
    String? message,
  }) async {
    final ticket = await _tickets.getById(ticketId);
    if (!ticket.status.canTransitionTo(to)) {
      throw RuleViolation('A ticket cannot move from ${ticket.status.label} to ${to.label}.');
    }
    final now = _clock.now();
    final updated = await _tickets.update(ticket.copyWith(
      status: to,
      updatedAt: now,
      closedAt: to == TicketStatus.closed ? now : null,
    ));
    await _log(
      ticketId: ticketId,
      actorId: actor.user.id,
      kind: kindFor(to),
      message: message ?? 'Status changed to ${to.label}',
    );
    await _audit(
      actor,
      'ticket.status_changed',
      'ticket',
      ticketId,
      previousValue: ticket.status.label,
      newValue: to.label,
    );
    return updated;
  }
}
