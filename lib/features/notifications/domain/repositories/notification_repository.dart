import '../entities/app_notification.dart';

abstract interface class NotificationRepository {
  Future<List<AppNotification>> getAll({String? userId});
  Future<AppNotification> create(AppNotification notification);
  Future<AppNotification> update(AppNotification notification);
}
