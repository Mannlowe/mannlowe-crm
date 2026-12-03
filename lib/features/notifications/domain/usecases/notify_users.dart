import '../../../../core/utils/clock.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../authentication/domain/repositories/user_repository.dart';
import '../entities/app_notification.dart';
import '../repositories/notification_repository.dart';

/// Creates notification records for a set of recipients.
class NotifyUsers {
  NotifyUsers(this._repo, this._users, this._clock);
  final NotificationRepository _repo;
  final UserRepository _users;
  final Clock _clock;

  Future<void> call({
    required Iterable<String> userIds,
    required NotificationType type,
    required String title,
    required String body,
    String? ticketId,
  }) async {
    final now = _clock.now();
    await Future.wait([
      for (final id in userIds.toSet())
        _repo.create(AppNotification(
          id: '',
          userId: id,
          type: type,
          title: title,
          body: body,
          createdAt: now,
          ticketId: ticketId,
        )),
    ]);
  }

  /// Active users holding any of [roles].
  Future<List<String>> idsWithRole(Iterable<UserRole> roles) async {
    final all = await _users.getAll();
    return [
      for (final u in all)
        if (u.active && u.roles.any(roles.contains)) u.id,
    ];
  }

  /// Active client users belonging to organisation [orgId].
  Future<List<String>> idsInOrg(String orgId) async {
    final all = await _users.getAll();
    return [
      for (final u in all)
        if (u.active && u.orgId == orgId) u.id,
    ];
  }
}
