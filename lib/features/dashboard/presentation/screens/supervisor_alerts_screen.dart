import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../../tickets/presentation/widgets/ticket_quick_actions.dart';

/// SLA breaches, risks, escalations and jobs stuck on parts.
class SupervisorAlertsScreen extends ConsumerWidget {
  const SupervisorAlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final active = d.ticketsFor(ref.session).where((t) => t.status.isActive).toList()..sort((a, b) => a.slaDueAt.compareTo(b.slaDueAt));
    final groups = <(String, List<Ticket>)>[
      ('SLA breached', active.where((t) => t.slaState(d.now) == SlaState.breached).toList()),
      ('At risk', active.where((t) => t.slaState(d.now) == SlaState.atRisk).toList()),
      ('Escalated', active.where((t) => t.escalated).toList()),
      ('Waiting for parts', active.where((t) => t.status == TicketStatus.waitingParts).toList()),
    ];
    final total = {for (final g in groups) ...g.$2.map((t) => t.id)}.length;

    return TabPage(
      title: 'Alerts',
      subtitle: '$total job(s) need attention',
      children: [
        if (total == 0) const EmptyStateWidget(icon: Icons.verified_outlined, title: 'No alerts', message: 'Everything is within its service level.'),
        for (final (label, tickets) in groups)
          if (tickets.isNotEmpty) ...[
            SectionHeader('$label (${tickets.length})'),
            for (var i = 0; i < tickets.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: TicketCard(
                  ticket: tickets[i],
                  data: d,
                  index: i,
                  showClient: true,
                  onTap: () => context.push(Routes.ticket(tickets[i].id)),
                  trailing: TicketQuickActions(ticket: tickets[i]),
                ),
              ),
          ],
      ],
    );
  }
}
