import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/models/app_data.dart';
import '../../../../shared/providers/providers.dart';
import '../../../assignments/domain/usecases/technician_match.dart';
import '../../domain/entities/ticket.dart';
import '../widgets/ticket_search.dart';

enum _Queue {
  unassigned('Unassigned'),
  declined('Declined'),
  waiting('Awaiting acceptance'),
  escalated('Escalated');

  const _Queue(this.label);
  final String label;

  bool test(Ticket t, AppData d) => switch (this) {
        unassigned => t.status == TicketStatus.open && d.currentAssignment(t.id) == null,
        declined => t.status == TicketStatus.open && d.assignmentsOf(t.id).any((a) => a.status == AssignmentStatus.rejected),
        waiting => t.status == TicketStatus.assigned,
        escalated => t.escalated && t.status.isActive,
      };
}

/// Unassigned ticket queue, most urgent first, with a suggested engineer.
class SupervisorQueueScreen extends ConsumerStatefulWidget {
  const SupervisorQueueScreen({super.key});

  @override
  ConsumerState<SupervisorQueueScreen> createState() => _SupervisorQueueScreenState();
}

class _SupervisorQueueScreenState extends ConsumerState<SupervisorQueueScreen> {
  _Queue _queue = _Queue.unassigned;
  String _query = '';

  String? _suggestion(AppData d, Ticket t) {
    final region = d.asset(t.assetId)?.region;
    final urgent = t.priority.index >= TicketPriority.high.index;
    final declined = d.assignmentsOf(t.id).where((a) => a.status == AssignmentStatus.rejected).map((a) => a.technicianId).toSet();
    String? best;
    var bestScore = double.negativeInfinity;
    for (final u in d.technicianUsers.where((u) => u.active && !declined.contains(u.id))) {
      final p = d.profile(u.id);
      final score = TechnicianMatch.evaluate(
        categoryId: t.categoryId,
        siteRegion: region,
        skills: p?.skills ?? const [],
        zone: p?.zone ?? '',
        availability: d.availabilityOf(u.id),
        activeJobs: d.activeJobCount(u.id),
        rating: p?.rating ?? 0,
      ).score(urgent: urgent);
      if (score > bestScore) {
        bestScore = score;
        best = u.name;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final all = d.ticketsFor(ref.session);
    final shown = all.where((t) => _queue.test(t, d) && ticketMatchesQuery(t, d, _query)).toList()
      ..sort((a, b) {
        final byPriority = b.priority.index.compareTo(a.priority.index);
        return byPriority != 0 ? byPriority : a.slaDueAt.compareTo(b.slaDueAt);
      });

    return TabPage(
      title: 'Queue',
      subtitle: 'Most urgent first',
      children: [
        SearchField(hint: 'Search number, client, product', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        FilterChipRow<_Queue>(
          options: _Queue.values,
          selected: _queue,
          onSelected: (q) => setState(() => _queue = q),
          labelOf: (q) => q.label,
          countOf: (q) => all.where((t) => q.test(t, d)).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(icon: Icons.done_all_rounded, title: 'Queue is clear', message: 'Nothing is waiting in this view.', compact: true)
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
                    const Icon(Icons.auto_awesome_outlined, size: 16),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'Suggested: ${_suggestion(d, shown[i]) ?? 'nobody'}',
                        style: AppTypography.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.push(Routes.assign(shown[i].id)),
                      child: Text(shown[i].status == TicketStatus.open ? 'Assign' : 'Reassign'),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
