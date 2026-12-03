import '../../domain/entities/call_request.dart';
import '../../domain/repositories/call_request_repository.dart';
import '../datasources/call_request_remote_datasource.dart';

class CallRequestRepositoryImpl implements CallRequestRepository {
  CallRequestRepositoryImpl(this._ds);
  final CallRequestRemoteDataSource _ds;

  @override
  Future<List<CallRequest>> getAll({String? requestedBy, String? ticketId, String? hostId}) =>
      _ds.calls.list(where: {'requestedBy': ?requestedBy, 'ticketId': ?ticketId, 'hostId': ?hostId});
  @override
  Future<CallRequest> getById(String id) => _ds.calls.get(id);
  @override
  Future<CallRequest> create(CallRequest c) => _ds.calls.create(c);
  @override
  Future<CallRequest> update(CallRequest c) => _ds.calls.update(c.id, c);
}
