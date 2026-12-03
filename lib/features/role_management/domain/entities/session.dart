import '../../../../shared/enums/user_role.dart';
import '../../../authentication/domain/entities/app_user.dart';

/// The signed-in demo user plus the role they are currently acting as.
class Session {
  const Session({required this.user, required this.activeRole});
  final AppUser user;
  final UserRole activeRole;

  Session copyWith({AppUser? user, UserRole? activeRole}) =>
      Session(user: user ?? this.user, activeRole: activeRole ?? this.activeRole);
}
