import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../features/invoices/domain/entities/invoice.dart';
import '../../features/payments/domain/entities/payment_transaction.dart';
import '../../shared/enums/payment_enums.dart';
import '../../shared/models/app_data.dart';
import '../../shared/models/money.dart';
import '../extensions/formatters.dart';
import 'app_card.dart';
import 'motion.dart';
import 'status_badge.dart';

IconData methodIcon(PaymentMethod m) => switch (m) {
      PaymentMethod.upi => Icons.qr_code_2_rounded,
      PaymentMethod.card => Icons.credit_card_rounded,
      PaymentMethod.netBanking => Icons.account_balance_outlined,
      PaymentMethod.bankTransfer => Icons.swap_horiz_rounded,
    };

/// Total / paid / outstanding with a progress bar - the heart of every invoice view.
///
///   Outstanding = Invoice Total - Successful Payment Allocations
class PaymentSummaryCard extends StatelessWidget {
  const PaymentSummaryCard({
    super.key,
    required this.totalPaise,
    required this.paidPaise,
    required this.outstandingPaise,
    this.title = 'Payment summary',
    this.status,
    this.overdue = false,
    this.footer,
  });

  factory PaymentSummaryCard.forInvoice(Invoice invoice, AppData data, {Key? key, Widget? footer}) => PaymentSummaryCard(
        key: key,
        title: invoice.number,
        totalPaise: invoice.totalPaise,
        paidPaise: data.paidAmount(invoice),
        outstandingPaise: data.outstanding(invoice),
        status: data.invoiceStatus(invoice),
        overdue: data.isOverdue(invoice),
        footer: footer,
      );

  final int totalPaise;
  final int paidPaise;
  final int outstandingPaise;
  final String title;
  final PaymentStatus? status;
  final bool overdue;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final fraction = totalPaise == 0 ? 0.0 : paidPaise / totalPaise;
    return AppCard(
      gradient: AppColors.heroGradient,
      borderColor: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppTypography.bodyStrong.copyWith(color: Colors.white70))),
              if (overdue) ...[const StatusBadge('Overdue', tone: BadgeTone.danger, dense: true), const SizedBox(width: 6)],
              if (status != null) StatusBadge.payment(status!, dense: true),
              const SizedBox(width: 6),
              StatusBadge.demo(),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Outstanding', style: AppTypography.caption.copyWith(color: Colors.white70)),
          CountUp(value: outstandingPaise, format: (v) => v.round().inr, style: AppTypography.display.copyWith(color: Colors.white)),
          const SizedBox(height: AppSpacing.lg),
          ProgressBar(value: fraction, color: Colors.white, trackColor: Colors.white24, height: 6),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: _Stat('Invoice total', totalPaise.inr)),
              Expanded(child: _Stat('Paid', paidPaise.inr)),
            ],
          ),
          if (footer != null) ...[const SizedBox(height: AppSpacing.lg), footer!],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption.copyWith(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 2),
          Text(value, style: AppTypography.bodyStrong.copyWith(color: Colors.white)),
        ],
      );
}

/// Invoice row for lists (client payments, manager finance, outstanding balances).
class InvoiceCard extends StatelessWidget {
  const InvoiceCard({super.key, required this.invoice, required this.data, this.onTap, this.showClient = false, this.index = 0});

  final Invoice invoice;
  final AppData data;
  final VoidCallback? onTap;
  final bool showClient;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ticket = data.ticket(invoice.ticketId);
    final outstanding = data.outstanding(invoice);
    final status = data.invoiceStatus(invoice);
    final overdue = data.isOverdue(invoice);
    return FadeSlideIn(
      index: index,
      child: AppCard(
        onTap: onTap,
        semanticLabel: 'Invoice ${invoice.number}, ${status.label}, outstanding ${outstanding.inr}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconWell(Icons.receipt_long_rounded),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(invoice.number, style: AppTypography.heading),
                      Text(
                        [if (showClient) data.orgName(invoice.orgId), if (ticket != null) ticket.number].join(' · '),
                        style: AppTypography.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusBadge.payment(status, dense: true),
                    if (overdue) ...[const SizedBox(height: 4), const StatusBadge('Overdue', tone: BadgeTone.danger, dense: true)],
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(child: _Cell('Total', invoice.totalPaise.inr)),
                Expanded(child: _Cell('Paid', data.paidAmount(invoice).inr)),
                Expanded(child: _Cell(outstanding > 0 ? 'Due ${invoice.dueAt.dateLabel}' : 'Outstanding', outstanding.inr, emphasize: outstanding > 0, danger: overdue)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.label, this.value, {this.emphasize = false, this.danger = false});
  final String label;
  final String value;
  final bool emphasize;
  final bool danger;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption.copyWith(fontSize: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(
            value,
            style: (emphasize ? AppTypography.bodyStrong : AppTypography.body).copyWith(color: danger ? AppColors.error : AppColors.textMain, fontSize: 13.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
}

/// One payment transaction (always visibly labelled DEMO).
class PaymentTile extends StatelessWidget {
  const PaymentTile({super.key, required this.payment, this.data, this.onTap, this.index = 0});

  final PaymentTransaction payment;
  final AppData? data;
  final VoidCallback? onTap;
  final int index;

  @override
  Widget build(BuildContext context) {
    final failed = payment.status == PaymentStatus.failed;
    final invoice = data?.invoice(payment.invoiceId);
    return FadeSlideIn(
      index: index,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.md + 2),
        child: Row(
          children: [
            IconWell(
              methodIcon(payment.method),
              color: failed ? AppColors.error : (payment.status == PaymentStatus.pending ? AppColors.warning : AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(payment.amountPaise.inr, style: AppTypography.heading.copyWith(decoration: failed ? TextDecoration.lineThrough : null, color: failed ? AppColors.textSecondary : AppColors.textMain))),
                      const SizedBox(width: 8),
                      StatusBadge.demo(),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${payment.kind.label} · ${payment.method.label} · ${invoice?.number ?? 'Advance'}',
                    style: AppTypography.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(payment.createdAt.dateTimeLabel, style: AppTypography.caption.copyWith(fontSize: 11.5)),
                ],
              ),
            ),
            StatusBadge.payment(payment.status, dense: true),
          ],
        ),
      ),
    );
  }
}

/// Itemised charges: Labour + Visit + Parts (+ Additional) - Discount + Tax = Total.
class ChargeBreakdownCard extends StatelessWidget {
  const ChargeBreakdownCard({super.key, required this.charges, this.title = 'Charges', this.taxLabel = 'Tax (GST)', this.labourNote});

  final ChargeBreakdown charges;
  final String title;
  final String taxLabel;

  /// e.g. "3 h × ₹1,500".
  final String? labourNote;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.heading),
          const SizedBox(height: AppSpacing.sm),
          InfoRow(labourNote == null ? 'Labour' : 'Labour ($labourNote)', charges.labourPaise.inr),
          InfoRow('Visit charges', charges.visitChargePaise.inr),
          InfoRow('Spare parts', charges.partsPaise.inr),
          if (charges.additionalPaise > 0) InfoRow('Additional charges', charges.additionalPaise.inr),
          if (charges.discountPaise > 0) InfoRow('Discount', '− ${charges.discountPaise.inr}', valueColor: AppColors.success),
          InfoRow(taxLabel, charges.taxPaise.inr),
          const Divider(height: AppSpacing.xl),
          Row(
            children: [
              const Expanded(child: Text('Total', style: AppTypography.heading)),
              Text(charges.totalPaise.inr, style: AppTypography.title),
            ],
          ),
        ],
      ),
    );
  }
}
