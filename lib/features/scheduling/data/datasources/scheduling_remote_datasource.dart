import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/visit.dart';
import '../models/visit_json.dart';

class SchedulingRemoteDataSource {
  SchedulingRemoteDataSource(ApiClient api)
      : visits = RemoteCollection(api, 'visits', decode: VisitJson.decode, encode: VisitJson.encode);
  final RemoteCollection<Visit> visits;
}
