import '../../../../shared/enums/workflow_enums.dart';

/// One entry on a ticket's timeline. Append-only.
class ActivityEvent {
  const ActivityEvent({
    required this.id,
    required this.ticketId,
    required this.actorId,
    required this.kind,
    required this.message,
    required this.at,
  });

  final String id;
  final String ticketId;
  final String actorId; // user id, or 'system'
  final ActivityKind kind;
  final String message;
  final DateTime at;
}
