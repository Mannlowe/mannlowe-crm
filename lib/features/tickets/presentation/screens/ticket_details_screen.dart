import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/ticket_details_actions.dart';
import '../widgets/ticket_details_billing.dart';
import '../widgets/ticket_details_overview.dart';
import '../widgets/ticket_details_work.dart';

/// The ticket is the centre of the product: one screen that tells every role
/// what happened, what is happening and what they may do next.
class TicketDetailsScreen extends ConsumerWidget {
  const TicketDetailsScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(ticketId);
    final visible = ticket != null && d.ticketsFor(s).any((t) => t.id == ticketId);

    if (!visible) {
      return AppScaffold(
        title: 'Ticket',
        body: PermissionDeniedState(
          message: ticket == null ? 'This ticket does not exist.' : 'This ticket is not part of your work.',
          onBack: () => Navigator.of(context).maybePop(),
          backLabel: 'Go back',
        ),
      );
    }

    final showBilling = s.activeRole != UserRole.technician;
    final tabs = <(String, Widget)>[
      ('Overview', TicketOverviewTab(ticket: ticket)),
      ('Work', TicketWorkTab(ticket: ticket)),
      if (showBilling) ('Billing', TicketBillingTab(ticket: ticket)),
      ('Timeline', TicketTimelineTab(ticket: ticket)),
    ];

    final actions = ticketActions(context, ref, ticket);

    return DefaultTabController(
      length: tabs.length,
      child: AppScaffold(
        title: ticket.number,
        subtitle: d.orgName(ticket.orgId),
        bottom: TabBar(labelPadding: const EdgeInsets.symmetric(horizontal: 4), tabs: [for (final t in tabs) Tab(text: t.$1)]),
        body: TabBarView(children: [for (final t in tabs) t.$2]),
        bottomBar: actions.isEmpty ? null : TicketActionBar(actions: actions),
      ),
    );
  }
}
