import '../../../../shared/enums/user_role.dart';
import '../../../../shared/models/app_data.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../role_management/domain/entities/session.dart';

/// Who the signed-in user may start a chat with. Clients talk to their account
/// manager, supervisors and the engineers on their tickets; staff talk to each
/// other and to clients in their scope.
List<AppUser> chatContacts(AppData d, Session s) {
  final me = s.user;
  bool allowed(AppUser u) {
    if (u.id == me.id || !u.active) return false;
    switch (s.activeRole) {
      case UserRole.client:
        final engineers = d.ticketsFor(s).map((t) => d.assignedTechnician(t.id)?.id).whereType<String>().toSet();
        return u.hasRole(UserRole.supervisor) || d.org(me.orgId)?.managerId == u.id || engineers.contains(u.id);
      case UserRole.technician:
        final clients = d.ticketsFor(s).map((t) => t.createdBy).toSet();
        return !u.hasRole(UserRole.client) || clients.contains(u.id);
      case UserRole.manager:
        return !u.hasRole(UserRole.client) || d.canSeeOrg(s, u.orgId ?? '');
      case UserRole.supervisor || UserRole.admin:
        return true;
    }
  }

  return d.users.where(allowed).toList()..sort((a, b) => a.name.compareTo(b.name));
}
