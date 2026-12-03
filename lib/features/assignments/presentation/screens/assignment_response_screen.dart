import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';

/// A technician accepts a new job or declines it with a reason (KT 8.6 / 9.7).
class AssignmentResponseScreen extends ConsumerStatefulWidget {
  const AssignmentResponseScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<AssignmentResponseScreen> createState() => _AssignmentResponseScreenState();
}

class _AssignmentResponseScreenState extends ConsumerState<AssignmentResponseScreen> {
  bool _accepted = false;

  Future<void> _accept(String assignmentId) async {
    final ok = await ref.actions.run(context, (s, a) => s.respondToAssignment.accept(actor: a, assignmentId: assignmentId));
    if (ok && mounted) setState(() => _accepted = true);
  }

  Future<void> _decline(String assignmentId, String number) async {
    final reason = await ReasonBottomSheet.show(
      context,
      title: 'Decline $number?',
      message: 'The coordinator is told why and assigns someone else.',
      confirmLabel: 'Decline job',
      hint: 'Why can\'t you take it?',
    );
    if (reason == null || !mounted) return;
    final ok = await ref.actions.run(
      context,
      (s, a) => s.respondToAssignment.reject(actor: a, assignmentId: assignmentId, reason: reason),
      success: 'Job declined',
    );
    if (ok && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(widget.ticketId);
    if (_accepted && ticket != null) {
      return AppScaffold(
        title: 'Job accepted',
        subtitle: ticket.number,
        body: EmptyStateWidget(
          icon: Icons.check_circle_outline_rounded,
          title: 'You are on ${ticket.number}',
          message: 'Book the customer visit next so they know when to expect you.',
          actionLabel: 'Schedule visit',
          onAction: () => context.pushReplacement(Routes.jobSchedule(ticket.id)),
        ),
      );
    }
    final pending = ticket == null ? null : d.pendingAssignmentFor(ticket.id, s.user.id);
    if (ticket == null || pending == null) {
      return AppScaffold(
        title: 'New assignment',
        body: EmptyStateWidget(
          icon: Icons.assignment_turned_in_outlined,
          title: 'Nothing to respond to',
          message: 'This job is not waiting for your answer. It may have been reassigned.',
          actionLabel: ticket != null && d.ticketsFor(s).any((t) => t.id == ticket.id) ? 'Open ticket' : null,
          onAction: ticket == null ? null : () => context.pushReplacement(Routes.ticket(ticket.id)),
        ),
      );
    }
    final asset = d.asset(ticket.assetId);
    return AppScaffold.list(
      title: 'New assignment',
      subtitle: ticket.number,
      bottomBar: Row(
        children: [
          Expanded(child: SecondaryButton(label: 'Decline', destructive: true, onPressed: () => _decline(pending.id, ticket.number))),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: PrimaryButton(label: 'Accept job', onPressed: () => _accept(pending.id))),
        ],
      ),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [StatusBadge.priority(ticket.priority), StatusBadge.sla(ticket.slaState(d.now))],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(ticket.title, style: AppTypography.title),
              const SizedBox(height: AppSpacing.xs),
              Text(ticket.description, style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
            ],
          ),
        ),
        const SectionHeader('Assignment'),
        AppCard(
          child: Column(
            children: [
              InfoRow('Assigned', pending.assignedAt.dateTimeLabel),
              InfoRow('Assigned by', d.userName(pending.assignedBy)),
              InfoRow('Service type', d.categoryName(ticket.categoryId)),
              InfoRow('Resolve by', '${ticket.slaDueAt.dateTimeLabel} (${slaText(ticket, d.now)})'),
            ],
          ),
        ),
        const SectionHeader('Customer & product'),
        AppCard(
          child: Column(
            children: [
              InfoRow('Customer', d.orgName(ticket.orgId)),
              InfoRow('Contact', ticket.contactName ?? '—'),
              InfoRow('Mobile', ticket.contactPhone ?? '—'),
              InfoRow('Address', ticket.siteAddress ?? asset?.address ?? '—'),
              InfoRow('Product', asset == null ? '—' : '${asset.name} (${asset.model})'),
              InfoRow('Serial', asset?.serialNumber ?? '—'),
            ],
          ),
        ),
        if (d.assignmentsOf(ticket.id).any((a) => a.status == AssignmentStatus.rejected)) ...[
          const SectionHeader('Earlier answers'),
          for (final a in d.assignmentsOf(ticket.id).where((a) => a.status == AssignmentStatus.rejected))
            Text('${d.userName(a.technicianId)} declined: ${a.reason}', style: AppTypography.caption),
        ],
      ],
    );
  }
}
