import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/payment_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/payment_transaction.dart';
import '../../domain/usecases/payment_usecases.dart';
import '../widgets/demo_payment_flow.dart';

/// Pay an invoice in full or in part with a simulated gateway.
class PayInvoiceScreen extends ConsumerStatefulWidget {
  const PayInvoiceScreen({super.key, required this.invoiceId});
  final String invoiceId;

  @override
  ConsumerState<PayInvoiceScreen> createState() => _PayInvoiceScreenState();
}

class _PayInvoiceScreenState extends ConsumerState<PayInvoiceScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  bool _partial = false;
  PaymentMethod _method = PaymentMethod.upi;
  PaymentOutcome _outcome = PaymentOutcome.success;
  PaymentTransaction? _result;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pay(int outstanding) async {
    if (_partial && !_form.currentState!.validate()) return;
    final amount = _partial ? parseRupeesToPaise(_amount.text)! : outstanding;
    final txn = await ref.actions.call<PaymentTransaction>(
      context,
      (s, a) => s.recordPayment(actor: a, invoiceId: widget.invoiceId, amountPaise: amount, method: _method, outcome: _outcome),
    );
    if (txn != null && mounted) setState(() => _result = txn);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final invoice = d.invoice(widget.invoiceId);
    final allowed = ref.can(Permission.payInvoice) || ref.can(Permission.viewFinance);
    if (invoice == null || !d.canSeeOrg(s, invoice.orgId) || !allowed) {
      return const AppScaffold(title: 'Payment', body: PermissionDeniedState(message: 'You cannot record a payment on this invoice.'));
    }
    final outstanding = d.outstanding(invoice);
    final result = _result;
    if (result != null) {
      return AppScaffold(
        title: 'Payment',
        subtitle: invoice.number,
        body: PaymentResultView(
          payment: result,
          details: [('Invoice', invoice.number), ('Outstanding now', outstanding.inr)],
          onReceipt: () => context.push(Routes.payment(result.id)),
          onDone: () => Navigator.of(context).maybePop(),
          onRetry: () => setState(() => _result = null),
        ),
      );
    }
    if (outstanding == 0) {
      return AppScaffold(
        title: 'Payment',
        subtitle: invoice.number,
        body: EmptyStateWidget(
          icon: Icons.verified_outlined,
          title: 'Paid in full',
          message: 'Nothing is outstanding on ${invoice.number}.',
          actionLabel: 'View invoice',
          onAction: () => context.pushReplacement(Routes.invoice(invoice.id)),
        ),
      );
    }

    final recording = !ref.can(Permission.payInvoice);
    return AppScaffold.list(
      title: recording ? 'Record demo payment' : 'Pay invoice',
      subtitle: '${invoice.number} · ${d.orgName(invoice.orgId)}',
      bottomBar: PrimaryButton(
        label: _partial ? 'Pay amount (DEMO)' : 'Pay ${outstanding.inr} (DEMO)',
        onPressed: () => _pay(outstanding),
      ),
      children: [
        const DemoMoneyBanner(),
        const SizedBox(height: AppSpacing.md),
        PaymentSummaryCard.forInvoice(invoice, d),
        const SizedBox(height: AppSpacing.lg),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Full amount')),
            ButtonSegment(value: true, label: Text('Part payment')),
          ],
          selected: {_partial},
          onSelectionChanged: (v) => setState(() => _partial = v.first),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _partial
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Form(
                    key: _form,
                    child: AppTextField(
                      controller: _amount,
                      label: 'Amount (₹)',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: rupeeInputFormatters,
                      validator: (v) {
                        final base = Validators.amount(v);
                        if (base != null) return base;
                        return parseRupeesToPaise(v!)! > outstanding ? 'Cannot exceed ${outstanding.inr}' : null;
                      },
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text('Settles the full outstanding amount.', style: AppTypography.caption),
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        DemoMethodPicker(
          method: _method,
          onMethod: (m) => setState(() => _method = m),
          outcome: _outcome,
          onOutcome: (o) => setState(() => _outcome = o),
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}
