import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../../invoices/domain/entities/invoice.dart';

/// What each client still owes, aged by due date.
class OutstandingBalancesScreen extends ConsumerStatefulWidget {
  const OutstandingBalancesScreen({super.key});

  @override
  ConsumerState<OutstandingBalancesScreen> createState() => _OutstandingBalancesScreenState();
}

class _OutstandingBalancesScreenState extends ConsumerState<OutstandingBalancesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final open = d.invoicesFor(ref.session).where((i) => d.outstanding(i) > 0).toList();
    int ageDays(Invoice i) => d.now.difference(i.dueAt).inDays;
    int bucket(bool Function(int days) test) => open.where((i) => test(ageDays(i))).fold(0, (sum, i) => sum + d.outstanding(i));
    final current = bucket((days) => days <= 0);
    final month = bucket((days) => days > 0 && days <= 30);
    final older = bucket((days) => days > 30);
    final total = current + month + older;

    final byOrg = <String, List<Invoice>>{};
    for (final i in open) {
      (byOrg[i.orgId] ??= []).add(i);
    }
    int owed(String org) => byOrg[org]!.fold(0, (sum, i) => sum + d.outstanding(i));
    final q = _query.trim().toLowerCase();
    final orgs = byOrg.keys.where((o) => q.isEmpty || d.orgName(o).toLowerCase().contains(q)).toList()
      ..sort((a, b) => owed(b).compareTo(owed(a)));

    return AppScaffold.list(
      title: 'Outstanding balances',
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total outstanding', style: AppTypography.caption),
              Text(total.inr, style: AppTypography.display),
              const SizedBox(height: AppSpacing.md),
              InfoRow('Not yet due', current.inr),
              InfoRow('1–30 days overdue', month.inr, valueColor: month > 0 ? AppColors.warning : null),
              InfoRow('Over 30 days', older.inr, valueColor: older > 0 ? AppColors.error : null),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SearchField(hint: 'Search client', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        if (orgs.isEmpty)
          const EmptyStateWidget(icon: Icons.verified_outlined, title: 'No outstanding balances', compact: true)
        else
          for (final org in orgs)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: AppCard(
                padding: EdgeInsets.zero,
                child: ExpansionTile(
                  shape: const Border(),
                  title: Text(d.orgName(org), style: AppTypography.bodyStrong),
                  subtitle: Text('${byOrg[org]!.length} invoice(s)', style: AppTypography.caption),
                  trailing: Text(owed(org).inr, style: AppTypography.bodyStrong),
                  childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
                  children: [
                    for (final i in byOrg[org]!)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(i.number, style: AppTypography.body),
                        subtitle: Text(
                          ageDays(i) > 0 ? 'Overdue ${ageDays(i)} days' : 'Due ${i.dueAt.dateLabel}',
                          style: AppTypography.caption.copyWith(color: ageDays(i) > 0 ? AppColors.error : null),
                        ),
                        trailing: Text(d.outstanding(i).inr, style: AppTypography.bodyStrong),
                        onTap: () => context.push(Routes.invoice(i.id)),
                      ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
