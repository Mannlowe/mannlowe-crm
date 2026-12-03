import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';

/// The client accounts this manager looks after.
class ManagerClientsScreen extends ConsumerStatefulWidget {
  const ManagerClientsScreen({super.key});

  @override
  ConsumerState<ManagerClientsScreen> createState() => _ManagerClientsScreenState();
}

class _ManagerClientsScreenState extends ConsumerState<ManagerClientsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final q = _query.trim().toLowerCase();
    final orgs = d.orgsFor(s).where((o) => q.isEmpty || '${o.name} ${o.city} ${o.contactName}'.toLowerCase().contains(q)).toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    return TabPage(
      title: 'Clients',
      subtitle: '${d.orgsFor(s).length} accounts',
      children: [
        SearchField(hint: 'Search client, city, contact', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        if (orgs.isEmpty)
          const EmptyStateWidget(icon: Icons.apartment_outlined, title: 'No clients', compact: true)
        else
          for (var i = 0; i < orgs.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: FadeSlideIn(
                index: i,
                child: Builder(builder: (context) {
                  final org = orgs[i];
                  final tickets = d.tickets.where((t) => t.orgId == org.id).toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
                  final active = tickets.where((t) => t.status.isActive).length;
                  final owed = d.invoices.where((inv) => inv.orgId == org.id).fold<int>(0, (sum, inv) => sum + d.outstanding(inv));
                  return AppCard(
                    onTap: () => context.push(Routes.client(org.id)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            UserAvatar(name: org.name),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(org.name, style: AppTypography.bodyStrong),
                                  Text('${org.industry} · ${org.city}', style: AppTypography.caption),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: [
                            StatusBadge('$active active', tone: BadgeTone.primary, dense: true),
                            if (owed > 0) StatusBadge('${owed.inr} due', tone: BadgeTone.warning, dense: true),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${org.contactName} · ${org.contactPhone}${tickets.isEmpty ? '' : ' · active ${tickets.first.updatedAt.relativeTo(d.now)}'}',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
      ],
    );
  }
}
