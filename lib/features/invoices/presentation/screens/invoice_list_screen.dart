import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/models/app_data.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/invoice.dart';

enum _Filter {
  all('All'),
  unpaid('Unpaid'),
  partial('Part paid'),
  paid('Paid'),
  overdue('Overdue');

  const _Filter(this.label);
  final String label;

  bool test(Invoice i, AppData d) => switch (this) {
        all => true,
        unpaid => d.paidAmount(i) == 0 && d.outstanding(i) > 0,
        partial => d.paidAmount(i) > 0 && d.outstanding(i) > 0,
        paid => d.outstanding(i) == 0,
        overdue => d.isOverdue(i),
      };
}

/// Invoices in scope with billed / collected / outstanding totals.
class InvoiceListScreen extends ConsumerStatefulWidget {
  const InvoiceListScreen({super.key});

  @override
  ConsumerState<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends ConsumerState<InvoiceListScreen> {
  _Filter _filter = _Filter.all;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final all = d.invoicesFor(s);
    final q = _query.trim().toLowerCase();
    final shown = all
        .where((i) =>
            _filter.test(i, d) &&
            (q.isEmpty || '${i.number} ${d.ticket(i.ticketId)?.number} ${d.orgName(i.orgId)}'.toLowerCase().contains(q)))
        .toList();
    final summary = d.financeSummary(all);

    return AppScaffold.list(
      title: 'Invoices',
      children: [
        AppCard(
          child: Column(
            children: [
              InfoRow('Billed', summary.invoicedPaise.inr),
              InfoRow('Collected', summary.receivedPaise.inr),
              InfoRow('Outstanding', summary.outstandingPaise.inr, bold: true),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SearchField(hint: 'Invoice, ticket or client', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        FilterChipRow<_Filter>(
          options: _Filter.values,
          selected: _filter,
          onSelected: (f) => setState(() => _filter = f),
          labelOf: (f) => f.label,
          countOf: (f) => all.where((i) => f.test(i, d)).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(icon: Icons.receipt_long_outlined, title: 'No invoices', compact: true)
        else
          for (var i = 0; i < shown.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: InvoiceCard(
                invoice: shown[i],
                data: d,
                index: i,
                showClient: s.activeRole != UserRole.client,
                onTap: () => context.push(Routes.invoice(shown[i].id)),
              ),
            ),
      ],
    );
  }
}
