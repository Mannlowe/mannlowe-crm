import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/ticket_list_view.dart';
import '../widgets/ticket_quick_actions.dart';
import '../widgets/ticket_search.dart';

/// Administrator ticket monitoring: assign, reassign, escalate, monitor.
class AdminOperationsScreen extends ConsumerWidget {
  const AdminOperationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final tickets = d.ticketsFor(ref.session);
    final stats = d.statsOf(tickets);

    return TabPage(
      title: 'Operations',
      subtitle: '${stats.active} active · ${stats.unassigned} unassigned',
      children: [
        QuickActionRow(
          actions: [
            QuickActionButton(icon: Icons.priority_high_rounded, label: 'Escalations', badge: stats.escalated, onTap: () => context.push(Routes.escalations)),
            QuickActionButton(icon: Icons.assignment_return_outlined, label: 'RMA', badge: d.pendingRmasFor(ref.session).length, onTap: () => context.push(Routes.rmaList)),
            QuickActionButton(icon: Icons.history_edu_outlined, label: 'Audit log', onTap: () => context.push(Routes.audit)),
            if (ref.can(Permission.viewReports))
              QuickActionButton(icon: Icons.star_outline_rounded, label: 'Feedback', onTap: () => context.push(Routes.feedbackList)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TicketListView(
          tickets: tickets,
          data: d,
          quickFilters: TicketQuickFilter.operations,
          showClient: true,
          cardTrailing: (t) => t.status.isTerminal ? null : TicketQuickActions(ticket: t),
        ),
      ],
    );
  }
}
