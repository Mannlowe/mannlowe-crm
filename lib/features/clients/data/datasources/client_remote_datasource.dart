import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/client_org.dart';
import '../models/client_org_json.dart';

class ClientRemoteDataSource {
  ClientRemoteDataSource(ApiClient api)
      : orgs = RemoteCollection(api, 'organizations', decode: ClientOrgJson.decode, encode: ClientOrgJson.encode);
  final RemoteCollection<ClientOrg> orgs;
}
