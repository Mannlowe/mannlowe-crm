import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/rma_request.dart';

abstract final class RmaRequestJson {
  static RmaRequest decode(Json j) => RmaRequest(
        id: j['id'] as String,
        number: j['number'] as String,
        ticketId: j['ticketId'] as String,
        assetId: j['assetId'] as String,
        partId: j['partId'] as String,
        quantity: j['quantity'] as int,
        reason: j['reason'] as String,
        requestedBy: j['requestedBy'] as String,
        createdAt: dateOf(j['createdAt']),
        remarks: (j['remarks'] as String?) ?? '',
        status: enumByName(RmaStatus.values, j['status']),
        decidedBy: j['decidedBy'] as String?,
        decisionNote: j['decisionNote'] as String?,
      );

  static Json encode(RmaRequest r) => {
        'id': r.id,
        'number': r.number,
        'ticketId': r.ticketId,
        'assetId': r.assetId,
        'partId': r.partId,
        'quantity': r.quantity,
        'reason': r.reason,
        'requestedBy': r.requestedBy,
        'createdAt': r.createdAt.toIso8601String(),
        'remarks': r.remarks,
        'status': r.status.name,
        'decidedBy': r.decidedBy,
        'decisionNote': r.decisionNote,
      };
}
