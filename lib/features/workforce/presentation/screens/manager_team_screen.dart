import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../../dashboard/presentation/widgets/dashboard_widgets.dart';

/// Technician workload and availability (spec 4.17).
class ManagerTeamScreen extends ConsumerStatefulWidget {
  const ManagerTeamScreen({super.key});

  @override
  ConsumerState<ManagerTeamScreen> createState() => _ManagerTeamScreenState();
}

class _ManagerTeamScreenState extends ConsumerState<ManagerTeamScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final q = _query.trim().toLowerCase();
    final techs = d.technicianUsers.where((u) => u.active).toList()
      ..sort((a, b) => d.activeJobCount(b.id).compareTo(d.activeJobCount(a.id)));
    final shown = techs.where((u) => q.isEmpty || '${u.name} ${d.profile(u.id)?.zone}'.toLowerCase().contains(q)).toList();
    int count(TechnicianAvailability a) => techs.where((u) => d.availabilityOf(u.id) == a).length;

    return TabPage(
      title: 'Team',
      subtitle: '${techs.length} field engineers',
      headerActions: [AppIconButton(icon: Icons.groups_2_outlined, tooltip: 'My team', onPressed: () => context.push(Routes.team))],
      children: [
        MetricGrid(
          columns: 3,
          height: 120,
          children: [
            MetricCard(label: 'Available', value: count(TechnicianAvailability.available), tone: BadgeTone.success),
            MetricCard(label: 'On a job', value: count(TechnicianAvailability.busy), tone: BadgeTone.warning),
            MetricCard(label: 'Off duty', value: count(TechnicianAvailability.offDuty), tone: BadgeTone.neutral),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SearchField(hint: 'Search engineer or zone', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(title: 'No engineer matches', compact: true)
        else
          for (var i = 0; i < shown.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: FadeSlideIn(index: i, child: TechnicianWorkloadTile(data: d, userId: shown[i].id)),
            ),
      ],
    );
  }
}
