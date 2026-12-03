import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/attachment.dart';
import '../../domain/repositories/attachment_repository.dart';
import '../datasources/attachment_remote_datasource.dart';

class AttachmentRepositoryImpl implements AttachmentRepository {
  AttachmentRepositoryImpl(this._ds);
  final AttachmentRemoteDataSource _ds;

  @override
  Future<List<Attachment>> getAll({String? ticketId, AttachmentOwner? ownerType, String? ownerId}) =>
      _ds.attachments.list(where: {'ticketId': ?ticketId, 'ownerType': ?ownerType?.name, 'ownerId': ?ownerId});
  @override
  Future<Attachment> create(Attachment a) => _ds.attachments.create(a);
  @override
  Future<void> delete(String id) => _ds.attachments.remove(id);
}
