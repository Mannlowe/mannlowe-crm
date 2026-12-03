import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/visit.dart';

abstract final class VisitJson {
  static Visit decode(Json j) => Visit(
        id: j['id'] as String,
        ticketId: j['ticketId'] as String,
        technicianId: j['technicianId'] as String,
        start: dateOf(j['start']),
        end: dateOf(j['end']),
        status: enumByName(VisitStatus.values, j['status']),
        travelStartedAt: dateOrNull(j['travelStartedAt']),
        arrivedAt: dateOrNull(j['arrivedAt']),
        completedAt: dateOrNull(j['completedAt']),
        note: j['note'] as String?,
      );

  static Json encode(Visit v) => {
        'id': v.id,
        'ticketId': v.ticketId,
        'technicianId': v.technicianId,
        'start': v.start.toIso8601String(),
        'end': v.end.toIso8601String(),
        'status': v.status.name,
        'travelStartedAt': isoOrNull(v.travelStartedAt),
        'arrivedAt': isoOrNull(v.arrivedAt),
        'completedAt': isoOrNull(v.completedAt),
        'note': v.note,
      };
}
