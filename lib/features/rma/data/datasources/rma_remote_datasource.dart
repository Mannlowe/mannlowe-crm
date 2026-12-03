import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/rma_request.dart';
import '../models/rma_request_json.dart';

class RmaRemoteDataSource {
  RmaRemoteDataSource(ApiClient api)
      : requests = RemoteCollection(api, 'rma', decode: RmaRequestJson.decode, encode: RmaRequestJson.encode);
  final RemoteCollection<RmaRequest> requests;
}
