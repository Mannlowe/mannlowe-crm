import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_services.dart';
import '../../core/errors/failures.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/clock.dart';
import '../../features/authentication/domain/entities/app_user.dart';
import '../../features/role_management/domain/entities/session.dart';
import '../enums/user_role.dart';
import '../fixtures/demo_credentials.dart';
import '../fixtures/local_api/local_backend.dart';
import '../models/app_data.dart';

// ---------------------------------------------------------------- plumbing

/// Overridden in bootstrap with the client that talks to the local API.
final apiClientProvider = Provider<ApiClient>(
  (ref) => throw UnimplementedError('apiClientProvider must be overridden at startup'),
);

/// Overridden in bootstrap; only the Local API console reads it.
final localBackendProvider = Provider<LocalBackend>(
  (ref) => throw UnimplementedError('localBackendProvider must be overridden at startup'),
);

final clockProvider = Provider<Clock>((ref) => DemoClock());

/// Repositories + use cases, built once from the API client.
///
/// Wires the two cross-cutting hooks of [ApiClient]:
///  * a successful write bumps [dataRevisionProvider] so every screen refreshes;
///  * a rejected token signs the user out with a "session expired" notice.
final servicesProvider = Provider<AppServices>((ref) {
  final api = ref.watch(apiClientProvider);
  final services = AppServices(api: api, clock: ref.watch(clockProvider));
  api.onMutation = () => ref.read(dataRevisionProvider.notifier).bump();
  api.onSessionExpired = (_) => ref.read(sessionProvider.notifier).expire();
  ref.onDispose(() {
    api.onMutation = null;
    api.onSessionExpired = null;
  });
  return services;
});

// ----------------------------------------------------------------- session

/// Bumped after every successful write; [appDataProvider] reloads on change.
class DataRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final dataRevisionProvider = NotifierProvider<DataRevision, int>(DataRevision.new);

/// A one-line message shown on the sign-in screen (session expired, signed out, demo reset).
final sessionNoticeProvider = NotifierProvider<SessionNotice, String?>(SessionNotice.new);

class SessionNotice extends Notifier<String?> {
  @override
  String? build() => null;

  void show(String message) => state = message;
  void clear() => state = null;
}

/// The signed-in demo user and the role they are acting as (null = signed out).
///
/// The router redirects on this value, so signing out or an expired session
/// always lands on the login screen.
class SessionController extends Notifier<Session?> {
  @override
  Session? build() => null;

  /// Signs in against the local API. Throws [AppFailure] (shown by the form).
  Future<Session> signIn(String email, String password) async {
    final result = await ref.read(servicesProvider).signIn(email: email, password: password);
    final session = Session(user: result.user, activeRole: result.user.primaryRole);
    ref.read(sessionNoticeProvider.notifier).clear();
    state = session;
    return session;
  }

  /// One-tap demo sign-in for a seeded account.
  Future<Session> signInDemo(AppUser user) => signIn(user.email, kDemoPassword);

  /// Multi-role users (e.g. a manager who is also a supervisor) switch role in place.
  void switchRole(UserRole role) {
    final s = state;
    if (s == null || !s.user.hasRole(role) || s.activeRole == role) return;
    state = s.copyWith(activeRole: role);
  }

  /// Picks up edits to the signed-in user's own profile.
  void syncUser(AppUser fresh) {
    final s = state;
    if (s == null || s.user.id != fresh.id || identical(s.user, fresh)) return;
    state = s.copyWith(user: fresh);
  }

  Future<void> signOut() async {
    try {
      await ref.read(servicesProvider).auth.logout();
    } catch (_) {
      // Signing out must always succeed locally.
    }
    state = null;
  }

  /// The server rejected the token (expired or cleared by a demo reset).
  void expire() {
    if (state == null) return;
    ref.read(sessionNoticeProvider.notifier).show('Your session has expired. Please sign in again.');
    ref.read(apiClientProvider).authToken = null;
    state = null;
  }
}

final sessionProvider = NotifierProvider<SessionController, Session?>(SessionController.new);

// -------------------------------------------------------------------- data

/// Everything the signed-in user's screens show, fetched from the local API
/// and refreshed after every write. While a refresh is running the previous
/// snapshot stays available through `.value`, so screens never flash empty.
final appDataProvider = FutureProvider<AppData>((ref) async {
  ref.watch(dataRevisionProvider);
  final userId = ref.watch(sessionProvider.select((s) => s?.user.id));
  final services = ref.watch(servicesProvider);
  final session = ref.read(sessionProvider);
  if (userId == null || session == null) return AppData.empty(services.clock.now());
  return AppData.load(services, session: session);
});
