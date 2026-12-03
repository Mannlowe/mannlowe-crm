import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/demo_payment_flow.dart';

/// Manager "Finance" tab: billing, collections, what is outstanding and what
/// still waits for a decision.
class ManagerFinanceScreen extends ConsumerWidget {
  const ManagerFinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final invoices = d.invoicesFor(s);
    final summary = d.financeSummary(invoices);
    final payments = d.paymentsFor(s);
    final estimates = d.pendingEstimatesFor(s);
    final expenses = d.pendingExpensesFor(s);

    // Money received per month, last six months with data.
    final byMonth = <DateTime, int>{};
    for (final p in payments.where((p) => p.status.countsAsReceived)) {
      final key = DateTime(p.createdAt.year, p.createdAt.month);
      byMonth[key] = (byMonth[key] ?? 0) + p.amountPaise;
    }
    final months = byMonth.keys.toList()..sort();
    final recentMonths = months.length > 6 ? months.sublist(months.length - 6) : months;

    final owingByOrg = <String, int>{};
    for (final i in invoices) {
      final o = d.outstanding(i);
      if (o > 0) owingByOrg[i.orgId] = (owingByOrg[i.orgId] ?? 0) + o;
    }
    final topOwing = owingByOrg.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return TabPage(
      title: 'Finance',
      subtitle: '${invoices.length} invoices in your accounts',
      children: [
        MetricGrid(
          children: [
            MetricCard(label: 'Billed', value: summary.invoicedPaise, format: (v) => v.round().inrCompact, icon: Icons.receipt_long_outlined, onTap: () => context.push(Routes.invoices)),
            MetricCard(
              label: 'Collected',
              value: summary.receivedPaise,
              format: (v) => v.round().inrCompact,
              icon: Icons.savings_outlined,
              tone: BadgeTone.success,
              caption: '${(summary.collectionRate * 100).round()}% of billed',
              onTap: () => context.push(Routes.payments),
            ),
            MetricCard(
              label: 'Outstanding',
              value: summary.outstandingPaise,
              format: (v) => v.round().inrCompact,
              icon: Icons.hourglass_bottom_rounded,
              tone: BadgeTone.warning,
              onTap: () => context.push(Routes.outstanding),
            ),
            MetricCard(
              label: 'Overdue',
              value: summary.overduePaise,
              format: (v) => v.round().inrCompact,
              icon: Icons.warning_amber_rounded,
              tone: summary.overduePaise > 0 ? BadgeTone.danger : BadgeTone.success,
              caption: '${summary.overdueCount} invoice(s)',
              onTap: () => context.push(Routes.outstanding),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const DemoMoneyBanner(),
        const SizedBox(height: AppSpacing.md),
        BarChartCard(
          title: 'Collections by month',
          subtitle: 'Successful payments (DEMO)',
          data: [for (final m in recentMonths) ChartDatum(DateFormat('MMM').format(m), byMonth[m]! / 100)],
          valueFormat: (v) => (v * 100).round().inrCompact,
        ),
        const SectionHeader('Waiting for decisions'),
        ActionTile(
          icon: Icons.request_quote_outlined,
          tone: BadgeTone.warning,
          title: '${estimates.length} estimate(s) with clients',
          subtitle: estimates.fold<int>(0, (sum, e) => sum + e.totalPaise).inr,
          onTap: () => context.push(Routes.estimates),
        ),
        const SizedBox(height: AppSpacing.sm),
        ActionTile(
          icon: Icons.receipt_outlined,
          title: '${expenses.length} expense claim(s)',
          subtitle: expenses.fold<int>(0, (sum, e) => sum + e.amountPaise).inr,
          onTap: () => context.push(Routes.expenseReview),
        ),
        SectionHeader('Top outstanding clients', actionLabel: 'All', onAction: () => context.push(Routes.outstanding)),
        if (topOwing.isEmpty)
          const AppCard(child: EmptyStateWidget(icon: Icons.verified_outlined, title: 'Nothing outstanding', compact: true))
        else
          for (final e in topOwing.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.apartment_outlined,
                title: d.orgName(e.key),
                trailing: Text(e.value.inr, style: AppTypography.bodyStrong),
                showChevron: false,
                onTap: () => context.push(Routes.client(e.key)),
              ),
            ),
        const SectionHeader('Recent payments'),
        for (var i = 0; i < payments.take(4).length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: PaymentTile(payment: payments[i], data: d, index: i, onTap: () => context.push(Routes.payment(payments[i].id))),
          ),
      ],
    );
  }
}
