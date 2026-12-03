import '../../../../core/utils/clock.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../entities/activity_event.dart';
import '../repositories/ticket_repository.dart';

/// Adds an event to a ticket's timeline.
class LogActivity {
  LogActivity(this._tickets, this._clock);
  final TicketRepository _tickets;
  final Clock _clock;

  Future<ActivityEvent> call({
    required String ticketId,
    required String actorId,
    required ActivityKind kind,
    required String message,
  }) =>
      _tickets.addActivity(ActivityEvent(
        id: '',
        ticketId: ticketId,
        actorId: actorId,
        kind: kind,
        message: message,
        at: _clock.now(),
      ));
}
