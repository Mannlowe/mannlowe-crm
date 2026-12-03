import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/activity_event.dart';

abstract final class ActivityEventJson {
  static ActivityEvent decode(Json j) => ActivityEvent(
        id: j['id'] as String,
        ticketId: j['ticketId'] as String,
        actorId: j['actorId'] as String,
        kind: enumByName(ActivityKind.values, j['kind']),
        message: j['message'] as String,
        at: dateOf(j['at']),
      );

  static Json encode(ActivityEvent e) => {
        'id': e.id,
        'ticketId': e.ticketId,
        'actorId': e.actorId,
        'kind': e.kind.name,
        'message': e.message,
        'at': e.at.toIso8601String(),
      };
}
