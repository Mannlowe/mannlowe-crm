import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/estimate.dart';

/// One quotation: breakdown, client decision and revision history.
class EstimateDetailsScreen extends ConsumerWidget {
  const EstimateDetailsScreen({super.key, required this.estimateId});
  final String estimateId;

  Future<void> _decide(BuildContext context, WidgetRef ref, Estimate e, bool approve) async {
    String? note;
    if (approve) {
      final ok = await ConfirmationBottomSheet.show(
        context,
        title: 'Approve ${e.number}?',
        message: 'Total ${e.totalPaise.inr}. The team can then proceed with the work.',
        confirmLabel: 'Approve estimate',
      );
      if (!ok) return;
    } else {
      note = await ReasonBottomSheet.show(context, title: 'Reject ${e.number}?', confirmLabel: 'Reject estimate', hint: 'What should change?');
      if (note == null) return;
    }
    if (!context.mounted) return;
    await ref.actions.run(
      context,
      (s, a) => s.decideEstimate(actor: a, estimate: e, approve: approve, note: note),
      success: approve ? 'Estimate approved' : 'Estimate rejected',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final e = d.estimates.where((x) => x.id == estimateId).firstOrNull;
    if (e == null || !d.canSeeOrg(s, e.orgId)) {
      return const AppScaffold(title: 'Estimate', body: PermissionDeniedState(message: 'This estimate is not part of your account.'));
    }
    final ticket = d.ticket(e.ticketId);
    final revisions = d.estimatesOf(e.ticketId).where((x) => x.id != e.id).toList().reversed.toList();
    final pending = e.status == ApprovalStatus.pending;
    final clientDecides = pending && ref.can(Permission.approveEstimate);
    final canRevise = pending && (s.activeRole == UserRole.manager || s.activeRole == UserRole.supervisor);
    final advance = e.status == ApprovalStatus.approved &&
        ref.can(Permission.payInvoice) &&
        d.invoiceOf(e.ticketId) == null &&
        (ticket?.status.acceptsAdvance ?? false) &&
        d.advanceCredit(e.ticketId) == 0;

    return AppScaffold.list(
      title: e.number,
      subtitle: ticket == null ? null : '${ticket.number} · ${ticket.title}',
      bottomBar: clientDecides
          ? Row(
              children: [
                Expanded(child: SecondaryButton(label: 'Reject', destructive: true, onPressed: () => _decide(context, ref, e, false))),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: PrimaryButton(label: 'Approve', onPressed: () => _decide(context, ref, e, true))),
              ],
            )
          : canRevise
              ? PrimaryButton(label: 'Revise estimate', onPressed: () => context.push(Routes.newEstimate(e.ticketId)))
              : advance
                  ? PrimaryButton(label: 'Pay advance', onPressed: () => context.push(Routes.payAdvance(e.ticketId)))
                  : null,
      children: [
        AppCard(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: Text(e.totalPaise.inr, style: AppTypography.display)),
                  StatusBadge.approval(e.status),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              InfoRow('Prepared by', d.userName(e.createdBy)),
              InfoRow('Sent', e.createdAt.dateTimeLabel),
              if (e.decidedAt != null) InfoRow('Decided', e.decidedAt!.dateTimeLabel),
              if (e.note != null && e.note!.isNotEmpty) InfoRow('Note', e.note!),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ChargeBreakdownCard(charges: e.charges, title: 'Breakdown'),
        if (revisions.isNotEmpty) ...[
          const SectionHeader('Other versions'),
          for (final r in revisions)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.history_rounded,
                title: '${r.number} · ${r.totalPaise.inr}',
                subtitle: r.createdAt.dateLabel,
                trailing: StatusBadge.approval(r.status, dense: true),
                showChevron: false,
                onTap: () => context.pushReplacement(Routes.estimate(r.id)),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (ticket != null)
          ActionTile(icon: Icons.confirmation_number_outlined, title: 'Open ${ticket.number}', subtitle: d.orgName(e.orgId), onTap: () => context.push(Routes.ticket(ticket.id))),
      ],
    );
  }
}
