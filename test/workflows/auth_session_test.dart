import 'package:fimer_care/core/errors/failures.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_backend.dart';

void main() {
  late TestBackend t;
  setUp(() async => t = await TestBackend.start(enforceAuth: true));
  tearDown(() => t.close());

  test('every data endpoint requires a session', () async {
    expect(t.services.tickets.getAll(), throwsA(isA<SessionExpiredFailure>()));
  });

  test('the demo sign-in directory is public and never carries a credential', () async {
    final accounts = await t.services.auth.demoAccounts();
    expect(accounts, hasLength(20));
    for (final role in UserRole.values) {
      expect(accounts.where((a) => a.hasRole(role)), isNotEmpty, reason: '$role needs a demo account');
    }
    // The raw payload must not leak passwords.
    final raw = await t.api.getList('auth/demo-accounts');
    expect(raw.every((r) => !r.keys.any((k) => k.toLowerCase().contains('pass'))), isTrue);
  });

  test('login with the demo password signs in and unlocks the API', () async {
    final result = await t.services.signIn(
      email: 'priya.menon@fimer-care.example',
      password: 'Demo@123',
    );
    expect(result.user.id, 'u-m01');
    expect(result.user.hasRole(UserRole.manager), isTrue);
    expect(t.api.authToken, isNotNull);
    expect(await t.services.tickets.getAll(), hasLength(30));
  });

  test(
    'wrong passwords and unknown users are rejected without leaking which was wrong',
    () async {
      final wrong = t.services.signIn(
        email: 'priya.menon@fimer-care.example',
        password: 'nope-nope1',
      );
      await expectLater(
        wrong,
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            contains('Incorrect email or password'),
          ),
        ),
      );
      final unknown = t.services.signIn(
        email: 'ghost@fimer-care.example',
        password: 'Demo@123',
      );
      await expectLater(
        unknown,
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            contains('Incorrect email or password'),
          ),
        ),
      );
      expect(
        t.services.signIn(email: 'not-an-email', password: 'x'),
        throwsA(isA<ValidationFailure>()),
      );
    },
  );

  test(
    'an expired session is reported once and the token stops working',
    () async {
      await t.services.signIn(
        email: 'priya.menon@fimer-care.example',
        password: 'Demo@123',
      );
      SessionExpiredFailure? seen;
      t.api.onSessionExpired = (f) => seen = f;
      await t.services.demo.expireSessions();
      await expectLater(
        t.services.tickets.getAll(),
        throwsA(isA<SessionExpiredFailure>()),
      );
      expect(seen, isNotNull);
      // Signing in again restores access.
      await t.services.signIn(
        email: 'priya.menon@fimer-care.example',
        password: 'Demo@123',
      );
      expect(await t.services.tickets.getAll(), isNotEmpty);
    },
  );

  test('a mobile number works as the sign-in id too', () async {
    final result = await t.services.signIn(email: '+91 98200 20000', password: 'Demo@123');
    expect(result.user.id, 'u-c01');
    await expectLater(t.services.signIn(email: '12345', password: 'Demo@123'), throwsA(isA<ValidationFailure>()));
  });

  test('change password validates, then replaces the credential', () async {
    final result = await t.services.signIn(
      email: 'neha.gupta@fimer-care.example',
      password: 'Demo@123',
    );
    final session = await t.session(result.user.id, UserRole.supervisor);

    Future<void> change(String cur, String next, [String? confirm]) =>
        t.services.changePassword(
          actor: session,
          currentPassword: cur,
          newPassword: next,
          confirmPassword: confirm ?? next,
        );

    await expectLater(
      change('Demo@123', 'short1'),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      change('Demo@123', 'abcdefgh'),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      change('Demo@123', 'Better@456', 'Mismatch@456'),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      change('Wrong@123', 'Better@456'),
      throwsA(isA<AuthFailure>()),
    );

    await change('Demo@123', 'Better@456');
    await t.services.auth.logout();
    await expectLater(
      t.services.signIn(
        email: 'neha.gupta@fimer-care.example',
        password: 'Demo@123',
      ),
      throwsA(isA<AuthFailure>()),
    );
    final again = await t.services.signIn(
      email: 'neha.gupta@fimer-care.example',
      password: 'Better@456',
    );
    expect(again.user.id, 'u-s01');
  });

  test(
    'forgot password confirms generically and leaves the password unchanged (demo)',
    () async {
      final message = await t.services.requestPasswordReset(
        'priya.menon@fimer-care.example',
      );
      expect(message, contains('Demo'));
      final unknown = await t.services.requestPasswordReset(
        'ghost@fimer-care.example',
      );
      expect(
        unknown.replaceAll('ghost@fimer-care.example', '<email>'),
        message.replaceAll('priya.menon@fimer-care.example', '<email>'),
        reason: 'must not reveal whether the account exists',
      );
      await t.services.signIn(
        email: 'priya.menon@fimer-care.example',
        password: 'Demo@123',
      );
    },
  );

  test('deactivated accounts cannot sign in', () async {
    await t.services.signIn(
      email: 'rahul.verma@fimer-care.example',
      password: 'Demo@123',
    );
    final admin = await t.session('u-a01', UserRole.admin);
    final tech = await t.services.users.getById('u-t07');
    await t.services.manageUsers.update(
      actor: admin,
      user: tech,
      active: false,
    );
    await t.services.auth.logout();
    await expectLater(
      t.services.signIn(email: tech.email, password: 'Demo@123'),
      throwsA(isA<AuthFailure>()),
    );
  });
}
