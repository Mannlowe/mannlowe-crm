import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../../assignments/domain/usecases/assign_technician.dart';
import '../../domain/entities/ticket.dart';

enum _Risk {
  all('All'),
  escalated('Escalated'),
  breached('SLA breached'),
  atRisk('At risk');

  const _Risk(this.label);
  final String label;

  bool test(Ticket t, DateTime now) => switch (this) {
        all => true,
        escalated => t.escalated,
        breached => t.slaState(now) == SlaState.breached,
        atRisk => t.slaState(now) == SlaState.atRisk,
      };
}

/// Escalated and SLA-risk tickets, most urgent first (KT 9.15 monitor / escalate).
class EscalationQueueScreen extends ConsumerStatefulWidget {
  const EscalationQueueScreen({super.key});

  @override
  ConsumerState<EscalationQueueScreen> createState() => _EscalationQueueScreenState();
}

class _EscalationQueueScreenState extends ConsumerState<EscalationQueueScreen> {
  _Risk _risk = _Risk.all;

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final all = d.alertTicketsFor(ref.session);
    final shown = all.where((t) => _risk.test(t, d.now)).toList();
    return AppScaffold.list(
      title: 'Escalations',
      children: [
        FilterChipRow<_Risk>(
          options: _Risk.values,
          selected: _risk,
          onSelected: (r) => setState(() => _risk = r),
          labelOf: (r) => r.label,
          countOf: (r) => all.where((t) => r.test(t, d.now)).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(icon: Icons.verified_outlined, title: 'No escalations', message: 'Everything is within its service level.', compact: true)
        else
          for (var i = 0; i < shown.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: TicketCard(
                ticket: shown[i],
                data: d,
                index: i,
                showClient: true,
                onTap: () => context.push(Routes.ticket(shown[i].id)),
                trailing: Row(
                  children: [
                    Expanded(
                      child: Text(
                        shown[i].escalationReason ?? slaText(shown[i], d.now),
                        style: AppTypography.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (ref.can(Permission.assignTechnician) && AssignTechnician.assignable.contains(shown[i].status))
                      TextButton(
                        onPressed: () => context.push(Routes.assign(shown[i].id)),
                        child: Text(d.assignedTechnician(shown[i].id) == null ? 'Assign' : 'Reassign'),
                      ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
