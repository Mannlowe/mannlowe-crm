import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_helpers.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this.api);
  final ApiClient api;

  Future<List<Json>> demoAccounts() => api.getList('auth/demo-accounts');
  Future<Json> login(String email, String password) => api.post('auth/login', {'email': email, 'password': password});
  Future<void> logout() async => api.post('auth/logout', {});
  Future<Json> forgotPassword(String email) => api.post('auth/forgot-password', {'email': email});
  Future<void> changePassword(String current, String next) async =>
      api.post('auth/change-password', {'currentPassword': current, 'newPassword': next});
}
