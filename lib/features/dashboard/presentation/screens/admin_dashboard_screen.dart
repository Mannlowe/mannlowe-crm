import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/dashboard_widgets.dart';

/// Administrator overview across the whole (demo) organisation.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final tickets = d.tickets;
    final stats = d.statsOf(tickets);
    final summary = d.financeSummary(d.invoices);
    final openRma = d.rmas.where((r) => r.status != RmaStatus.completed && r.status != RmaStatus.rejected).length;
    final day = DateFormat('d/M');
    final days = [for (var i = 13; i >= 0; i--) DateUtils.dateOnly(d.now).subtract(Duration(days: i))];
    final created = [for (final x in days) tickets.where((t) => DateUtils.isSameDay(t.createdAt, x)).length.toDouble()];
    final audit = d.audit.toList()..sort((a, b) => b.at.compareTo(a.at));

    return TabPage(
      title: 'Dashboard',
      subtitle: '${d.orgs.length} organisations · ${d.users.where((u) => u.active).length} active users',
      children: [
        ParallaxHero(
          height: 140,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('FIMER Care control room', style: AppTypography.title.copyWith(color: Colors.white)),
              const SizedBox(height: 4),
              Text('${stats.active} jobs running · ${stats.unassigned} waiting for an engineer', style: AppTypography.body.copyWith(color: Colors.white70)),
              const Spacer(),
              StatusBadge.demo(),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        MetricGrid(
          children: [
            MetricCard(label: 'Users', value: d.users.length, icon: Icons.people_alt_outlined, onTap: () => context.go(Routes.adminUsers)),
            MetricCard(label: 'Active tickets', value: stats.active, icon: Icons.confirmation_number_outlined, onTap: () => context.go(Routes.adminOperations)),
            MetricCard(label: 'SLA breached', value: stats.breached, icon: Icons.timer_off_outlined, tone: stats.breached > 0 ? BadgeTone.danger : BadgeTone.success, onTap: () => context.go(Routes.adminOperations)),
            MetricCard(label: 'Open RMAs', value: openRma, icon: Icons.assignment_return_outlined, onTap: () => context.push(Routes.rmaList)),
            MetricCard(label: 'Outstanding', value: summary.outstandingPaise, format: (v) => v.round().inrCompact, icon: Icons.hourglass_bottom_rounded, tone: BadgeTone.warning, onTap: () => context.push(Routes.outstanding)),
            MetricCard(label: 'Collected', value: summary.receivedPaise, format: (v) => v.round().inrCompact, icon: Icons.savings_outlined, tone: BadgeTone.success, onTap: () => context.push(Routes.payments)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        DonutChartCard(title: 'Tickets by stage', data: statusMix(tickets), centerValue: '${tickets.length}', centerLabel: 'tickets'),
        const SizedBox(height: AppSpacing.md),
        LineChartCard(
          title: 'New tickets, last 14 days',
          points: created,
          labels: [for (var i = 0; i < days.length; i++) i.isEven ? day.format(days[i]) : ''],
        ),
        const SectionHeader('Quick actions'),
        QuickActionRow(
          actions: [
            QuickActionButton(icon: Icons.person_add_alt_1_outlined, label: 'Add user', onTap: () => context.push(Routes.adminUserNew)),
            QuickActionButton(icon: Icons.domain_add_outlined, label: 'Add client', onTap: () => context.push(Routes.adminOrganizationNew)),
            QuickActionButton(icon: Icons.history_edu_outlined, label: 'Audit log', onTap: () => context.push(Routes.audit)),
            QuickActionButton(icon: Icons.restart_alt_rounded, label: 'Demo data', onTap: () => context.push(Routes.adminDemo)),
          ],
        ),
        SectionHeader('Recent audit events', actionLabel: 'All', onAction: () => context.push(Routes.audit)),
        AppCard(
          child: Column(
            children: [
              if (audit.isEmpty) const Text('No events yet', style: AppTypography.caption),
              for (final e in audit.take(5))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      const Icon(Icons.circle, size: 8, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text('${e.actorName} · ${e.action}', style: AppTypography.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      Text(e.at.relativeTo(d.now), style: AppTypography.caption),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
