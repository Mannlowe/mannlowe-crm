import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/job_expense.dart';

/// Approve or reject technicians' job expenses.
class ExpenseReviewScreen extends ConsumerStatefulWidget {
  const ExpenseReviewScreen({super.key});

  @override
  ConsumerState<ExpenseReviewScreen> createState() => _ExpenseReviewScreenState();
}

class _ExpenseReviewScreenState extends ConsumerState<ExpenseReviewScreen> {
  ApprovalStatus? _filter = ApprovalStatus.pending;

  Future<void> _decide(JobExpense e, bool approve) async {
    if (!approve) {
      final ok = await ConfirmationBottomSheet.show(
        context,
        title: 'Reject this expense?',
        message: '${e.amountPaise.inr} · ${e.note}',
        confirmLabel: 'Reject',
        destructive: true,
      );
      if (!ok) return;
    }
    if (!mounted) return;
    await ref.actions.run(
      context,
      (s, a) => s.decideExpense(actor: a, expense: e, approve: approve),
      success: 'Expense ${approve ? 'approved' : 'rejected'}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final all = d.expensesFor(ref.session);
    final shown = _filter == null ? all : all.where((e) => e.status == _filter).toList();
    int total(ApprovalStatus s) => all.where((e) => e.status == s).fold(0, (sum, e) => sum + e.amountPaise);
    final canDecide = ref.can(Permission.approveExpense);

    return AppScaffold.list(
      title: 'Job expenses',
      children: [
        AppCard(
          child: Column(
            children: [
              InfoRow('Waiting for approval', total(ApprovalStatus.pending).inr, bold: true),
              InfoRow('Approved', total(ApprovalStatus.approved).inr),
              InfoRow('Rejected', total(ApprovalStatus.rejected).inr),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FilterChipRow<ApprovalStatus?>(
          options: const [null, ...ApprovalStatus.values],
          selected: _filter,
          onSelected: (v) => setState(() => _filter = v),
          labelOf: (v) => v?.label ?? 'All',
          countOf: (v) => v == null ? all.length : all.where((e) => e.status == v).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(icon: Icons.done_all_rounded, title: 'Nothing to review', compact: true)
        else
          for (final e in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: AppCard(
                onTap: () => context.push(Routes.ticket(e.ticketId)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('${e.category.label} · ${e.amountPaise.inr}', style: AppTypography.bodyStrong)),
                        StatusBadge.approval(e.status, dense: true),
                      ],
                    ),
                    Text('${d.userName(e.technicianId)} · ${d.ticket(e.ticketId)?.number ?? ''} · ${e.at.dateLabel}', style: AppTypography.caption),
                    const SizedBox(height: AppSpacing.xs),
                    Text(e.note, style: AppTypography.body),
                    if (canDecide && e.status == ApprovalStatus.pending) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(child: SecondaryButton(label: 'Reject', destructive: true, onPressed: () => _decide(e, false))),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(child: PrimaryButton(label: 'Approve', onPressed: () => _decide(e, true))),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
