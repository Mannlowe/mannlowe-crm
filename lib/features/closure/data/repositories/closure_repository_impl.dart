import '../../domain/entities/closure_report.dart';
import '../../domain/repositories/closure_repository.dart';
import '../datasources/closure_remote_datasource.dart';

class ClosureRepositoryImpl implements ClosureRepository {
  ClosureRepositoryImpl(this._ds);
  final ClosureRemoteDataSource _ds;

  @override
  Future<List<ClosureReport>> getAll() => _ds.reports.list();
  @override
  Future<ClosureReport?> forTicket(String ticketId) => _ds.reports.find(ticketId);

  @override
  Future<ClosureReport> save(ClosureReport r) async {
    final existing = await _ds.reports.find(r.ticketId);
    return existing == null ? _ds.reports.create(r) : _ds.reports.update(r.ticketId, r);
  }
}
