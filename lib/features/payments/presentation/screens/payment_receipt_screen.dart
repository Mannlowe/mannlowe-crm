import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/payment_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/payment_transaction.dart';
import 'pay_advance_screen.dart' show rupeesText;

/// Mock receipt of one transaction, with its refunds.
class PaymentReceiptScreen extends ConsumerWidget {
  const PaymentReceiptScreen({super.key, required this.paymentId});
  final String paymentId;

  Future<void> _refund(BuildContext context, WidgetRef ref, PaymentTransaction p, int refundable) async {
    final result = await FormSheet.show<(int, String)>(
      context,
      title: 'Refund (DEMO)',
      subtitle: '${p.reference} · up to ${refundable.inr}',
      builder: (_) => _RefundForm(max: refundable),
    );
    if (result == null || !context.mounted) return;
    final (amount, reason) = result;
    await ref.actions.run(
      context,
      (s, a) => s.refundPayment(actor: a, original: p, amountPaise: amount, reason: reason),
      success: 'Refund of ${amount.inr} recorded (DEMO)',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final p = d.payments.where((x) => x.id == paymentId).firstOrNull;
    if (p == null || !d.canSeeOrg(s, p.orgId)) {
      return const AppScaffold(title: 'Receipt', body: PermissionDeniedState(message: 'This receipt is not part of your account.'));
    }
    final invoice = d.invoice(p.invoiceId);
    final ticket = d.ticket(p.ticketId);
    final refunds = d.refundsOfPayment(p.id);
    final refundable = d.ledger.refundable(p);
    final canRefund = ref.can(Permission.viewFinance) && refundable > 0;

    return AppScaffold.list(
      title: 'Receipt',
      subtitle: p.reference,
      actions: [
        IconButton(
          tooltip: 'Share (demo)',
          icon: const Icon(Icons.ios_share_rounded),
          onPressed: () => AppSnack.show(context, 'Demo: receipt sharing is not connected.'),
        ),
      ],
      bottomBar: canRefund ? SecondaryButton(label: 'Refund this payment', destructive: true, onPressed: () => _refund(context, ref, p, refundable)) : null,
      children: [
        AppCard(
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Transform.rotate(
                      angle: -0.5,
                      child: Text('DEMO', style: TextStyle(fontSize: 84, fontWeight: FontWeight.w800, color: AppColors.primary.withValues(alpha: 0.06))),
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const BrandMark(size: 28, showWordmark: false),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: Text('FIMER Care', style: AppTypography.heading)),
                      StatusBadge.demo(),
                    ],
                  ),
                  const Divider(height: AppSpacing.xxl),
                  Text(p.amountPaise.inr, style: AppTypography.display, textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.xs),
                  Center(child: StatusBadge.payment(p.status)),
                  const SizedBox(height: AppSpacing.lg),
                  InfoRow('Reference', p.reference),
                  InfoRow('Date', p.createdAt.dateTimeLabel),
                  InfoRow('Type', '${p.kind.label} payment'),
                  InfoRow('Method', p.method.label),
                  InfoRow('Paid by', d.userName(p.payerId)),
                  InfoRow('Client', d.orgName(p.orgId)),
                  if (invoice != null) InfoRow('Invoice', invoice.number),
                  if (ticket != null) InfoRow('Ticket', ticket.number),
                  if (p.failureReason != null) InfoRow('Reason', p.failureReason!, valueColor: AppColors.error),
                ],
              ),
            ],
          ),
        ),
        if (p.status == PaymentStatus.failed)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.sm),
            child: Text('Failed payments never count towards the paid amount.', style: AppTypography.caption),
          ),
        if (refunds.isNotEmpty) ...[
          const SectionHeader('Refunds'),
          for (final r in refunds)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.undo_rounded,
                tone: BadgeTone.warning,
                title: r.amountPaise.inr,
                subtitle: '${r.reference} · ${r.createdAt.dateLabel} · ${r.reason}',
                onTap: () => context.push(Routes.refund(r.id)),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (invoice != null)
          ActionTile(icon: Icons.receipt_long_outlined, title: 'Invoice ${invoice.number}', onTap: () => context.push(Routes.invoice(invoice.id))),
        const SizedBox(height: AppSpacing.sm),
        if (ticket != null)
          ActionTile(
            icon: Icons.confirmation_number_outlined,
            title: ticket.number,
            subtitle: ticket.title,
            onTap: () => context.push(Routes.ticket(ticket.id)),
          ),
      ],
    );
  }
}

class _RefundForm extends StatefulWidget {
  const _RefundForm({required this.max});
  final int max;

  @override
  State<_RefundForm> createState() => _RefundFormState();
}

class _RefundFormState extends State<_RefundForm> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: rupeesText(widget.max));
  final _reason = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _amount,
              label: 'Amount (₹)',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: rupeeInputFormatters,
              validator: (v) {
                final base = Validators.amount(v);
                if (base != null) return base;
                return parseRupeesToPaise(v!)! > widget.max ? 'At most ${widget.max.inr}' : null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _reason, label: 'Reason', validator: (v) => Validators.required(v, 'Reason')),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Record refund (DEMO)',
              destructive: true,
              onPressed: () {
                if (!_form.currentState!.validate()) return;
                Navigator.of(context).pop((parseRupeesToPaise(_amount.text)!, _reason.text.trim()));
              },
            ),
          ],
        ),
      );
}
