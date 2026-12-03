import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/user_role.dart';
import '../../domain/entities/app_user.dart';

abstract final class AppUserJson {
  static AppUser decode(Json j) => AppUser(
        id: j['id'] as String,
        name: j['name'] as String,
        email: j['email'] as String,
        phone: j['phone'] as String,
        roles: [for (final r in j['roles'] as List) enumByName(UserRole.values, r)],
        orgId: j['orgId'] as String?,
        title: (j['title'] as String?) ?? '',
        address: (j['address'] as String?) ?? '',
        photoSeed: j['photoSeed'] as int?,
        active: (j['active'] as bool?) ?? true,
      );

  static Json encode(AppUser u) => {
        'id': u.id,
        'name': u.name,
        'email': u.email,
        'phone': u.phone,
        'roles': [for (final r in u.roles) r.name],
        'orgId': u.orgId,
        'title': u.title,
        'address': u.address,
        'photoSeed': u.photoSeed,
        'active': u.active,
      };
}
