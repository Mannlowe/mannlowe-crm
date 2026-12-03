import '../../domain/entities/visit.dart';
import '../../domain/repositories/scheduling_repository.dart';
import '../datasources/scheduling_remote_datasource.dart';

class SchedulingRepositoryImpl implements SchedulingRepository {
  SchedulingRepositoryImpl(this._ds);
  final SchedulingRemoteDataSource _ds;

  @override
  Future<List<Visit>> getVisits({String? ticketId, String? technicianId}) => _ds.visits.list(where: {
        'ticketId': ?ticketId,
        'technicianId': ?technicianId,
      });
  @override
  Future<Visit> create(Visit v) => _ds.visits.create(v);
  @override
  Future<Visit> update(Visit v) => _ds.visits.update(v.id, v);
}
