import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../../tickets/domain/entities/ticket.dart';

/// Common guard for the on-site screens: only the assigned engineer, and only
/// when the ticket's stage allows what the screen records.
class FieldJobGate extends ConsumerWidget {
  const FieldJobGate({
    super.key,
    required this.ticketId,
    required this.title,
    required this.allowed,
    required this.closedMessage,
    required this.builder,
  });

  final String ticketId;
  final String title;
  final bool Function(Ticket ticket) allowed;
  final String closedMessage;
  final Widget Function(BuildContext context, Ticket ticket) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(ticketId);
    final mine = ticket != null &&
        d.assignmentsOf(ticket.id).any((a) => a.technicianId == s.user.id && a.status == AssignmentStatus.accepted);
    if (ticket == null || !mine) {
      return AppScaffold(title: title, body: const PermissionDeniedState(message: 'Only the engineer on this job can record this.'));
    }
    if (!allowed(ticket)) {
      return AppScaffold(
        title: title,
        subtitle: ticket.number,
        body: EmptyStateWidget(
          icon: Icons.lock_clock_outlined,
          title: 'Not available at this stage',
          message: closedMessage,
          actionLabel: 'Update status',
          onAction: () => context.pushReplacement(Routes.jobProgress(ticket.id)),
        ),
      );
    }
    return builder(context, ticket);
  }
}

/// One-line reminder of which job the screen belongs to.
class JobHeader extends ConsumerWidget {
  const JobHeader({super.key, required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        onTap: () => context.push(Routes.ticket(ticket.id)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${ticket.number} · ${d.orgName(ticket.orgId)}', style: AppTypography.label),
                  const SizedBox(height: 2),
                  Text(ticket.title, style: AppTypography.bodyStrong, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            StatusBadge.ticket(ticket.status, dense: true),
          ],
        ),
      ),
    );
  }
}
