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
import '../widgets/ticket_list_view.dart';
import '../widgets/ticket_search.dart';

/// "My Jobs" (KT 8.4): categories from new assignment to closed; each card
/// carries customer, product, priority, status, location and assignment date.
class TechnicianJobsScreen extends ConsumerWidget {
  const TechnicianJobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    return TabPage(
      title: 'My jobs',
      subtitle: d.profile(s.user.id)?.zone,
      children: [
        TicketListView(
          tickets: d.ticketsFor(s),
          data: d,
          quickFilters: TicketQuickFilter.technician,
          showClient: true,
          showTechnician: false,
          advancedFilters: true,
          emptyTitle: 'No jobs yet',
          emptyMessage: 'New assignments show up here.',
          cardTrailing: (t) {
            final assignment = d.assignmentsOf(t.id).where((a) => a.technicianId == s.user.id).lastOrNull;
            final pending = assignment?.status == AssignmentStatus.pending;
            return Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.siteAddress ?? d.asset(t.assetId)?.address ?? '',
                        style: AppTypography.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (assignment != null) Text('Assigned ${assignment.assignedAt.dateLabel}', style: AppTypography.caption),
                    ],
                  ),
                ),
                if (pending) TextButton(onPressed: () => context.push(Routes.jobRespond(t.id)), child: const Text('Respond')),
              ],
            );
          },
        ),
      ],
    );
  }
}
