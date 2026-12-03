import '../../../../core/errors/failures.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../role_management/domain/entities/session.dart';
import '../entities/app_user.dart';
import '../repositories/user_repository.dart';

/// Admin user management.
class ManageUsers {
  ManageUsers(this._users, this._audit, this._uow);
  final UserRepository _users;
  final RecordAudit _audit;
  final UnitOfWork _uow;

  Future<AppUser> create({
    required Session actor,
    required String name,
    required String email,
    required String phone,
    required List<UserRole> roles,
    String? orgId,
    String title = '',
  }) async {
    if (name.trim().length < 2) throw const ValidationFailure('Enter the user\'s full name.');
    final emailError = Validators.email(email);
    if (emailError != null) throw ValidationFailure(emailError);
    if (roles.isEmpty) throw const ValidationFailure('Assign at least one role.');
    if (roles.contains(UserRole.client) && orgId == null) throw const ValidationFailure('Client users must belong to an organisation.');
    final existing = await _users.getAll();
    if (existing.any((u) => u.email.toLowerCase() == email.trim().toLowerCase())) {
      throw const RuleViolation('A user with that email already exists.');
    }
    return _uow.run(() async {
      final user = await _users.create(AppUser(
        id: '',
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        roles: roles,
        orgId: orgId,
        title: title.trim(),
      ));
      await _audit(actor, 'user.created', 'user', user.id, newValue: roles.map((r) => r.label).join(', '));
      return user;
    });
  }

  Future<AppUser> update({
    required Session actor,
    required AppUser user,
    List<UserRole>? roles,
    bool? active,
    String? name,
    String? email,
    String? phone,
    String? title,
    String? orgId,
  }) async {
    if (roles != null && roles.isEmpty) throw const ValidationFailure('A user needs at least one role.');
    if (user.id == actor.user.id && active == false) throw const RuleViolation('You cannot deactivate your own account.');
    if (user.id == actor.user.id && roles != null && !roles.contains(UserRole.admin)) {
      throw const RuleViolation('You cannot remove your own administrator role.');
    }
    if (name != null && name.trim().length < 2) throw const ValidationFailure('Enter the user\'s full name.');
    if (email != null) {
      final emailError = Validators.email(email);
      if (emailError != null) throw ValidationFailure(emailError);
      final others = (await _users.getAll()).where((u) => u.id != user.id);
      if (others.any((u) => u.email.toLowerCase() == email.trim().toLowerCase())) {
        throw const RuleViolation('A user with that email already exists.');
      }
    }
    if ((roles ?? user.roles).contains(UserRole.client) && (orgId ?? user.orgId) == null) {
      throw const ValidationFailure('Client users must belong to an organisation.');
    }
    return _uow.run(() async {
      final updated = await _users.update(user.copyWith(
        roles: roles,
        active: active,
        name: name?.trim(),
        email: email?.trim(),
        phone: phone?.trim(),
        title: title?.trim(),
        orgId: orgId,
      ));
      await _audit(
        actor,
        active == false ? 'user.deactivated' : (active == true && !user.active ? 'user.reactivated' : 'user.updated'),
        'user',
        user.id,
        previousValue: user.roles.map((r) => r.label).join(', '),
        newValue: updated.roles.map((r) => r.label).join(', '),
      );
      return updated;
    });
  }
}
