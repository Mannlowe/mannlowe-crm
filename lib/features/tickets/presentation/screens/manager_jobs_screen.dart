import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/ticket_list_view.dart';
import '../widgets/ticket_quick_actions.dart';
import '../widgets/ticket_search.dart';

/// Job monitoring for the manager's accounts.
class ManagerJobsScreen extends ConsumerWidget {
  const ManagerJobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final tickets = d.ticketsFor(ref.session);
    return TabPage(
      title: 'Jobs',
      subtitle: '${d.statsOf(tickets).active} active',
      children: [
        TicketListView(
          tickets: tickets,
          data: d,
          quickFilters: TicketQuickFilter.operations,
          showClient: true,
          emptyTitle: 'No jobs in your accounts',
          cardTrailing: (t) => t.status.isTerminal ? null : TicketQuickActions(ticket: t),
        ),
      ],
    );
  }
}
