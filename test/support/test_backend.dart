import 'dart:io';

import 'package:fimer_care/app/app_services.dart';
import 'package:fimer_care/core/network/api_client.dart';
import 'package:fimer_care/core/utils/clock.dart';
import 'package:fimer_care/features/role_management/domain/entities/session.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/fixtures/local_api/local_backend.dart';

/// Boots the real in-app backend (JSON seed + shelf router) with no sockets,
/// no latency and no auth, and wires the production [AppServices] on top.
class TestBackend {
  TestBackend._(this.backend, this.api, this.services, this.clock);

  final LocalBackend backend;
  final ApiClient api;
  final AppServices services;
  final FixedClock clock;

  static Future<TestBackend> start({bool enforceAuth = false}) async {
    final backend = await LocalBackend.start(
      readAsset: (path) => File(path).readAsString(),
      preferLoopback: false,
      latency: Duration.zero,
      enforceAuth: enforceAuth,
    );
    final api = ApiClient(baseUri: backend.baseUri, httpClient: backend.client);
    final clock = FixedClock(kDemoEpoch);
    return TestBackend._(
      backend,
      api,
      AppServices(api: api, clock: clock),
      clock,
    );
  }

  /// A signed-in demo session for a seeded user, acting as [role].
  Future<Session> session(String userId, UserRole role) async =>
      Session(user: await services.users.getById(userId), activeRole: role);

  Future<void> close() => backend.close();
}
