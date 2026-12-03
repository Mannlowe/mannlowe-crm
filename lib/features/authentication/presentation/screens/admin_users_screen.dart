import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/providers.dart';

/// User list with role and status filters (spec 4.18).
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _query = '';
  UserRole? _role;

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final q = _query.trim().toLowerCase();
    final shown = d.users
        .where((u) => (_role == null || u.hasRole(_role!)) && (q.isEmpty || '${u.name} ${u.email} ${u.phone} ${d.orgName(u.orgId)}'.toLowerCase().contains(q)))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    return TabPage(
      title: 'Users',
      subtitle: '${d.users.where((u) => u.active).length} active of ${d.users.length}',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.adminUserNew),
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Add user'),
      ),
      children: [
        SearchField(hint: 'Search name, email, phone, client', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        FilterChipRow<UserRole?>(
          options: const [null, ...UserRole.values],
          selected: _role,
          onSelected: (v) => setState(() => _role = v),
          labelOf: (v) => v?.label ?? 'All',
          countOf: (v) => v == null ? d.users.length : d.users.where((u) => u.hasRole(v)).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(title: 'No users match', compact: true)
        else
          for (final u in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                onTap: () => context.push(Routes.adminUser(u.id)),
                child: Row(
                  children: [
                    UserAvatar(name: u.name, seed: u.photoSeed),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.name, style: AppTypography.bodyStrong),
                          Text(u.orgId == null ? u.email : '${d.orgName(u.orgId)} · ${u.email}', style: AppTypography.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (final r in u.roles) StatusBadge(r.label, tone: BadgeTone.primary, dense: true),
                              if (!u.active) const StatusBadge('Inactive', tone: BadgeTone.neutral, dense: true),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 72),
      ],
    );
  }
}
