import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_spacing.dart';
import '../../shared/providers/app_providers.dart';
import 'feedback_states.dart';
import 'sheets.dart';

/// Shows [child] once the signed-in user's data snapshot has loaded.
///
/// Wrap every route that reads `ref.data`. During later refreshes the previous
/// snapshot stays on screen (no flash of empty content); a failed refresh keeps
/// the old data and shows a snackbar; a failed first load shows a retry state.
class AppDataGate extends ConsumerWidget {
  const AppDataGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final async = ref.watch(appDataProvider);

    ref.listen(appDataProvider, (previous, next) {
      final data = next.value;
      final current = ref.read(sessionProvider);
      if (data != null && current != null) {
        final fresh = data.user(current.user.id);
        if (fresh != null) ref.read(sessionProvider.notifier).syncUser(fresh);
      }
      if (next.hasError && next.hasValue && !next.isLoading) {
        AppSnack.error(context, 'Could not refresh. Showing the last loaded data.');
      }
    });

    if (session == null) return const SizedBox.shrink();
    final data = async.value;
    if (data != null && data.viewerId == session.user.id) return child;
    if (async.hasError && !async.isLoading) {
      return Scaffold(
        body: ErrorStateWidget.failure(async.error!, onRetry: () => ref.invalidate(appDataProvider)),
      );
    }
    return const Scaffold(
      body: SafeArea(child: SkeletonList(padding: EdgeInsets.all(AppSpacing.lg), count: 5)),
    );
  }
}

/// Hides [child] behind a permission-denied state when [allowed] is false.
class AccessGate extends StatelessWidget {
  const AccessGate({super.key, required this.allowed, required this.child, this.onBack, this.message});

  final bool allowed;
  final Widget child;
  final VoidCallback? onBack;
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (allowed) return child;
    return Scaffold(
      appBar: AppBar(),
      body: PermissionDeniedState(
        message: message ?? 'Your current role does not include this area.',
        onBack: onBack ?? () => Navigator.of(context).maybePop(),
        backLabel: 'Go back',
      ),
    );
  }
}
