import '../../../../shared/enums/workflow_enums.dart';
import '../entities/attachment.dart';

abstract interface class AttachmentRepository {
  Future<List<Attachment>> getAll({String? ticketId, AttachmentOwner? ownerType, String? ownerId});
  Future<Attachment> create(Attachment attachment);
  Future<void> delete(String id);
}
