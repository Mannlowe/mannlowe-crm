import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/payment_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/payment_transaction.dart';
import '../../domain/usecases/payment_usecases.dart';
import '../widgets/demo_payment_flow.dart';

/// Advance against a ticket before the invoice exists; it is applied
/// automatically when the invoice is generated.
class PayAdvanceScreen extends ConsumerStatefulWidget {
  const PayAdvanceScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<PayAdvanceScreen> createState() => _PayAdvanceScreenState();
}

class _PayAdvanceScreenState extends ConsumerState<PayAdvanceScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  PaymentMethod _method = PaymentMethod.upi;
  PaymentOutcome _outcome = PaymentOutcome.success;
  PaymentTransaction? _result;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    if (!_form.currentState!.validate()) return;
    final txn = await ref.actions.call<PaymentTransaction>(
      context,
      (s, a) => s.recordAdvancePayment(
        actor: a,
        ticketId: widget.ticketId,
        amountPaise: parseRupeesToPaise(_amount.text)!,
        method: _method,
        outcome: _outcome,
      ),
    );
    if (txn != null && mounted) setState(() => _result = txn);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(widget.ticketId);
    final allowed = ref.can(Permission.payInvoice) || ref.can(Permission.viewFinance);
    if (ticket == null || !d.canSeeOrg(s, ticket.orgId) || !allowed) {
      return const AppScaffold(title: 'Advance payment', body: PermissionDeniedState(message: 'You cannot pay an advance on this ticket.'));
    }
    final result = _result;
    if (result != null) {
      return AppScaffold(
        title: 'Advance payment',
        subtitle: ticket.number,
        body: PaymentResultView(
          payment: result,
          details: [('Ticket', ticket.number), ('Advance held', d.advanceCredit(ticket.id).inr)],
          onReceipt: () => context.push(Routes.payment(result.id)),
          onDone: () => Navigator.of(context).maybePop(),
          onRetry: () => setState(() => _result = null),
        ),
      );
    }
    final invoice = d.invoiceOf(ticket.id);
    if (invoice != null || ticket.status.isTerminal) {
      return AppScaffold(
        title: 'Advance payment',
        subtitle: ticket.number,
        body: EmptyStateWidget(
          icon: Icons.receipt_long_outlined,
          title: invoice != null ? 'Already invoiced' : 'Ticket is closed',
          message: invoice != null ? 'Pay ${invoice.number} instead.' : 'Advances are taken on open tickets.',
          actionLabel: invoice != null ? 'Open invoice' : null,
          onAction: invoice != null ? () => context.pushReplacement(Routes.invoice(invoice.id)) : null,
        ),
      );
    }

    final estimate = d.estimatesOf(ticket.id).where((e) => e.status == ApprovalStatus.approved).lastOrNull;
    final credit = d.advanceCredit(ticket.id);
    return AppScaffold(
      title: 'Advance payment',
      subtitle: '${ticket.number} · ${d.orgName(ticket.orgId)}',
      bottomBar: PrimaryButton(label: 'Pay advance (DEMO)', onPressed: _pay),
      body: Form(
        key: _form,
        child: ListView(
          padding: pagePadding(context),
          children: [
            const DemoMoneyBanner(),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                children: [
                  InfoRow('Request', ticket.title),
                  InfoRow('Approved estimate', estimate == null ? 'Not yet approved' : estimate.totalPaise.inr, bold: true),
                  InfoRow('Advance already held', credit.inr),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (estimate != null) ...[
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final percent in const [25, 50, 100])
                    ActionChip(
                      label: Text('$percent% · ${(estimate.totalPaise * percent ~/ 100).inr}'),
                      onPressed: () => setState(() => _amount.text = rupeesText(estimate.totalPaise * percent ~/ 100)),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            AppTextField(
              controller: _amount,
              label: 'Advance amount (₹)',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: rupeeInputFormatters,
              validator: (v) {
                final base = Validators.amount(v);
                if (base != null) return base;
                final paise = parseRupeesToPaise(v!)!;
                return estimate != null && paise + credit > estimate.totalPaise ? 'Advance cannot exceed the estimate' : null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            DemoMethodPicker(
              method: _method,
              onMethod: (m) => setState(() => _method = m),
              outcome: _outcome,
              onOutcome: (o) => setState(() => _outcome = o),
            ),
          ],
        ),
      ),
    );
  }
}

/// Paise to the text a rupee field expects ("1250.50").
String rupeesText(int paise) => paise % 100 == 0 ? '${paise ~/ 100}' : (paise / 100).toStringAsFixed(2);
