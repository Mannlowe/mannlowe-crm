import '../entities/app_user.dart';

class AuthResult {
  const AuthResult({required this.token, required this.user});
  final String token;
  final AppUser user;
}

abstract interface class AuthRepository {
  /// Public directory behind the demo sign-in screen (no credentials included).
  Future<List<AppUser>> demoAccounts();

  /// Throws AuthFailure on wrong credentials / disabled account.
  Future<AuthResult> login(String email, String password);
  Future<void> logout();

  /// Returns the (demo) confirmation message.
  Future<String> requestPasswordReset(String email);
  Future<void> changePassword({required String currentPassword, required String newPassword});
}
