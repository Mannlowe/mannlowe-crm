import '../entities/app_user.dart';

abstract interface class UserRepository {
  Future<List<AppUser>> getAll();
  Future<AppUser> getById(String id);
  Future<AppUser> create(AppUser user);
  Future<AppUser> update(AppUser user);
}
