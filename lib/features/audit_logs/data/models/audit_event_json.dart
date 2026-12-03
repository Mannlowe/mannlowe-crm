import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities/audit_event.dart';

abstract final class AuditEventJson {
  static AuditEvent decode(Json j) => AuditEvent(
        id: j['id'] as String,
        actorId: j['actorId'] as String,
        actorName: j['actorName'] as String,
        actorRole: j['actorRole'] as String,
        action: j['action'] as String,
        entityType: j['entityType'] as String,
        entityId: j['entityId'] as String,
        at: dateOf(j['at']),
        previousValue: j['previousValue'] as String?,
        newValue: j['newValue'] as String?,
        remarks: j['remarks'] as String?,
      );

  static Json encode(AuditEvent e) => {
        'id': e.id,
        'actorId': e.actorId,
        'actorName': e.actorName,
        'actorRole': e.actorRole,
        'action': e.action,
        'entityType': e.entityType,
        'entityId': e.entityId,
        'at': e.at.toIso8601String(),
        'previousValue': e.previousValue,
        'newValue': e.newValue,
        'remarks': e.remarks,
      };
}
