import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/technician_profile.dart';
import '../models/technician_profile_json.dart';

class WorkforceRemoteDataSource {
  WorkforceRemoteDataSource(ApiClient api)
      : profiles = RemoteCollection(
          api,
          'technicians',
          idField: 'userId',
          decode: TechnicianProfileJson.decode,
          encode: TechnicianProfileJson.encode,
        );
  final RemoteCollection<TechnicianProfile> profiles;
}
