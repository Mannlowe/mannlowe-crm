import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/assignment.dart';

abstract final class AssignmentJson {
  static Assignment decode(Json j) => Assignment(
        id: j['id'] as String,
        ticketId: j['ticketId'] as String,
        technicianId: j['technicianId'] as String,
        assignedBy: j['assignedBy'] as String,
        assignedAt: dateOf(j['assignedAt']),
        status: enumByName(AssignmentStatus.values, j['status']),
        respondedAt: dateOrNull(j['respondedAt']),
        reason: j['reason'] as String?,
      );

  static Json encode(Assignment a) => {
        'id': a.id,
        'ticketId': a.ticketId,
        'technicianId': a.technicianId,
        'assignedBy': a.assignedBy,
        'assignedAt': a.assignedAt.toIso8601String(),
        'status': a.status.name,
        'respondedAt': isoOrNull(a.respondedAt),
        'reason': a.reason,
      };
}
