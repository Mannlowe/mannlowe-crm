import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../../assignments/domain/usecases/assign_technician.dart';
import '../../domain/entities/ticket.dart';

/// Assign / reassign / escalate under a ticket card (KT 9.15 administrator
/// actions), shown only when the role and the ticket allow them.
class TicketQuickActions extends ConsumerWidget {
  const TicketQuickActions({super.key, required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final assignable = ref.can(Permission.assignTechnician) && AssignTechnician.assignable.contains(ticket.status);
    final escalatable = ref.can(Permission.escalateTicket) && ticket.status.isActive && !ticket.escalated;
    final holder = d.assignedTechnician(ticket.id);
    if (!assignable && !escalatable) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(
          child: Text(
            holder == null ? 'No engineer yet' : holder.name,
            style: AppTypography.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (escalatable)
          TextButton(
            onPressed: () async {
              final reason = await ReasonBottomSheet.show(
                context,
                title: 'Escalate ${ticket.number}?',
                confirmLabel: 'Escalate',
                hint: 'Why does it need attention?',
                destructive: false,
              );
              if (reason == null || !context.mounted) return;
              await ref.actions.run(context, (s, a) => s.escalateTicket(actor: a, ticketId: ticket.id, reason: reason), success: '${ticket.number} escalated');
            },
            child: const Text('Escalate'),
          ),
        if (assignable) TextButton(onPressed: () => context.push(Routes.assign(ticket.id)), child: Text(holder == null ? 'Assign' : 'Reassign')),
      ],
    );
  }
}
