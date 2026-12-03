import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/demo_payment_flow.dart';

/// Client "Payments" tab: what is due, advances and recent receipts.
class ClientPaymentsScreen extends ConsumerWidget {
  const ClientPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final invoices = d.invoicesFor(s);
    final due = invoices.where((i) => d.outstanding(i) > 0).toList();
    final summary = d.financeSummary(invoices);
    final advances = d
        .ticketsFor(s)
        .where((t) =>
            t.status.acceptsAdvance &&
            d.invoiceOf(t.id) == null &&
            d.estimatesOf(t.id).any((e) => e.status == ApprovalStatus.approved) &&
            d.advanceCredit(t.id) == 0)
        .toList();
    final payments = d.paymentsFor(s);

    return TabPage(
      title: 'Payments',
      subtitle: d.orgName(s.user.orgId),
      children: [
        const DemoMoneyBanner(),
        const SizedBox(height: AppSpacing.md),
        PaymentSummaryCard(
          title: 'Your account',
          totalPaise: summary.invoicedPaise,
          paidPaise: summary.receivedPaise,
          outstandingPaise: summary.outstandingPaise,
          overdue: summary.overdueCount > 0,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(child: SecondaryButton(label: 'Invoices', icon: Icons.receipt_long_outlined, onPressed: () => context.push(Routes.invoices))),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: SecondaryButton(label: 'Estimates', icon: Icons.request_quote_outlined, onPressed: () => context.push(Routes.estimates))),
          ],
        ),
        const SectionHeader('Due now'),
        if (due.isEmpty)
          const AppCard(child: EmptyStateWidget(icon: Icons.verified_outlined, title: 'Nothing due', compact: true))
        else
          for (var i = 0; i < due.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InvoiceCard(invoice: due[i], data: d, index: i, onTap: () => context.push(Routes.invoice(due[i].id))),
                  const SizedBox(height: AppSpacing.xs),
                  PrimaryButton(label: 'Pay ${d.outstanding(due[i]).inr}', onPressed: () => context.push(Routes.payInvoice(due[i].id))),
                ],
              ),
            ),
        if (advances.isNotEmpty) ...[
          const SectionHeader('Advance requested'),
          for (final t in advances)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.savings_outlined,
                tone: BadgeTone.warning,
                title: '${t.number} · ${t.title}',
                subtitle: 'Approved estimate – pay an advance to book parts',
                onTap: () => context.push(Routes.payAdvance(t.id)),
              ),
            ),
        ],
        SectionHeader('Recent payments', actionLabel: 'View all', onAction: () => context.push(Routes.payments)),
        if (payments.isEmpty)
          const Text('No payments yet.', style: AppTypography.caption)
        else
          for (var i = 0; i < payments.take(5).length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: PaymentTile(payment: payments[i], data: d, index: i, onTap: () => context.push(Routes.payment(payments[i].id))),
            ),
      ],
    );
  }
}
