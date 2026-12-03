import '../../../../shared/enums/user_role.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.roles,
    this.orgId,
    this.title = '',
    this.address = '',
    this.photoSeed,
    this.active = true,
  }) : assert(roles.length > 0);

  final String id;
  final String name;
  final String email;
  final String phone;

  /// A user may hold several roles and switch between them.
  final List<UserRole> roles;

  /// Set for client users: the organisation they belong to.
  final String? orgId;
  final String title;
  final String address;

  /// Mock profile photo: picks a preset avatar colour (no real images).
  final int? photoSeed;
  final bool active;

  bool get isMultiRole => roles.length > 1;
  UserRole get primaryRole => roles.first;
  bool hasRole(UserRole r) => roles.contains(r);

  AppUser copyWith({
    String? name,
    String? email,
    String? phone,
    List<UserRole>? roles,
    bool? active,
    String? title,
    String? address,
    int? photoSeed,
    String? orgId,
  }) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        roles: roles ?? this.roles,
        orgId: orgId ?? this.orgId,
        title: title ?? this.title,
        address: address ?? this.address,
        photoSeed: photoSeed ?? this.photoSeed,
        active: active ?? this.active,
      );
}
