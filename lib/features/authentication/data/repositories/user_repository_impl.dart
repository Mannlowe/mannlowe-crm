import '../../domain/entities/app_user.dart';
import '../../domain/repositories/user_repository.dart';
import '../datasources/user_remote_datasource.dart';

class UserRepositoryImpl implements UserRepository {
  UserRepositoryImpl(this._ds);
  final UserRemoteDataSource _ds;

  @override
  Future<List<AppUser>> getAll() => _ds.users.list();
  @override
  Future<AppUser> getById(String id) => _ds.users.get(id);
  @override
  Future<AppUser> create(AppUser user) => _ds.users.create(user);
  @override
  Future<AppUser> update(AppUser user) => _ds.users.update(user.id, user);
}
