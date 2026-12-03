import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/evidence.dart';
import '../../domain/entities/job_expense.dart';
import '../../domain/entities/work_log.dart';
import '../models/service_activity_json.dart';

class ServiceActivityRemoteDataSource {
  ServiceActivityRemoteDataSource(ApiClient api)
      : workLogs = RemoteCollection(api, 'work-logs', decode: WorkLogJson.decode, encode: WorkLogJson.encode),
        evidence = RemoteCollection(api, 'evidence', decode: EvidenceJson.decode, encode: EvidenceJson.encode),
        expenses = RemoteCollection(api, 'expenses', decode: JobExpenseJson.decode, encode: JobExpenseJson.encode);
  final RemoteCollection<WorkLog> workLogs;
  final RemoteCollection<Evidence> evidence;
  final RemoteCollection<JobExpense> expenses;
}
