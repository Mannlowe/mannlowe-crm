import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/models/charge_json.dart';
import '../../domain/entities/estimate.dart';

abstract final class EstimateJson {
  static Estimate decode(Json j) => Estimate(
        id: j['id'] as String,
        number: j['number'] as String,
        ticketId: j['ticketId'] as String,
        orgId: j['orgId'] as String,
        charges: ChargeJson.decode(j['charges'] as Json),
        createdBy: j['createdBy'] as String,
        createdAt: dateOf(j['createdAt']),
        status: enumByName(ApprovalStatus.values, j['status']),
        decidedAt: dateOrNull(j['decidedAt']),
        note: j['note'] as String?,
      );

  static Json encode(Estimate e) => {
        'id': e.id,
        'number': e.number,
        'ticketId': e.ticketId,
        'orgId': e.orgId,
        'charges': ChargeJson.encode(e.charges),
        'createdBy': e.createdBy,
        'createdAt': e.createdAt.toIso8601String(),
        'status': e.status.name,
        'decidedAt': isoOrNull(e.decidedAt),
        'note': e.note,
      };
}
