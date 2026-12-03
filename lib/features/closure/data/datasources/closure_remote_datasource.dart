import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/closure_report.dart';
import '../models/closure_report_json.dart';

class ClosureRemoteDataSource {
  ClosureRemoteDataSource(ApiClient api)
      : reports = RemoteCollection(
          api,
          'closures',
          idField: 'ticketId',
          decode: ClosureReportJson.decode,
          encode: ClosureReportJson.encode,
        );
  final RemoteCollection<ClosureReport> reports;
}
