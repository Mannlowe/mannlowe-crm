import '../entities/client_org.dart';

abstract interface class ClientRepository {
  Future<List<ClientOrg>> getAll();
  Future<ClientOrg> getById(String id);
  Future<ClientOrg> create(ClientOrg org);
  Future<ClientOrg> update(ClientOrg org);
}
