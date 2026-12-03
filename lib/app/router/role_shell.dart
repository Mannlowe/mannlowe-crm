import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../features/role_management/domain/entities/session.dart';
import '../../shared/enums/user_role.dart';
import '../../shared/models/app_data.dart';
import '../../shared/providers/app_providers.dart';
import 'role_routes.dart';

/// Frame of a role's five tabs: the screen on top, bottom navigation below.
/// Each tab keeps its own navigation stack (go_router `StatefulShellRoute`).
class RoleShell extends ConsumerWidget {
  const RoleShell({super.key, required this.role, required this.navigationShell});

  final UserRole role;
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final data = ref.watch(appDataProvider).value;
    final ready = data != null && session != null && data.viewerId == session.user.id;
    return Scaffold(
      body: AppDataGate(child: navigationShell),
      bottomNavigationBar: AppBottomNavigation(
        tabs: RoleRoutes.tabsOf(role),
        currentIndex: navigationShell.currentIndex,
        badges: ready ? tabBadges(role, data, session) : const {},
        // Tapping the active tab again returns to its first screen.
        onSelected: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
      ),
    );
  }
}

/// Counts shown on tabs: unread chat, jobs to answer, items waiting for a decision...
Map<int, int> tabBadges(UserRole role, AppData data, Session s) {
  switch (role) {
    case UserRole.client:
      return {3: data.totalUnreadChat(s)};
    case UserRole.technician:
      return {1: data.pendingAssignmentsFor(s.user.id).length};
    case UserRole.supervisor:
      final scope = data.ticketsFor(s);
      return {
        1: data.unassignedTickets(scope).length,
        3: data.pendingClosuresFor(s).length + data.pendingRmasFor(s).length + data.pendingExpensesFor(s).length,
        4: data.alertTicketsFor(s).length,
      };
    case UserRole.manager:
      final scope = data.ticketsFor(s);
      return {
        2: data.unassignedTickets(scope).length,
        4: data.invoicesFor(s).where(data.isOverdue).length,
      };
    case UserRole.admin:
      return {2: data.unassignedTickets(data.tickets).length};
  }
}
