import '../../domain/entities/evidence.dart';
import '../../domain/entities/job_expense.dart';
import '../../domain/entities/work_log.dart';
import '../../domain/repositories/service_activity_repository.dart';
import '../datasources/service_activity_remote_datasource.dart';

class ServiceActivityRepositoryImpl implements ServiceActivityRepository {
  ServiceActivityRepositoryImpl(this._ds);
  final ServiceActivityRemoteDataSource _ds;

  @override
  Future<List<WorkLog>> getWorkLogs({String? ticketId, String? technicianId}) =>
      _ds.workLogs.list(where: {'ticketId': ?ticketId, 'technicianId': ?technicianId});
  @override
  Future<WorkLog> addWorkLog(WorkLog log) => _ds.workLogs.create(log);

  @override
  Future<List<Evidence>> getEvidence({String? ticketId}) => _ds.evidence.list(where: {'ticketId': ?ticketId});
  @override
  Future<Evidence> addEvidence(Evidence e) => _ds.evidence.create(e);

  @override
  Future<List<JobExpense>> getExpenses({String? ticketId, String? technicianId}) =>
      _ds.expenses.list(where: {'ticketId': ?ticketId, 'technicianId': ?technicianId});
  @override
  Future<JobExpense> addExpense(JobExpense e) => _ds.expenses.create(e);
  @override
  Future<JobExpense> updateExpense(JobExpense e) => _ds.expenses.update(e.id, e);
}
