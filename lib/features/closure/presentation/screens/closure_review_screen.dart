import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/closure_summary.dart';

/// Verification before a ticket closes (KT 9.3 "backend verification").
class ClosureReviewScreen extends ConsumerWidget {
  const ClosureReviewScreen({super.key, required this.ticketId});
  final String ticketId;

  Future<void> _approve(BuildContext context, WidgetRef ref, String number) async {
    final ok = await ConfirmationBottomSheet.show(
      context,
      title: 'Close $number?',
      message: 'The ticket is closed, the invoice is generated and the client is asked for feedback.',
      confirmLabel: 'Approve & close',
      icon: Icons.verified_outlined,
    );
    if (!ok || !context.mounted) return;
    await ref.actions.run(context, (s, a) => s.decideClosure.approve(actor: a, ticketId: ticketId), success: '$number closed');
  }

  Future<void> _return(BuildContext context, WidgetRef ref) async {
    final note = await ReasonBottomSheet.show(
      context,
      title: 'Return to the engineer?',
      message: 'The job goes back to “In progress” with your note.',
      confirmLabel: 'Return report',
      hint: 'What is missing or wrong?',
    );
    if (note == null || !context.mounted) return;
    await ref.actions.run(context, (s, a) => s.decideClosure.reject(actor: a, ticketId: ticketId, note: note), success: 'Report returned');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(ticketId);
    if (ticket == null || !d.ticketsFor(s).any((t) => t.id == ticket.id)) {
      return const AppScaffold(title: 'Closure review', body: PermissionDeniedState(message: 'This ticket is not in your scope.'));
    }
    final report = d.closureOf(ticket.id);
    if (report == null) {
      return AppScaffold(
        title: 'Closure review',
        subtitle: ticket.number,
        body: const EmptyStateWidget(icon: Icons.fact_check_outlined, title: 'No closure submitted', message: 'The engineer has not sent a closure report yet.'),
      );
    }
    final pending = report.status == ApprovalStatus.pending;
    final canDecide = pending && ref.can(Permission.approveClosure);
    final estimate = d.estimatesOf(ticket.id).where((e) => e.status == ApprovalStatus.approved).lastOrNull;
    final parts = d.usagesOf(ticket.id).fold<int>(0, (sum, u) => sum + u.totalPaise);
    final expenses = d.expensesOf(ticket.id);
    final estimates = d.estimatesOf(ticket.id);
    final waitingClient = d.workflow.requireEstimateBeforeClosure && estimates.isNotEmpty && estimate == null;

    return AppScaffold.list(
      title: 'Closure review',
      subtitle: '${ticket.number} · ${d.orgName(ticket.orgId)}',
      bottomBar: canDecide
          ? Row(
              children: [
                Expanded(child: SecondaryButton(label: 'Return', destructive: true, onPressed: () => _return(context, ref))),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: PrimaryButton(label: 'Approve', onPressed: waitingClient ? null : () => _approve(context, ref, ticket.number))),
              ],
            )
          : null,
      children: [
        if (waitingClient) ...[
          const AppCard(
            color: AppColors.warningSoft,
            child: Text('The client has not approved the estimate yet, so this ticket cannot be closed.', style: AppTypography.body),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        ActionTile(
          icon: Icons.confirmation_number_outlined,
          title: ticket.title,
          subtitle: 'Open ticket history',
          onTap: () => context.push(Routes.ticket(ticket.id)),
        ),
        const SizedBox(height: AppSpacing.md),
        ClosureSummary(report: report, data: d),
        const SectionHeader('Cost check'),
        AppCard(
          child: Column(
            children: [
              InfoRow('Approved estimate', estimate == null ? 'None' : estimate.totalPaise.inr),
              InfoRow('Parts consumed', parts.inr),
              InfoRow('Labour hours', '${report.labourHours} h'),
              InfoRow('Job expenses', expenses.fold<int>(0, (sum, e) => sum + e.amountPaise).inr),
            ],
          ),
        ),
      ],
    );
  }
}
