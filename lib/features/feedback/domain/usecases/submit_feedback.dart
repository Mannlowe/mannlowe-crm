import '../../../../core/errors/failures.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../assignments/domain/repositories/assignment_repository.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/log_activity.dart';
import '../entities/feedback.dart';
import '../repositories/feedback_repository.dart';

/// Client rates the service after the ticket is closed (once per ticket).
class SubmitFeedback {
  SubmitFeedback(this._feedback, this._tickets, this._assignments, this._log, this._notify, this._clock, this._uow);
  final FeedbackRepository _feedback;
  final TicketRepository _tickets;
  final AssignmentRepository _assignments;
  final LogActivity _log;
  final NotifyUsers _notify;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<Feedback> call({
    required Session actor,
    required String ticketId,
    required int behaviour,
    required int resolution,
    required int responseTime,
    required int overall,
    String comment = '',
  }) async {
    for (final r in [behaviour, resolution, responseTime, overall]) {
      if (r < 1 || r > 5) throw const ValidationFailure('Rate every question from 1 to 5 stars.');
    }
    final ticket = await _tickets.getById(ticketId);
    if (ticket.status != TicketStatus.closed) throw const RuleViolation('Feedback opens once the ticket is closed.');
    if ((await _feedback.getAll(ticketId: ticketId)).isNotEmpty) {
      throw const RuleViolation('Feedback has already been submitted for this ticket.');
    }
    final done = (await _assignments.getAll(ticketId: ticketId))
        .where((a) => a.status == AssignmentStatus.completed || a.status == AssignmentStatus.accepted)
        .toList();
    final technicianId = done.isEmpty ? '' : done.last.technicianId;

    return _uow.run(() async {
      final fb = await _feedback.create(Feedback(
        id: '',
        ticketId: ticketId,
        orgId: ticket.orgId,
        userId: actor.user.id,
        technicianId: technicianId,
        behaviour: behaviour,
        resolution: resolution,
        responseTime: responseTime,
        overall: overall,
        comment: comment.trim(),
        createdAt: _clock.now(),
      ));
      await _log(
        ticketId: ticketId,
        actorId: actor.user.id,
        kind: ActivityKind.feedback,
        message: 'Customer feedback submitted (${fb.average.toStringAsFixed(1)} / 5)',
      );
      await _notify(
        userIds: [
          ...await _notify.idsWithRole([UserRole.manager, UserRole.supervisor]),
          if (technicianId.isNotEmpty) technicianId,
        ],
        type: NotificationType.ticket,
        title: 'New customer feedback',
        body: '${ticket.number}: ${fb.average.toStringAsFixed(1)} / 5',
        ticketId: ticketId,
      );
      return fb;
    });
  }
}
