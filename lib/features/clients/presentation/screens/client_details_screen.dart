import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';

/// One client organisation: contacts, equipment, jobs and money.
class ClientDetailsScreen extends ConsumerWidget {
  const ClientDetailsScreen({super.key, required this.orgId});
  final String orgId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final org = d.org(orgId);
    if (org == null || !d.canSeeOrg(s, org.id)) {
      return const AppScaffold(title: 'Client', body: PermissionDeniedState(message: 'This client is not one of your accounts.'));
    }
    final tickets = d.tickets.where((t) => t.orgId == org.id).toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final active = tickets.where((t) => t.status.isActive).toList();
    final assets = d.assets.where((a) => a.orgId == org.id).toList();
    final covered = assets.where((a) => a.underWarranty(d.now)).length;
    final invoices = d.invoices.where((i) => i.orgId == org.id).toList();
    final summary = d.financeSummary(invoices);
    final users = d.users.where((u) => u.orgId == org.id).toList();

    return AppScaffold.list(
      title: org.name,
      subtitle: '${org.industry} · ${org.city}',
      children: [
        AppCard(
          child: Column(
            children: [
              InfoRow('Contact', org.contactName, bold: true),
              InfoRow('Mobile', org.contactPhone),
              InfoRow('Email', org.contactEmail),
              InfoRow('Address', org.address),
              InfoRow('Region', org.region),
              InfoRow('Account manager', d.userName(org.managerId)),
              InfoRow('App users', users.isEmpty ? 'None' : users.map((u) => u.name).join(', ')),
            ],
          ),
        ),
        if (ref.can(Permission.viewFinance)) ...[
          const SectionHeader('Account'),
          AppCard(
            onTap: () => context.push(Routes.invoices),
            child: Column(
              children: [
                InfoRow('Billed', summary.invoicedPaise.inr),
                InfoRow('Collected', summary.receivedPaise.inr),
                InfoRow('Outstanding', summary.outstandingPaise.inr, bold: true),
              ],
            ),
          ),
        ],
        SectionHeader('Equipment (${assets.length})'),
        Text('$covered under warranty', style: AppTypography.caption),
        const SizedBox(height: AppSpacing.sm),
        for (final a in assets)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: ActionTile(
              icon: Icons.solar_power_outlined,
              title: a.name,
              subtitle: '${a.model} · ${a.serialNumber}',
              onTap: () => context.push(Routes.asset(a.id)),
            ),
          ),
        SectionHeader('Requests (${active.length} active, ${tickets.length - active.length} past)'),
        if (tickets.isEmpty)
          const AppCard(child: EmptyStateWidget(title: 'No requests yet', compact: true))
        else
          for (var i = 0; i < tickets.take(6).length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: TicketCard(ticket: tickets[i], data: d, index: i, onTap: () => context.push(Routes.ticket(tickets[i].id))),
            ),
      ],
    );
  }
}
