import '../../domain/entities/rma_request.dart';
import '../../domain/repositories/rma_repository.dart';
import '../datasources/rma_remote_datasource.dart';

class RmaRepositoryImpl implements RmaRepository {
  RmaRepositoryImpl(this._ds);
  final RmaRemoteDataSource _ds;

  @override
  Future<List<RmaRequest>> getAll({String? ticketId}) => _ds.requests.list(where: {'ticketId': ?ticketId});
  @override
  Future<RmaRequest> create(RmaRequest r) => _ds.requests.create(r);
  @override
  Future<RmaRequest> update(RmaRequest r) => _ds.requests.update(r.id, r);
}
