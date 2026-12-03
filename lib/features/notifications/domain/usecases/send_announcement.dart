import '../../../../core/errors/failures.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../role_management/domain/entities/session.dart';
import 'notify_users.dart';

/// "System announcements" (KT 8.16): an administrator sends a notice to
/// everyone, or to the people holding the chosen roles.
class SendAnnouncement {
  SendAnnouncement(this._notify, this._audit, this._uow);
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final UnitOfWork _uow;

  /// Returns the number of recipients.
  Future<int> call({
    required Session actor,
    required String title,
    required String message,
    Set<UserRole> audience = const {},
  }) async {
    if (actor.activeRole != UserRole.admin) throw const RuleViolation('Only an administrator can send announcements.');
    if (title.trim().length < 3) throw const ValidationFailure('Give the announcement a title.');
    if (message.trim().length < 5) throw const ValidationFailure('Write the announcement message.');
    final recipients = await _notify.idsWithRole(audience.isEmpty ? UserRole.values : audience);
    await _uow.run(() async {
      await _notify(userIds: recipients, type: NotificationType.system, title: title.trim(), body: message.trim());
      await _audit(actor, 'announcement.sent', 'announcement', 'all', newValue: title.trim(), remarks: '${recipients.length} recipients');
    });
    return recipients.length;
  }
}
