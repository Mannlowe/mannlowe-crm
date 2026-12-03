import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/invoice.dart';

/// Invoice with line items, tax, discount, payments and a document preview.
class InvoiceDetailsScreen extends ConsumerWidget {
  const InvoiceDetailsScreen({super.key, required this.invoiceId});
  final String invoiceId;

  void _preview(BuildContext context, WidgetRef ref, Invoice i) {
    final d = ref.data;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [Expanded(child: Text('TAX INVOICE', style: AppTypography.heading)), StatusBadge.demo()]),
              const SizedBox(height: AppSpacing.sm),
              Text('FIMER Care · Field Services (demo)', style: AppTypography.caption),
              const Divider(height: AppSpacing.xl),
              InfoRow('Number', i.number, dense: true),
              InfoRow('Date', i.issuedAt.dateLabel, dense: true),
              InfoRow('Bill to', d.orgName(i.orgId), dense: true),
              InfoRow('Ticket', d.ticket(i.ticketId)?.number ?? '', dense: true),
              const Divider(height: AppSpacing.xl),
              ChargeBreakdownCard(charges: i.charges, title: 'Line items'),
              const SizedBox(height: AppSpacing.md),
              Text('Demo document – not a real tax invoice.', style: AppTypography.caption),
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final i = d.invoice(invoiceId);
    if (i == null || !d.canSeeOrg(s, i.orgId)) {
      return const AppScaffold(title: 'Invoice', body: PermissionDeniedState(message: 'This invoice is not part of your account.'));
    }
    final ticket = d.ticket(i.ticketId);
    final asset = d.asset(ticket?.assetId);
    final outstanding = d.outstanding(i);
    final payments = d.paymentsForInvoice(i);
    final canPay = ref.can(Permission.payInvoice);
    final canRecord = ref.can(Permission.viewFinance);

    return AppScaffold.list(
      title: i.number,
      subtitle: d.orgName(i.orgId),
      bottomBar: outstanding > 0 && (canPay || canRecord)
          ? PrimaryButton(
              label: canPay ? 'Pay ${outstanding.inr}' : 'Record demo payment',
              onPressed: () => context.push(Routes.payInvoice(i.id)),
            )
          : null,
      children: [
        PaymentSummaryCard.forInvoice(i, d),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            children: [
              InfoRow('Invoice date', i.issuedAt.dateLabel),
              InfoRow('Due date', i.dueAt.dateLabel, valueColor: d.isOverdue(i) ? Theme.of(context).colorScheme.error : null),
              InfoRow('Client', d.orgName(i.orgId)),
              InfoRow('Ticket', ticket?.number ?? '—'),
              InfoRow('Equipment', asset?.name ?? '—'),
              if (i.estimateId != null) InfoRow('From estimate', d.estimates.where((e) => e.id == i.estimateId).firstOrNull?.number ?? '—'),
              InfoRow('Status', d.invoiceStatus(i).label, valueWidget: Align(alignment: Alignment.centerRight, child: StatusBadge.payment(d.invoiceStatus(i)))),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ChargeBreakdownCard(charges: i.charges, title: 'Line items', taxLabel: 'GST ${d.billing.gstBasisPoints / 100}%'),
        const SizedBox(height: AppSpacing.md),
        ActionTile(icon: Icons.description_outlined, title: 'Document preview', subtitle: 'Printable copy (demo)', onTap: () => _preview(context, ref, i)),
        const SectionHeader('Payments'),
        if (payments.isEmpty)
          const Text('No payments yet.', style: AppTypography.caption)
        else
          for (var k = 0; k < payments.length; k++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: PaymentTile(payment: payments[k], data: d, index: k, onTap: () => context.push(Routes.payment(payments[k].id))),
            ),
        if (ticket != null) ...[
          const SizedBox(height: AppSpacing.md),
          ActionTile(icon: Icons.confirmation_number_outlined, title: 'Open ${ticket.number}', subtitle: ticket.title, onTap: () => context.push(Routes.ticket(ticket.id))),
        ],
      ],
    );
  }
}
