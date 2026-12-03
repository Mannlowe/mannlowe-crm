import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';

/// All client organisations (administration).
class OrganizationsScreen extends ConsumerStatefulWidget {
  const OrganizationsScreen({super.key});

  @override
  ConsumerState<OrganizationsScreen> createState() => _OrganizationsScreenState();
}

class _OrganizationsScreenState extends ConsumerState<OrganizationsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final canManage = ref.can(Permission.manageOrganizations);
    final q = _query.trim().toLowerCase();
    final orgs = d.orgs.where((o) => q.isEmpty || '${o.name} ${o.city}'.toLowerCase().contains(q)).toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    return AppScaffold.list(
      title: 'Organisations',
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => context.push(Routes.adminOrganizationNew),
              icon: const Icon(Icons.domain_add_outlined),
              label: const Text('Add client'),
            )
          : null,
      children: [
        SearchField(hint: 'Search organisation or city', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        if (orgs.isEmpty)
          const EmptyStateWidget(title: 'No organisations', compact: true)
        else
          for (final o in orgs)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.apartment_outlined,
                title: o.name,
                subtitle:
                    '${o.city} · ${d.userName(o.managerId)} · ${d.tickets.where((t) => t.orgId == o.id).length} tickets · ${d.assets.where((a) => a.orgId == o.id).length} assets',
                trailing: o.active ? null : const StatusBadge('Inactive', tone: BadgeTone.neutral, dense: true),
                onTap: () => context.push(canManage ? Routes.adminOrganization(o.id) : Routes.client(o.id)),
              ),
            ),
        const SizedBox(height: 72),
      ],
    );
  }
}
