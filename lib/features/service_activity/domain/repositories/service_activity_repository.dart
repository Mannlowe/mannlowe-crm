import '../entities/evidence.dart';
import '../entities/job_expense.dart';
import '../entities/work_log.dart';

abstract interface class ServiceActivityRepository {
  Future<List<WorkLog>> getWorkLogs({String? ticketId, String? technicianId});
  Future<WorkLog> addWorkLog(WorkLog log);

  Future<List<Evidence>> getEvidence({String? ticketId});
  Future<Evidence> addEvidence(Evidence evidence);

  Future<List<JobExpense>> getExpenses({String? ticketId, String? technicianId});
  Future<JobExpense> addExpense(JobExpense expense);
  Future<JobExpense> updateExpense(JobExpense expense);
}
