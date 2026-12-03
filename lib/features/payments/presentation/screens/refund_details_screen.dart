import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';

/// A refund, always linked back to the payment it reverses.
class RefundDetailsScreen extends ConsumerWidget {
  const RefundDetailsScreen({super.key, required this.refundId});
  final String refundId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final refund = d.refunds.where((r) => r.id == refundId).firstOrNull;
    final payment = refund == null ? null : d.payments.where((p) => p.id == refund.paymentId).firstOrNull;
    if (refund == null || payment == null || !d.canSeeOrg(s, payment.orgId)) {
      return const AppScaffold(title: 'Refund', body: PermissionDeniedState(message: 'This refund is not part of your account.'));
    }
    final invoice = d.invoice(refund.invoiceId ?? payment.invoiceId);
    return AppScaffold.list(
      title: 'Refund',
      subtitle: refund.reference,
      children: [
        AppCard(
          child: Column(
            children: [
              Align(alignment: Alignment.centerRight, child: StatusBadge.demo()),
              Text(refund.amountPaise.inr, style: AppTypography.display),
              const SizedBox(height: AppSpacing.md),
              InfoRow('Reference', refund.reference),
              InfoRow('Date', refund.createdAt.dateTimeLabel),
              InfoRow('Issued by', d.userName(refund.issuedBy)),
              InfoRow('Reason', refund.reason),
              if (invoice != null) InfoRow('Outstanding after refund', d.outstanding(invoice).inr, bold: true),
            ],
          ),
        ),
        const SectionHeader('Original payment'),
        PaymentTile(payment: payment, data: d, onTap: () => context.push(Routes.payment(payment.id))),
        if (invoice != null) ...[
          const SizedBox(height: AppSpacing.sm),
          ActionTile(icon: Icons.receipt_long_outlined, title: 'Invoice ${invoice.number}', onTap: () => context.push(Routes.invoice(invoice.id))),
        ],
      ],
    );
  }
}
