import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../../dashboard/presentation/widgets/dashboard_widgets.dart';
import '../widgets/mock_workload_map.dart';

/// Engineers by workload and availability, with a schematic map.
class SupervisorTechniciansScreen extends ConsumerStatefulWidget {
  const SupervisorTechniciansScreen({super.key});

  @override
  ConsumerState<SupervisorTechniciansScreen> createState() => _SupervisorTechniciansScreenState();
}

class _SupervisorTechniciansScreenState extends ConsumerState<SupervisorTechniciansScreen> {
  TechnicianAvailability? _availability;

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final techs = d.technicianUsers.where((u) => u.active).toList()
      ..sort((a, b) => d.activeJobCount(b.id).compareTo(d.activeJobCount(a.id)));
    final shown = _availability == null ? techs : techs.where((u) => d.availabilityOf(u.id) == _availability).toList();

    return TabPage(
      title: 'Technicians',
      subtitle: 'Heaviest workload first',
      children: [
        MockWorkloadMap(data: d),
        const SizedBox(height: AppSpacing.md),
        FilterChipRow<TechnicianAvailability?>(
          options: const [null, ...TechnicianAvailability.values],
          selected: _availability,
          onSelected: (v) => setState(() => _availability = v),
          labelOf: (v) => v?.label ?? 'All',
          countOf: (v) => v == null ? techs.length : techs.where((u) => d.availabilityOf(u.id) == v).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(title: 'Nobody in this state', compact: true)
        else
          for (final u in shown)
            Padding(padding: const EdgeInsets.only(bottom: AppSpacing.md), child: TechnicianWorkloadTile(data: d, userId: u.id)),
      ],
    );
  }
}
