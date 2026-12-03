import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/attachment.dart';

abstract final class AttachmentJson {
  static Attachment decode(Json j) => Attachment(
        id: j['id'] as String,
        ownerType: enumByName(AttachmentOwner.values, j['ownerType']),
        ownerId: j['ownerId'] as String,
        ticketId: j['ticketId'] as String?,
        kind: enumByName(AttachmentKind.values, j['kind']),
        name: j['name'] as String,
        sizeKb: j['sizeKb'] as int,
        uploadedBy: j['uploadedBy'] as String,
        at: dateOf(j['at']),
        seed: j['seed'] as int,
      );

  static Json encode(Attachment a) => {
        'id': a.id,
        'ownerType': a.ownerType.name,
        'ownerId': a.ownerId,
        'ticketId': a.ticketId,
        'kind': a.kind.name,
        'name': a.name,
        'sizeKb': a.sizeKb,
        'uploadedBy': a.uploadedBy,
        'at': a.at.toIso8601String(),
        'seed': a.seed,
      };
}
