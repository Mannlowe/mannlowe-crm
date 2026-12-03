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
import '../../domain/entities/rma_request.dart';

/// One RMA: what, why, evidence and the approval process (KT 16).
class RmaDetailsScreen extends ConsumerWidget {
  const RmaDetailsScreen({super.key, required this.rmaId});
  final String rmaId;

  Future<void> _decide(BuildContext context, WidgetRef ref, RmaRequest rma, bool approve) async {
    String? note;
    if (approve) {
      final ok = await ConfirmationBottomSheet.show(
        context,
        title: 'Approve ${rma.number}?',
        message: 'Replacement stock is reserved from inventory.',
        confirmLabel: 'Approve',
      );
      if (!ok) return;
    } else {
      note = await ReasonBottomSheet.show(context, title: 'Reject ${rma.number}?', confirmLabel: 'Reject RMA');
      if (note == null) return;
    }
    if (!context.mounted) return;
    await ref.actions.run(
      context,
      (s, a) => s.decideRma(actor: a, rma: rma, approve: approve, note: note),
      success: '${rma.number} ${approve ? 'approved' : 'rejected'}',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final rma = d.rmasFor(ref.session).where((r) => r.id == rmaId).firstOrNull;
    if (rma == null) {
      return const AppScaffold(title: 'RMA', body: PermissionDeniedState(message: 'This RMA is not available to you.'));
    }
    final part = d.part(rma.partId);
    final ticket = d.ticket(rma.ticketId);
    final asset = d.asset(rma.assetId);
    final files = d.attachmentsFor(AttachmentOwner.rma, rma.id);
    final canApprove = ref.can(Permission.approveRma);
    final decide = canApprove && rma.status == RmaStatus.requested;
    final advance = canApprove && (rma.status == RmaStatus.approved || rma.status == RmaStatus.shipped);
    final nextLabel = rma.status == RmaStatus.approved ? 'Mark in transit' : 'Mark completed';

    return AppScaffold.list(
      title: rma.number,
      subtitle: ticket == null ? null : '${ticket.number} · ${ticket.title}',
      bottomBar: decide
          ? Row(
              children: [
                Expanded(child: SecondaryButton(label: 'Reject', destructive: true, onPressed: () => _decide(context, ref, rma, false))),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: PrimaryButton(label: 'Approve', onPressed: () => _decide(context, ref, rma, true))),
              ],
            )
          : advance
              ? PrimaryButton(
                  label: nextLabel,
                  onPressed: () => ref.actions.run(context, (s, a) => s.advanceRma(actor: a, rma: rma), success: '${rma.number} updated'),
                )
              : null,
      children: [
        _RmaSteps(status: rma.status),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            children: [
              InfoRow('Product', asset == null ? '—' : '${asset.name} (${asset.serialNumber})'),
              InfoRow('Component', part?.name ?? '—', bold: true),
              InfoRow('Part number', part?.sku ?? '—'),
              InfoRow('Quantity', '${rma.quantity} ${part?.unit ?? ''}'),
              InfoRow('Raised', '${rma.createdAt.dateTimeLabel} · ${d.userName(rma.requestedBy)}'),
              InfoRow('In stock now', '${part?.stock ?? 0} ${part?.unit ?? ''}'),
            ],
          ),
        ),
        const SectionHeader('Fault description'),
        AppCard(child: Text(rma.reason, style: AppTypography.body)),
        if (rma.remarks.isNotEmpty) ...[
          const SectionHeader('Remarks'),
          AppCard(child: Text(rma.remarks, style: AppTypography.body)),
        ],
        if (rma.decisionNote != null && rma.decisionNote!.isNotEmpty) ...[
          const SectionHeader('Reviewer note'),
          AppCard(child: Text('${rma.decisionNote} — ${d.userName(rma.decidedBy)}', style: AppTypography.body)),
        ],
        if (files.isNotEmpty) ...[
          const SectionHeader('Images'),
          AttachmentGrid(
            items: [for (final f in files) AttachmentView.fromAttachment(f)],
            onTap: (v) => context.push(Routes.image(v.id!)),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (ticket != null)
          ActionTile(
            icon: Icons.confirmation_number_outlined,
            title: 'Open ${ticket.number}',
            subtitle: ticket.title,
            onTap: () => context.push(Routes.ticket(ticket.id)),
          ),
      ],
    );
  }
}

class _RmaSteps extends StatelessWidget {
  const _RmaSteps({required this.status});
  final RmaStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == RmaStatus.rejected) {
      return const AppCard(color: AppColors.errorSoft, child: Text('This request was rejected.', style: AppTypography.body));
    }
    const steps = [RmaStatus.requested, RmaStatus.approved, RmaStatus.shipped, RmaStatus.completed];
    final at = steps.indexOf(status);
    return AppCard(
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  Icon(
                    i <= at ? Icons.check_circle_rounded : Icons.circle_outlined,
                    color: i <= at ? AppColors.success : AppColors.border,
                    size: 22,
                  ),
                  const SizedBox(height: 4),
                  Text(steps[i].label, style: AppTypography.caption.copyWith(color: i <= at ? AppColors.textMain : AppColors.textSecondary), textAlign: TextAlign.center),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
