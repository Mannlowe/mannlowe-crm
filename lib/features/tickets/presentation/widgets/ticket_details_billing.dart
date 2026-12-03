import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/ticket.dart';

/// Estimate, invoice and the payment history of one ticket.
class TicketBillingTab extends ConsumerWidget {
  const TicketBillingTab({super.key, required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final t = ticket;
    final estimates = d.estimatesOf(t.id);
    final invoice = d.invoiceOf(t.id);
    final payments = d.paymentsOfTicket(t.id);
    final credit = d.advanceCredit(t.id);

    if (estimates.isEmpty && invoice == null && payments.isEmpty) {
      return ListView(
        padding: pagePadding(context),
        children: const [
          EmptyStateWidget(icon: Icons.receipt_long_outlined, title: 'Nothing to bill yet', message: 'Estimates, the invoice and payments for this ticket appear here.'),
        ],
      );
    }

    return ListView(
      padding: pagePadding(context),
      children: [
        if (invoice != null) ...[
          PaymentSummaryCard.forInvoice(invoice, d),
          const SizedBox(height: AppSpacing.md),
          ActionTile(
            icon: Icons.receipt_long_outlined,
            title: 'Invoice ${invoice.number}',
            subtitle: 'Issued ${invoice.issuedAt.dateLabel} · due ${invoice.dueAt.dateLabel}',
            onTap: () => context.push(Routes.invoice(invoice.id)),
          ),
        ],
        if (credit > 0) ...[
          const SizedBox(height: AppSpacing.md),
          AppCard(child: InfoRow('Advance held for this ticket', credit.inr, bold: true)),
        ],
        if (estimates.isNotEmpty) ...[
          const SectionHeader('Estimates'),
          for (final e in estimates.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.request_quote_outlined,
                title: '${e.number} · ${e.totalPaise.inr}',
                subtitle: 'Sent ${e.createdAt.dateLabel}',
                trailing: StatusBadge.approval(e.status, dense: true),
                showChevron: false,
                onTap: () => context.push(Routes.estimate(e.id)),
              ),
            ),
        ],
        if (payments.isNotEmpty) ...[
          const SectionHeader('Payments'),
          for (var i = 0; i < payments.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: PaymentTile(payment: payments[i], data: d, index: i, onTap: () => context.push(Routes.payment(payments[i].id))),
            ),
        ],
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

/// The full, append-only history of the ticket.
class TicketTimelineTab extends ConsumerWidget {
  const TicketTimelineTab({super.key, required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final events = d.timelineOf(ticket.id);
    return ListView(
      padding: pagePadding(context),
      children: [
        if (events.isEmpty)
          const EmptyStateWidget(icon: Icons.history_rounded, title: 'No history yet')
        else
          AppCard(child: TimelineWidget(events: events, data: d)),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}
