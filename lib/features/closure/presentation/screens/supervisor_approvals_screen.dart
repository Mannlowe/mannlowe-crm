import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/models/app_data.dart';
import '../../../../shared/providers/providers.dart';
import '../../../rma/domain/entities/rma_request.dart';
import '../../../service_activity/domain/entities/job_expense.dart';

enum _Queue {
  closures('Closures'),
  rma('RMA'),
  expenses('Expenses'),
  estimates('Estimates');

  const _Queue(this.label);
  final String label;
}

/// Everything waiting for a supervisor decision, in one place.
class SupervisorApprovalsScreen extends ConsumerStatefulWidget {
  const SupervisorApprovalsScreen({super.key});

  @override
  ConsumerState<SupervisorApprovalsScreen> createState() => _SupervisorApprovalsScreenState();
}

class _SupervisorApprovalsScreenState extends ConsumerState<SupervisorApprovalsScreen> {
  _Queue _queue = _Queue.closures;

  Future<void> _decideRma(RmaRequest rma, bool approve) async {
    String? note;
    if (!approve) {
      note = await ReasonBottomSheet.show(context, title: 'Reject ${rma.number}?', confirmLabel: 'Reject RMA');
      if (note == null) return;
    } else {
      final ok = await ConfirmationBottomSheet.show(context, title: 'Approve ${rma.number}?', message: 'Replacement stock is reserved.', confirmLabel: 'Approve');
      if (!ok) return;
    }
    if (!mounted) return;
    await ref.actions.run(context, (s, a) => s.decideRma(actor: a, rma: rma, approve: approve, note: note), success: '${rma.number} ${approve ? 'approved' : 'rejected'}');
  }

  Future<void> _decideExpense(JobExpense expense, bool approve) async {
    if (!approve) {
      final ok = await ConfirmationBottomSheet.show(context, title: 'Reject this expense?', message: '${expense.amountPaise.inr} · ${expense.note}', confirmLabel: 'Reject', destructive: true);
      if (!ok) return;
    }
    if (!mounted) return;
    await ref.actions.run(context, (s, a) => s.decideExpense(actor: a, expense: expense, approve: approve), success: 'Expense ${approve ? 'approved' : 'rejected'}');
  }

  int _count(AppData d, _Queue q) => switch (q) {
        _Queue.closures => d.pendingClosuresFor(ref.session).length,
        _Queue.rma => d.pendingRmasFor(ref.session).length,
        _Queue.expenses => d.pendingExpensesFor(ref.session).length,
        _Queue.estimates => d.pendingEstimatesFor(ref.session).length,
      };

  List<Widget> _items(AppData d) {
    final s = ref.session;
    switch (_queue) {
      case _Queue.closures:
        return [
          for (final c in d.pendingClosuresFor(s))
            ActionTile(
              icon: Icons.fact_check_outlined,
              title: '${d.ticket(c.ticketId)?.number} · ${c.summary}',
              subtitle: 'Submitted ${c.submittedAt.relativeTo(d.now)} by ${d.userName(c.submittedBy)}',
              onTap: () => context.push(Routes.closureReview(c.ticketId)),
            ),
        ];
      case _Queue.rma:
        return [
          for (final r in d.pendingRmasFor(s))
            _ApprovalCard(
              title: '${r.number} · ${d.part(r.partId)?.name} × ${r.quantity}',
              subtitle: '${d.ticket(r.ticketId)?.number} · ${d.userName(r.requestedBy)} · ${r.createdAt.relativeTo(d.now)}',
              detail: r.reason,
              onOpen: () => context.push(Routes.rma(r.id)),
              onApprove: ref.can(Permission.approveRma) ? () => _decideRma(r, true) : null,
              onReject: ref.can(Permission.approveRma) ? () => _decideRma(r, false) : null,
            ),
        ];
      case _Queue.expenses:
        return [
          for (final e in d.pendingExpensesFor(s))
            _ApprovalCard(
              title: '${e.category.label} · ${e.amountPaise.inr}',
              subtitle: '${d.ticket(e.ticketId)?.number} · ${d.userName(e.technicianId)} · ${e.at.dateLabel}',
              detail: e.note,
              onOpen: () => context.push(Routes.ticket(e.ticketId)),
              onApprove: ref.can(Permission.approveExpense) ? () => _decideExpense(e, true) : null,
              onReject: ref.can(Permission.approveExpense) ? () => _decideExpense(e, false) : null,
            ),
        ];
      case _Queue.estimates:
        return [
          if (d.pendingEstimatesFor(s).isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text('Estimates are approved by the client; shown here to follow up.', style: AppTypography.caption),
            ),
          for (final e in d.pendingEstimatesFor(s))
            ActionTile(
              icon: Icons.request_quote_outlined,
              title: '${e.number} · ${e.totalPaise.inr}',
              subtitle: '${d.ticket(e.ticketId)?.number} · ${d.orgName(e.orgId)} · sent ${e.createdAt.relativeTo(d.now)}',
              onTap: () => context.push(Routes.estimate(e.id)),
            ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final items = _items(d);
    return TabPage(
      title: 'Approvals',
      subtitle: '${_Queue.values.take(3).fold<int>(0, (sum, q) => sum + _count(d, q))} waiting for a decision',
      children: [
        FilterChipRow<_Queue>(
          options: _Queue.values,
          selected: _queue,
          onSelected: (q) => setState(() => _queue = q),
          labelOf: (q) => q.label,
          countOf: (q) => _count(d, q),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_count(d, _queue) == 0)
          const EmptyStateWidget(icon: Icons.done_all_rounded, title: 'All caught up', message: 'Nothing is waiting in this queue.', compact: true)
        else
          for (var i = 0; i < items.length; i++)
            Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: FadeSlideIn(index: i, child: items[i])),
      ],
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  const _ApprovalCard({required this.title, required this.subtitle, required this.detail, required this.onOpen, this.onApprove, this.onReject});

  final String title;
  final String subtitle;
  final String detail;
  final VoidCallback onOpen;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTypography.bodyStrong),
            Text(subtitle, style: AppTypography.caption),
            const SizedBox(height: AppSpacing.xs),
            Text(detail, style: AppTypography.body, maxLines: 3, overflow: TextOverflow.ellipsis),
            if (onApprove != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(child: SecondaryButton(label: 'Reject', destructive: true, onPressed: onReject)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: PrimaryButton(label: 'Approve', onPressed: onApprove)),
                ],
              ),
            ],
          ],
        ),
      );
}
