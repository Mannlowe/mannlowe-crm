import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';

/// Return requests in scope, pending ones first.
class RmaListScreen extends ConsumerStatefulWidget {
  const RmaListScreen({super.key});

  @override
  ConsumerState<RmaListScreen> createState() => _RmaListScreenState();
}

class _RmaListScreenState extends ConsumerState<RmaListScreen> {
  RmaStatus? _filter;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final all = d.rmasFor(ref.session)
      ..sort((a, b) {
        final pa = a.status == RmaStatus.requested ? 0 : 1, pb = b.status == RmaStatus.requested ? 0 : 1;
        return pa != pb ? pa.compareTo(pb) : b.createdAt.compareTo(a.createdAt);
      });
    final q = _query.trim().toLowerCase();
    final shown = all
        .where((r) =>
            (_filter == null || r.status == _filter) &&
            (q.isEmpty || '${r.number} ${d.part(r.partId)?.name} ${d.ticket(r.ticketId)?.number} ${r.reason}'.toLowerCase().contains(q)))
        .toList();

    return AppScaffold.list(
      title: 'RMA requests',
      children: [
        SearchField(hint: 'Search RMA, part, ticket', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        FilterChipRow<RmaStatus?>(
          options: const [null, ...RmaStatus.values],
          selected: _filter,
          onSelected: (v) => setState(() => _filter = v),
          labelOf: (v) => v?.label ?? 'All',
          countOf: (v) => v == null ? all.length : all.where((r) => r.status == v).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(icon: Icons.assignment_return_outlined, title: 'No RMA requests', compact: true)
        else
          for (final r in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: AppCard(
                onTap: () => context.push(Routes.rma(r.id)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(r.number, style: AppTypography.label),
                        const SizedBox(width: AppSpacing.sm),
                        StatusBadge.rma(r.status, dense: true),
                        const Spacer(),
                        Text(r.createdAt.dateLabel, style: AppTypography.caption),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text('${d.part(r.partId)?.name} × ${r.quantity}', style: AppTypography.bodyStrong),
                    Text('${d.ticket(r.ticketId)?.number ?? ''} · ${d.userName(r.requestedBy)}', style: AppTypography.caption),
                    Text(r.reason, style: AppTypography.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
