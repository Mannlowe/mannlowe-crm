import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/payment_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/payment_transaction.dart';

/// Every (simulated) payment in scope, grouped by month.
class PaymentHistoryScreen extends ConsumerStatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  ConsumerState<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends ConsumerState<PaymentHistoryScreen> {
  PaymentStatus? _filter;
  String _query = '';

  Future<void> _resolve(PaymentTransaction txn, bool received) async {
    final ok = await ConfirmationBottomSheet.show(
      context,
      title: received ? 'Mark as received?' : 'Mark as failed?',
      message: '${txn.reference} · ${txn.amountPaise.inr} (DEMO)',
      confirmLabel: received ? 'Mark received' : 'Mark failed',
      destructive: !received,
    );
    if (!ok || !mounted) return;
    await ref.actions.run(
      context,
      (s, a) => s.resolvePendingPayment(actor: a, txn: txn, received: received),
      success: received ? 'Payment received' : 'Payment marked failed',
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final all = d.paymentsFor(ref.session);
    final q = _query.trim().toLowerCase();
    final shown = all.where((p) {
      if (_filter != null && p.status != _filter) return false;
      if (q.isEmpty) return true;
      return '${p.reference} ${d.invoice(p.invoiceId)?.number} ${d.ticket(p.ticketId)?.number} ${d.orgName(p.orgId)}'.toLowerCase().contains(q);
    }).toList();
    final received = shown.where((p) => p.status.countsAsReceived).fold<int>(0, (sum, p) => sum + p.amountPaise);
    final month = DateFormat('MMMM yyyy');
    final canResolve = ref.can(Permission.viewFinance);

    final children = <Widget>[
      SearchField(hint: 'Reference, invoice, ticket, client', onChanged: (v) => setState(() => _query = v)),
      const SizedBox(height: AppSpacing.md),
      FilterChipRow<PaymentStatus?>(
        options: const [null, PaymentStatus.paid, PaymentStatus.pending, PaymentStatus.failed, PaymentStatus.refunded],
        selected: _filter,
        onSelected: (v) => setState(() => _filter = v),
        labelOf: (v) => v?.label ?? 'All',
        countOf: (v) => v == null ? all.length : all.where((p) => p.status == v).length,
      ),
      const SizedBox(height: AppSpacing.md),
      AppCard(
        child: Column(
          children: [
            InfoRow('Transactions', '${shown.length}'),
            InfoRow('Money received', received.inr, bold: true),
          ],
        ),
      ),
    ];
    if (shown.isEmpty) {
      children.add(const Padding(
        padding: EdgeInsets.only(top: AppSpacing.xl),
        child: EmptyStateWidget(icon: Icons.payments_outlined, title: 'No payments', compact: true),
      ));
    }
    String? group;
    for (var i = 0; i < shown.length; i++) {
      final p = shown[i];
      final label = month.format(p.createdAt);
      if (label != group) {
        group = label;
        children.add(SectionHeader(label));
      }
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: PaymentTile(payment: p, data: d, index: i, onTap: () => context.push(Routes.payment(p.id))),
      ));
      if (canResolve && p.status == PaymentStatus.pending) {
        children.add(Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(onPressed: () => _resolve(p, false), child: const Text('Mark failed')),
            TextButton(onPressed: () => _resolve(p, true), child: const Text('Mark received')),
          ],
        ));
      }
    }
    return AppScaffold.list(title: 'Payment history', children: children);
  }
}
