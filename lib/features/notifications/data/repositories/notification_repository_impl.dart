import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_remote_datasource.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._ds);
  final NotificationRemoteDataSource _ds;

  @override
  Future<List<AppNotification>> getAll({String? userId}) => _ds.notifications.list(where: {'userId': ?userId});
  @override
  Future<AppNotification> create(AppNotification n) => _ds.notifications.create(n);
  @override
  Future<AppNotification> update(AppNotification n) => _ds.notifications.update(n.id, n);
}
