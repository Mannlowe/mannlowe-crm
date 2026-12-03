import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/app_notification.dart';
import '../models/app_notification_json.dart';

class NotificationRemoteDataSource {
  NotificationRemoteDataSource(ApiClient api)
      : notifications = RemoteCollection(
          api,
          'notifications',
          decode: AppNotificationJson.decode,
          encode: AppNotificationJson.encode,
        );
  final RemoteCollection<AppNotification> notifications;
}
