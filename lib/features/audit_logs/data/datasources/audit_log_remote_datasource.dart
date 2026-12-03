import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/audit_event.dart';
import '../models/audit_event_json.dart';

class AuditLogRemoteDataSource {
  AuditLogRemoteDataSource(ApiClient api)
      : events = RemoteCollection(api, 'audit-logs', decode: AuditEventJson.decode, encode: AuditEventJson.encode);
  final RemoteCollection<AuditEvent> events;
}
