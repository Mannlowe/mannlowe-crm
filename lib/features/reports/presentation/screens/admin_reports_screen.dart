import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../../dashboard/presentation/widgets/dashboard_widgets.dart';

enum _Range {
  month('30 days', 30),
  quarter('90 days', 90),
  all('All time', null);

  const _Range(this.label, this.days);
  final String label;
  final int? days;
}

/// Service, finance and quality reports derived from the shared data.
class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen> {
  _Range _range = _Range.all;

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final since = _range.days == null ? null : d.now.subtract(Duration(days: _range.days!));
    bool inRange(DateTime at) => since == null || at.isAfter(since);
    final tickets = d.tickets.where((t) => inRange(t.createdAt)).toList();
    final invoices = d.invoices.where((i) => inRange(i.issuedAt)).toList();
    final feedback = d.feedback.where((f) => inRange(f.createdAt)).toList();
    final rmas = d.rmas.where((r) => inRange(r.createdAt)).toList();
    final summary = d.financeSummary(invoices);
    final closed = tickets.where((t) => t.status == TicketStatus.closed).toList();
    final within = closed.where((t) => t.slaState(d.now) == SlaState.met).length;
    final rating = feedback.isEmpty ? null : feedback.fold<double>(0, (s, f) => s + f.average) / feedback.length;

    final byTech = <String, int>{};
    for (final t in closed) {
      final tech = d.assignedTechnician(t.id);
      if (tech != null) byTech[tech.name.split(' ').first] = (byTech[tech.name.split(' ').first] ?? 0) + 1;
    }
    final collectedByMonth = <DateTime, double>{};
    for (final p in d.payments.where((p) => p.status.countsAsReceived && inRange(p.createdAt))) {
      final key = DateTime(p.createdAt.year, p.createdAt.month);
      collectedByMonth[key] = (collectedByMonth[key] ?? 0) + p.amountPaise / 100;
    }
    final months = collectedByMonth.keys.toList()..sort();

    return TabPage(
      title: 'Reports',
      subtitle: 'All figures come from the demo data',
      headerActions: [
        AppIconButton(icon: Icons.ios_share_rounded, tooltip: 'Export (demo)', onPressed: () => AppSnack.show(context, 'Demo: report export is not connected.')),
      ],
      children: [
        FilterChipRow<_Range>(options: _Range.values, selected: _range, onSelected: (r) => setState(() => _range = r), labelOf: (r) => r.label),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            children: [
              InfoRow('Tickets raised', '${tickets.length}', bold: true),
              InfoRow('Closed', '${closed.length}'),
              InfoRow('Closed within SLA', closed.isEmpty ? '—' : '${(within * 100 / closed.length).round()}%'),
              InfoRow('Billed', summary.invoicedPaise.inr),
              InfoRow('Collected', summary.receivedPaise.inr),
              InfoRow('Outstanding', summary.outstandingPaise.inr),
              InfoRow('Customer rating', rating == null ? '—' : '${rating.toStringAsFixed(1)} / 5'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DonutChartCard(title: 'Tickets by stage', data: statusMix(tickets), centerValue: '${tickets.length}', centerLabel: 'tickets'),
        const SizedBox(height: AppSpacing.md),
        BarChartCard(
          title: 'By service type',
          data: [
            for (final c in d.categories)
              ChartDatum(c.name.split(' ').first, tickets.where((t) => t.categoryId == c.id).length.toDouble()),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        BarChartCard(
          title: 'Collections by month (DEMO)',
          data: [for (final m in months) ChartDatum(DateFormat('MMM').format(m), collectedByMonth[m]!, color: AppColors.success)],
          valueFormat: (v) => (v * 100).round().inrCompact,
        ),
        const SizedBox(height: AppSpacing.md),
        BarChartCard(
          title: 'Jobs closed per engineer',
          data: [for (final e in byTech.entries) ChartDatum(e.key, e.value.toDouble(), color: AppColors.accent)],
        ),
        const SizedBox(height: AppSpacing.md),
        DonutChartCard(
          title: 'RMA by status',
          data: [for (final s in RmaStatus.values) ChartDatum(s.label, rmas.where((r) => r.status == s).length.toDouble())],
          centerValue: '${rmas.length}',
          centerLabel: 'RMAs',
        ),
        const SizedBox(height: AppSpacing.md),
        ActionTile(icon: Icons.star_outline_rounded, title: 'Customer feedback', subtitle: '${feedback.length} ratings', onTap: () => context.push(Routes.feedbackList)),
      ],
    );
  }
}
