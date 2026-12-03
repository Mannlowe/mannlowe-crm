import '../../../../core/errors/failures.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../entities/ticket.dart';
import '../repositories/ticket_repository.dart';
import 'log_activity.dart';

class EscalateTicket {
  EscalateTicket(this._tickets, this._log, this._audit, this._notify, this._clock, this._uow);
  final TicketRepository _tickets;
  final LogActivity _log;
  final RecordAudit _audit;
  final NotifyUsers _notify;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<Ticket> call({required Session actor, required String ticketId, required String reason}) async {
    if (reason.trim().isEmpty) throw const ValidationFailure('Say why this ticket is being escalated.');
    final ticket = await _tickets.getById(ticketId);
    if (ticket.status.isTerminal) throw const RuleViolation('Closed or cancelled tickets cannot be escalated.');
    if (ticket.escalated) throw const RuleViolation('This ticket is already escalated.');

    return _uow.run(() async {
      final updated = await _tickets.update(ticket.copyWith(escalated: true, escalationReason: reason.trim(), updatedAt: _clock.now()));
      await _log(
        ticketId: ticketId,
        actorId: actor.user.id,
        kind: ActivityKind.escalation,
        message: 'Escalated: ${reason.trim()}',
      );
      await _audit(actor, 'ticket.escalated', 'ticket', ticketId);
      await _notify(
        userIds: await _notify.idsWithRole([UserRole.manager, UserRole.admin]),
        type: NotificationType.ticket,
        title: 'Escalation: ${ticket.number}',
        body: reason.trim(),
        ticketId: ticketId,
      );
      return updated;
    });
  }
}
