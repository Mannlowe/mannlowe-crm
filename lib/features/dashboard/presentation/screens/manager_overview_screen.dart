import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/dashboard_widgets.dart';

/// Operations manager dashboard (spec 4.17): jobs, SLA risk, approvals,
/// collections and team performance for the accounts they manage.
class ManagerOverviewScreen extends ConsumerWidget {
  const ManagerOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final tickets = d.ticketsFor(s);
    final stats = d.statsOf(tickets);
    final summary = d.financeSummary(d.invoicesFor(s));
    final closures = d.pendingClosuresFor(s);
    final expenses = d.pendingExpensesFor(s);
    final estimates = d.pendingEstimatesFor(s);
    final attention = [...d.alertTicketsFor(s), ...d.unassignedTickets(tickets).where((t) => !d.alertTicketsFor(s).any((a) => a.id == t.id))];
    final unassigned = stats.unassigned;

    final closedBy = <String, int>{};
    for (final t in tickets.where((t) => t.status == TicketStatus.closed)) {
      final tech = d.assignedTechnician(t.id);
      if (tech != null) closedBy[tech.id] = (closedBy[tech.id] ?? 0) + 1;
    }
    final top = closedBy.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final compliance = stats.slaCompliance;

    return TabPage(
      title: 'Overview',
      subtitle: '${d.orgsFor(s).length} client accounts',
      children: [
        MetricGrid(
          children: [
            MetricCard(label: 'Active jobs', value: stats.active, icon: Icons.assignment_outlined, onTap: () => context.go(Routes.managerJobs)),
            MetricCard(label: 'Unassigned', value: unassigned, icon: Icons.person_search_outlined, tone: unassigned > 0 ? BadgeTone.warning : BadgeTone.success, onTap: () => context.go(Routes.managerJobs)),
            MetricCard(label: 'SLA at risk or breached', value: stats.atRisk + stats.breached, icon: Icons.timer_outlined, tone: stats.breached > 0 ? BadgeTone.danger : BadgeTone.warning),
            MetricCard(label: 'Waiting for your review', value: closures.length + expenses.length, icon: Icons.fact_check_outlined, tone: BadgeTone.primary, onTap: () => context.push(Routes.expenseReview)),
            MetricCard(label: 'Outstanding', value: summary.outstandingPaise, format: (v) => v.round().inrCompact, icon: Icons.hourglass_bottom_rounded, tone: BadgeTone.warning, onTap: () => context.push(Routes.outstanding)),
            MetricCard(label: 'Collected', value: summary.receivedPaise, format: (v) => v.round().inrCompact, icon: Icons.savings_outlined, tone: BadgeTone.success, onTap: () => context.go(Routes.managerFinance)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        DonutChartCard(title: 'Tickets by stage', data: statusMix(tickets), centerValue: '${tickets.length}', centerLabel: 'tickets'),
        const SizedBox(height: AppSpacing.md),
        BarChartCard(title: 'Open work by priority', data: priorityMix(tickets)),
        SectionHeader('Needs attention', actionLabel: attention.length > 4 ? 'All jobs' : null, onAction: () => context.go(Routes.managerJobs)),
        if (attention.isEmpty)
          const AppCard(child: EmptyStateWidget(icon: Icons.verified_outlined, title: 'Everything is on track', compact: true))
        else
          for (var i = 0; i < attention.take(4).length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: TicketCard(ticket: attention[i], data: d, index: i, showClient: true, onTap: () => context.push(Routes.ticket(attention[i].id))),
            ),
        const SectionHeader('Approvals'),
        if (closures.isEmpty && expenses.isEmpty && estimates.isEmpty)
          const AppCard(child: EmptyStateWidget(icon: Icons.done_all_rounded, title: 'Nothing waiting', compact: true)),
        for (final c in closures)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: ActionTile(
              icon: Icons.fact_check_outlined,
              tone: BadgeTone.warning,
              title: 'Closure of ${d.ticket(c.ticketId)?.number}',
              subtitle: c.summary,
              onTap: () => context.push(Routes.closureReview(c.ticketId)),
            ),
          ),
        if (expenses.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: ActionTile(
              icon: Icons.receipt_outlined,
              title: '${expenses.length} expense claim(s)',
              subtitle: expenses.fold<int>(0, (sum, e) => sum + e.amountPaise).inr,
              onTap: () => context.push(Routes.expenseReview),
            ),
          ),
        if (estimates.isNotEmpty)
          ActionTile(
            icon: Icons.request_quote_outlined,
            title: '${estimates.length} estimate(s) awaiting clients',
            subtitle: estimates.fold<int>(0, (sum, e) => sum + e.totalPaise).inr,
            onTap: () => context.push(Routes.estimates),
          ),
        SectionHeader('Team performance', actionLabel: 'Feedback', onAction: () => context.push(Routes.feedbackList)),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InfoRow('Closed within SLA', compliance == null ? '—' : '${(compliance * 100).round()}%', bold: true),
              if (compliance != null) ProgressBar(value: compliance, color: compliance >= 0.8 ? AppColors.success : AppColors.warning),
              const SizedBox(height: AppSpacing.sm),
              for (final e in top.take(3))
                InfoRow(
                  d.userName(e.key),
                  '${e.value} closed · ★ ${(d.ratingOf(e.key) ?? d.profile(e.key)?.rating ?? 0).toStringAsFixed(1)}',
                ),
              if (top.isEmpty) const Text('No closed jobs yet.', style: AppTypography.caption),
            ],
          ),
        ),
        const SectionHeader('Recent activity'),
        RecentActivity(data: d, tickets: tickets),
      ],
    );
  }
}
