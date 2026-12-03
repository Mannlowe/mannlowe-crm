import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/assignment.dart';
import '../models/assignment_json.dart';

class AssignmentRemoteDataSource {
  AssignmentRemoteDataSource(ApiClient api)
      : assignments = RemoteCollection(api, 'assignments', decode: AssignmentJson.decode, encode: AssignmentJson.encode);
  final RemoteCollection<Assignment> assignments;
}
