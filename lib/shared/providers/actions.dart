import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_services.dart';
import '../../core/errors/failures.dart';
import '../../core/widgets/sheets.dart';
import '../../features/role_management/domain/entities/session.dart';
import 'app_providers.dart';

/// The one door between screens and use cases.
///
/// Screens never mutate data themselves: they call [run] with a closure over
/// the use case they need. [run] supplies the services and the signed-in
/// actor, turns every [AppFailure] into a readable snackbar, and reports
/// success so the screen can pop or navigate.
///
/// ```dart
/// final ok = await ref.actions.run(
///   context,
///   (s, actor) => s.updateTicketStatus(actor: actor, ticketId: id, to: TicketStatus.cancelled, message: reason),
///   success: 'Request cancelled',
/// );
/// if (ok && context.mounted) context.pop();
/// ```
class Actions {
  Actions(this._ref);
  final Ref _ref;

  AppServices get services => _ref.read(servicesProvider);

  /// The signed-in user acting in their current role.
  Session get actor {
    final session = _ref.read(sessionProvider);
    if (session == null) throw const SessionExpiredFailure('Please sign in to continue.');
    return session;
  }

  /// Runs [body]; returns true on success, false after showing the failure.
  Future<bool> run(
    BuildContext context,
    Future<Object?> Function(AppServices services, Session actor) body, {
    String? success,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await body(services, actor);
      if (success != null) AppSnack.showOn(messenger, success);
      return true;
    } on SessionExpiredFailure {
      return false; // the router is already taking the user back to sign-in
    } on AppFailure catch (failure) {
      AppSnack.showOn(messenger, failure.message, isError: true);
      return false;
    } catch (error, stack) {
      debugPrint('Action failed: $error\n$stack');
      AppSnack.showOn(messenger, 'Something went wrong. Please try again.', isError: true);
      return false;
    }
  }

  /// Like [run] but hands back the use case's result (null when it failed).
  Future<T?> call<T>(
    BuildContext context,
    Future<T> Function(AppServices services, Session actor) body, {
    String? success,
  }) async {
    T? result;
    final ok = await run(context, (s, a) async => result = await body(s, a), success: success);
    return ok ? result : null;
  }
}

final actionsProvider = Provider<Actions>(Actions.new);
