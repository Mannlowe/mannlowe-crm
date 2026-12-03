import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';

/// Estimates in scope; coordinators can start a new one from a ticket.
class EstimateListScreen extends ConsumerStatefulWidget {
  const EstimateListScreen({super.key});

  @override
  ConsumerState<EstimateListScreen> createState() => _EstimateListScreenState();
}

class _EstimateListScreenState extends ConsumerState<EstimateListScreen> {
  ApprovalStatus? _filter;

  Future<void> _newEstimate() async {
    final d = ref.data;
    final candidates = d
        .ticketsFor(ref.session)
        .where((t) => t.status.isActive && d.invoiceOf(t.id) == null && !d.estimatesOf(t.id).any((e) => e.status == ApprovalStatus.pending))
        .toList();
    final picked = await FormSheet.show<String>(
      context,
      title: 'New estimate for…',
      builder: (sheet) => candidates.isEmpty
          ? const EmptyStateWidget(title: 'No ticket needs an estimate', compact: true)
          : Column(
              children: [
                for (final t in candidates.take(12))
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: ActionTile(
                      icon: Icons.confirmation_number_outlined,
                      title: '${t.number} · ${t.title}',
                      subtitle: d.orgName(t.orgId),
                      onTap: () => Navigator.of(sheet).pop(t.id),
                    ),
                  ),
              ],
            ),
    );
    if (picked != null && mounted) context.push(Routes.newEstimate(picked));
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final all = d.estimatesFor(s);
    final shown = _filter == null ? all : all.where((e) => e.status == _filter).toList();
    final canCreate = s.activeRole == UserRole.manager || s.activeRole == UserRole.supervisor;

    return AppScaffold.list(
      title: 'Estimates',
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(onPressed: _newEstimate, icon: const Icon(Icons.add_rounded), label: const Text('New estimate'))
          : null,
      children: [
        FilterChipRow<ApprovalStatus?>(
          options: const [null, ...ApprovalStatus.values],
          selected: _filter,
          onSelected: (v) => setState(() => _filter = v),
          labelOf: (v) => v == null ? 'All' : (v == ApprovalStatus.pending ? 'Awaiting approval' : v.label),
          countOf: (v) => v == null ? all.length : all.where((e) => e.status == v).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(icon: Icons.request_quote_outlined, title: 'No estimates', compact: true)
        else
          for (final e in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.request_quote_outlined,
                title: '${e.number} · ${e.totalPaise.inr}',
                subtitle: '${d.ticket(e.ticketId)?.number} · ${d.orgName(e.orgId)} · ${e.createdAt.dateLabel}',
                trailing: StatusBadge.approval(e.status, dense: true),
                showChevron: false,
                onTap: () => context.push(Routes.estimate(e.id)),
              ),
            ),
      ],
    );
  }
}
