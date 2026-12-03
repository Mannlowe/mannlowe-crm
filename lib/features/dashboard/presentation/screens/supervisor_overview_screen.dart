import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/dashboard_widgets.dart';

/// Operations dashboard: queue, SLA, approvals and engineer workload.
class SupervisorOverviewScreen extends ConsumerWidget {
  const SupervisorOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final tickets = d.ticketsFor(s);
    final stats = d.statsOf(tickets);
    final queue = d.unassignedTickets(tickets);
    final closures = d.pendingClosuresFor(s).length;
    final rmas = d.pendingRmasFor(s).length;
    final expenses = d.pendingExpensesFor(s).length;
    final techs = d.technicianUsers.where((u) => u.active).toList()..sort((a, b) => d.activeJobCount(b.id).compareTo(d.activeJobCount(a.id)));
    final available = techs.where((u) => d.availabilityOf(u.id) == TechnicianAvailability.available).length;
    final compliance = stats.slaCompliance;
    final alerts = d.alertTicketsFor(s);

    return TabPage(
      title: 'Operations',
      subtitle: '${stats.active} active jobs',
      children: [
        MetricGrid(
          children: [
            MetricCard(label: 'Unassigned', value: queue.length, icon: Icons.inbox_outlined, tone: queue.isEmpty ? BadgeTone.success : BadgeTone.warning, onTap: () => context.go(Routes.supervisorQueue)),
            MetricCard(label: 'Escalated', value: stats.escalated, icon: Icons.priority_high_rounded, tone: stats.escalated > 0 ? BadgeTone.danger : BadgeTone.success, onTap: () => context.push(Routes.escalations)),
            MetricCard(label: 'SLA breached', value: stats.breached, icon: Icons.timer_off_outlined, tone: stats.breached > 0 ? BadgeTone.danger : BadgeTone.success, onTap: () => context.go(Routes.supervisorAlerts)),
            MetricCard(label: 'Pending approvals', value: closures + rmas + expenses, icon: Icons.fact_check_outlined, onTap: () => context.go(Routes.supervisorApprovals)),
            MetricCard(label: 'Engineers free', value: available, icon: Icons.engineering_outlined, tone: BadgeTone.success, caption: 'of ${techs.length}', onTap: () => context.go(Routes.supervisorTechnicians)),
            MetricCard(label: 'In the field', value: stats.inField, icon: Icons.location_on_outlined),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('SLA compliance', style: AppTypography.heading)),
                  Text(compliance == null ? '—' : '${(compliance * 100).round()}%', style: AppTypography.metric),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ProgressBar(value: compliance ?? 0, color: (compliance ?? 1) >= 0.8 ? AppColors.success : AppColors.warning),
              const SizedBox(height: AppSpacing.xs),
              Text('Closed tickets resolved within target', style: AppTypography.caption),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DonutChartCard(title: 'Tickets by stage', data: statusMix(tickets), centerValue: '${tickets.length}', centerLabel: 'tickets'),
        SectionHeader('Queue', actionLabel: 'Open queue', onAction: () => context.go(Routes.supervisorQueue)),
        if (queue.isEmpty)
          const AppCard(child: EmptyStateWidget(icon: Icons.done_all_rounded, title: 'Queue is clear', compact: true))
        else
          for (var i = 0; i < queue.take(3).length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: TicketCard(ticket: queue[i], data: d, index: i, showClient: true, onTap: () => context.push(Routes.ticket(queue[i].id))),
            ),
        SectionHeader('Approvals', actionLabel: 'Review', onAction: () => context.go(Routes.supervisorApprovals)),
        AppCard(
          onTap: () => context.go(Routes.supervisorApprovals),
          child: Column(
            children: [InfoRow('Closures', '$closures'), InfoRow('RMA requests', '$rmas'), InfoRow('Job expenses', '$expenses')],
          ),
        ),
        SectionHeader('Engineer workload', actionLabel: 'All', onAction: () => context.go(Routes.supervisorTechnicians)),
        for (final t in techs.take(3))
          Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: TechnicianWorkloadTile(data: d, userId: t.id)),
        if (alerts.isNotEmpty) ...[
          SectionHeader('Top alerts', actionLabel: 'All alerts', onAction: () => context.go(Routes.supervisorAlerts)),
          for (var i = 0; i < alerts.take(2).length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: TicketCard(ticket: alerts[i], data: d, index: i, showClient: true, onTap: () => context.push(Routes.ticket(alerts[i].id))),
            ),
        ],
      ],
    );
  }
}
