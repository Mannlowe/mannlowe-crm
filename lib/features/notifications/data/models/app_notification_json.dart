import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/app_notification.dart';

abstract final class AppNotificationJson {
  static AppNotification decode(Json j) => AppNotification(
        id: j['id'] as String,
        userId: j['userId'] as String,
        type: enumByName(NotificationType.values, j['type']),
        title: j['title'] as String,
        body: j['body'] as String,
        createdAt: dateOf(j['createdAt']),
        read: (j['read'] as bool?) ?? false,
        ticketId: j['ticketId'] as String?,
      );

  static Json encode(AppNotification n) => {
        'id': n.id,
        'userId': n.userId,
        'type': n.type.name,
        'title': n.title,
        'body': n.body,
        'createdAt': n.createdAt.toIso8601String(),
        'read': n.read,
        'ticketId': n.ticketId,
      };
}
