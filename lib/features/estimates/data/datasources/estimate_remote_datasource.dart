import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/estimate.dart';
import '../models/estimate_json.dart';

class EstimateRemoteDataSource {
  EstimateRemoteDataSource(ApiClient api)
      : estimates = RemoteCollection(api, 'estimates', decode: EstimateJson.decode, encode: EstimateJson.encode);
  final RemoteCollection<Estimate> estimates;
}
