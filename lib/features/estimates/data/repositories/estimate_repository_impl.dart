import '../../domain/entities/estimate.dart';
import '../../domain/repositories/estimate_repository.dart';
import '../datasources/estimate_remote_datasource.dart';

class EstimateRepositoryImpl implements EstimateRepository {
  EstimateRepositoryImpl(this._ds);
  final EstimateRemoteDataSource _ds;

  @override
  Future<List<Estimate>> getAll({String? orgId, String? ticketId}) =>
      _ds.estimates.list(where: {'orgId': ?orgId, 'ticketId': ?ticketId});
  @override
  Future<Estimate> getById(String id) => _ds.estimates.get(id);
  @override
  Future<Estimate> create(Estimate e) => _ds.estimates.create(e);
  @override
  Future<Estimate> update(Estimate e) => _ds.estimates.update(e.id, e);
}
