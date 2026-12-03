import '../../../../core/errors/failures.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/log_activity.dart';
import '../entities/call_request.dart';
import '../repositories/call_request_repository.dart';

/// Video support is simulated (the real app would hand the meeting id to Jitsi).
class RequestCall {
  RequestCall(this._calls, this._tickets, this._log, this._notify, this._clock, this._uow);
  final CallRequestRepository _calls;
  final TicketRepository _tickets;
  final LogActivity _log;
  final NotifyUsers _notify;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<CallRequest> call({
    required Session actor,
    required String ticketId,
    required DateTime preferredAt,
    String note = '',
  }) async {
    final ticket = await _tickets.getById(ticketId);
    if (ticket.status.isTerminal) throw const RuleViolation('Video support needs an open ticket.');
    if (!preferredAt.isAfter(_clock.now())) throw const ValidationFailure('Pick a time in the future.');
    final open = (await _calls.getAll(ticketId: ticketId)).where((c) => c.status == CallStatus.requested || c.status == CallStatus.scheduled);
    if (open.isNotEmpty) throw const RuleViolation('A video call is already pending for this ticket.');
    return _uow.run(() async {
      final call = await _calls.create(CallRequest(
        id: '',
        meetingId: '',
        ticketId: ticketId,
        requestedBy: actor.user.id,
        preferredAt: preferredAt,
        status: CallStatus.requested,
        createdAt: _clock.now(),
        note: note.trim(),
      ));
      await _log(
        ticketId: ticketId,
        actorId: actor.user.id,
        kind: ActivityKind.call,
        message: 'Video call ${call.meetingId} requested for ${preferredAt.dateTimeLabel}',
      );
      await _notify(
        userIds: await _notify.idsWithRole([UserRole.manager, UserRole.supervisor]),
        type: NotificationType.ticket,
        title: 'Video call requested',
        body: '${ticket.number} – ${preferredAt.dateTimeLabel}',
        ticketId: ticketId,
      );
      return call;
    });
  }
}

/// Support side confirms the slot and host; the client can then join.
class ScheduleCall {
  ScheduleCall(this._calls, this._log, this._notify, this._uow);
  final CallRequestRepository _calls;
  final LogActivity _log;
  final NotifyUsers _notify;
  final UnitOfWork _uow;

  Future<CallRequest> call({required Session actor, required CallRequest request, required String hostId, DateTime? at}) async {
    if (request.status != CallStatus.requested && request.status != CallStatus.scheduled) {
      throw const RuleViolation('This call can no longer be scheduled.');
    }
    return _uow.run(() async {
      final updated = await _calls.update(request.copyWith(hostId: hostId, preferredAt: at, status: CallStatus.scheduled));
      await _log(
        ticketId: request.ticketId,
        actorId: actor.user.id,
        kind: ActivityKind.call,
        message: 'Video call ${request.meetingId} scheduled for ${updated.preferredAt.dateTimeLabel}',
      );
      await _notify(
        userIds: [request.requestedBy, hostId],
        type: NotificationType.ticket,
        title: 'Video call scheduled',
        body: '${request.meetingId} – ${updated.preferredAt.dateTimeLabel}',
        ticketId: request.ticketId,
      );
      return updated;
    });
  }
}

class FinishCall {
  FinishCall(this._calls, this._log, this._uow);
  final CallRequestRepository _calls;
  final LogActivity _log;
  final UnitOfWork _uow;

  Future<CallRequest> complete({required Session actor, required CallRequest request, required int durationSeconds}) =>
      _uow.run(() async {
        if (request.status != CallStatus.scheduled) throw const RuleViolation('Only a scheduled call can be completed.');
        final updated = await _calls.update(request.copyWith(status: CallStatus.completed, durationSeconds: durationSeconds));
        final mins = (durationSeconds / 60).ceil();
        await _log(
          ticketId: request.ticketId,
          actorId: actor.user.id,
          kind: ActivityKind.call,
          message: 'Video call ${request.meetingId} ended ($mins min)',
        );
        return updated;
      });

  Future<CallRequest> cancel({required Session actor, required CallRequest request}) => _uow.run(() async {
        if (request.status == CallStatus.completed || request.status == CallStatus.cancelled) {
          throw const RuleViolation('This call is already finished.');
        }
        final updated = await _calls.update(request.copyWith(status: CallStatus.cancelled));
        await _log(
          ticketId: request.ticketId,
          actorId: actor.user.id,
          kind: ActivityKind.call,
          message: 'Video call ${request.meetingId} cancelled',
        );
        return updated;
      });
}
