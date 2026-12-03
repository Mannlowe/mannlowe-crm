import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/attachment.dart';
import '../models/attachment_json.dart';

class AttachmentRemoteDataSource {
  AttachmentRemoteDataSource(ApiClient api)
      : attachments = RemoteCollection(api, 'attachments', decode: AttachmentJson.decode, encode: AttachmentJson.encode);
  final RemoteCollection<Attachment> attachments;
}
