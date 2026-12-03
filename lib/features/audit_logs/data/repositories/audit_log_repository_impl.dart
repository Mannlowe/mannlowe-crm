import '../../domain/entities/audit_event.dart';
import '../../domain/repositories/audit_log_repository.dart';
import '../datasources/audit_log_remote_datasource.dart';

class AuditLogRepositoryImpl implements AuditLogRepository {
  AuditLogRepositoryImpl(this._ds);
  final AuditLogRemoteDataSource _ds;

  @override
  Future<List<AuditEvent>> getAll() => _ds.events.list();
  @override
  Future<AuditEvent> append(AuditEvent e) => _ds.events.create(e);
}
