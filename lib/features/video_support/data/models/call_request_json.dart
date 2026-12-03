import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/call_request.dart';

abstract final class CallRequestJson {
  static CallRequest decode(Json j) => CallRequest(
        id: j['id'] as String,
        meetingId: j['meetingId'] as String,
        ticketId: j['ticketId'] as String,
        requestedBy: j['requestedBy'] as String,
        hostId: j['hostId'] as String?,
        preferredAt: dateOf(j['preferredAt']),
        status: enumByName(CallStatus.values, j['status']),
        createdAt: dateOf(j['createdAt']),
        note: (j['note'] as String?) ?? '',
        durationSeconds: j['durationSeconds'] as int?,
      );

  static Json encode(CallRequest c) => {
        'id': c.id,
        'meetingId': c.meetingId,
        'ticketId': c.ticketId,
        'requestedBy': c.requestedBy,
        'hostId': c.hostId,
        'preferredAt': c.preferredAt.toIso8601String(),
        'status': c.status.name,
        'createdAt': c.createdAt.toIso8601String(),
        'note': c.note,
        'durationSeconds': c.durationSeconds,
      };
}
