import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/call_request.dart';
import '../models/call_request_json.dart';

class CallRequestRemoteDataSource {
  CallRequestRemoteDataSource(ApiClient api)
      : calls = RemoteCollection(api, 'call-requests', decode: CallRequestJson.decode, encode: CallRequestJson.encode);
  final RemoteCollection<CallRequest> calls;
}
