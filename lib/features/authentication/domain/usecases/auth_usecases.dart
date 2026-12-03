import '../../../../core/errors/failures.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../core/utils/validators.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../role_management/domain/entities/session.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';
import '../repositories/user_repository.dart';

class SignIn {
  SignIn(this._auth);
  final AuthRepository _auth;

  Future<AuthResult> call({required String email, required String password}) async {
    final idError = Validators.emailOrPhone(email);
    if (idError != null) throw ValidationFailure(idError);
    if (password.isEmpty) throw const ValidationFailure('Enter your password.');
    return _auth.login(email.trim(), password);
  }
}

class RequestPasswordReset {
  RequestPasswordReset(this._auth);
  final AuthRepository _auth;

  Future<String> call(String email) async {
    final emailError = Validators.email(email);
    if (emailError != null) throw ValidationFailure(emailError);
    return _auth.requestPasswordReset(email.trim());
  }
}

class ChangePassword {
  ChangePassword(this._auth, this._audit);
  final AuthRepository _auth;
  final RecordAudit _audit;

  Future<void> call({
    required Session actor,
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (currentPassword.isEmpty) throw const ValidationFailure('Enter your current password.');
    if (newPassword.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(newPassword) || !RegExp(r'\d').hasMatch(newPassword)) {
      throw const ValidationFailure('Use at least 8 characters with a letter and a number.');
    }
    if (newPassword == currentPassword) throw const ValidationFailure('Choose a password you have not used just now.');
    if (newPassword != confirmPassword) throw const ValidationFailure('The two passwords do not match.');
    await _auth.changePassword(currentPassword: currentPassword, newPassword: newPassword);
    await _audit(actor, 'user.password_changed', 'user', actor.user.id);
  }
}

/// A user edits their own contact details.
class UpdateProfile {
  UpdateProfile(this._users, this._uow);
  final UserRepository _users;
  final UnitOfWork _uow;

  Future<AppUser> call({required Session actor, required String name, required String phone, String? address, int? photoSeed}) async {
    if (name.trim().length < 2) throw const ValidationFailure('Enter your full name.');
    if (phone.trim().length < 8) throw const ValidationFailure('Enter a valid phone number.');
    return _uow.run(() => _users.update(actor.user.copyWith(name: name.trim(), phone: phone.trim(), address: address?.trim(), photoSeed: photoSeed)));
  }
}
