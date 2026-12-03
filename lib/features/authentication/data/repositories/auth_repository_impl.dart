import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/app_user_json.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._ds);
  final AuthRemoteDataSource _ds;

  @override
  Future<List<AppUser>> demoAccounts() async => [
        for (final j in await _ds.demoAccounts()) AppUserJson.decode(j),
      ];

  @override
  Future<AuthResult> login(String email, String password) async {
    final json = await _ds.login(email, password);
    final token = json['token'] as String;
    _ds.api.authToken = token;
    return AuthResult(token: token, user: AppUserJson.decode(Map<String, dynamic>.from(json['user'] as Map)));
  }

  @override
  Future<void> logout() async {
    try {
      await _ds.logout();
    } finally {
      _ds.api.authToken = null;
    }
  }

  @override
  Future<String> requestPasswordReset(String email) async =>
      (await _ds.forgotPassword(email))['message'] as String;

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) =>
      _ds.changePassword(currentPassword, newPassword);
}
