import '../../domain/entities/client_org.dart';
import '../../domain/repositories/client_repository.dart';
import '../datasources/client_remote_datasource.dart';

class ClientRepositoryImpl implements ClientRepository {
  ClientRepositoryImpl(this._ds);
  final ClientRemoteDataSource _ds;

  @override
  Future<List<ClientOrg>> getAll() => _ds.orgs.list();
  @override
  Future<ClientOrg> getById(String id) => _ds.orgs.get(id);
  @override
  Future<ClientOrg> create(ClientOrg org) => _ds.orgs.create(org);
  @override
  Future<ClientOrg> update(ClientOrg org) => _ds.orgs.update(org.id, org);
}
