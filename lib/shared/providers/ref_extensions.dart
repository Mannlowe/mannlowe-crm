import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_services.dart';
import '../../core/permissions/permission.dart';
import '../../features/role_management/domain/entities/session.dart';
import '../models/app_data.dart';
import 'actions.dart';
import 'app_providers.dart';

/// Short, readable access to the shared providers from any `ConsumerWidget`.
///
/// `data` / `session` watch, so the screen rebuilds when they change.
/// They are only valid below the role shells / `AppDataGate`, which guarantee
/// the first snapshot has loaded.
extension AppRef on WidgetRef {
  /// Latest snapshot of everything the signed-in user can see.
  AppData get data => watch(appDataProvider).requireValue;

  /// Signed-in user + active role (never null below the gate).
  Session get session => watch(sessionProvider)!;

  /// Repositories and use cases (read-only access; use [actions] to run one).
  AppServices get services => read(servicesProvider);

  Actions get actions => read(actionsProvider);

  /// Does the active role include [permission]? (UI-level check only.)
  bool can(Permission permission) => data.can(session, permission);

  /// Pull-to-refresh: reload everything from the local API.
  Future<void> refreshData() async {
    read(dataRevisionProvider.notifier).bump();
    await read(appDataProvider.future);
  }
}
