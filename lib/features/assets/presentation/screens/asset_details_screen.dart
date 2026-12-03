import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';

/// One piece of equipment: identity, warranty, open requests and history.
class AssetDetailsScreen extends ConsumerWidget {
  const AssetDetailsScreen({super.key, required this.assetId});
  final String assetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final asset = d.asset(assetId);
    final tickets = d.ticketsFor(s).where((t) => t.assetId == assetId).toList();
    // Technicians see equipment only through a job on it.
    final visible = asset != null && (d.canSeeOrg(s, asset.orgId) || tickets.isNotEmpty);
    if (!visible) {
      return const AppScaffold(title: 'Equipment', body: PermissionDeniedState(message: 'This equipment is not part of your account.'));
    }

    final open = tickets.where((t) => t.status.isActive).toList();
    final past = tickets.where((t) => t.status.isTerminal).toList();
    final covered = asset.underWarranty(d.now);
    final total = asset.warrantyUntil.difference(asset.installedOn).inDays;
    final used = d.now.difference(asset.installedOn).inDays;
    final left = asset.warrantyUntil.difference(d.now).inDays;

    return AppScaffold.list(
      title: asset.name,
      subtitle: asset.model,
      bottomBar: ref.can(Permission.createTicket)
          ? PrimaryButton(
              label: 'Raise a request',
              icon: Icons.add_rounded,
              onPressed: () => context.push('${Routes.newTicket}?asset=${asset.id}'),
            )
          : null,
      children: [
        AppCard(
          child: Column(
            children: [
              InfoRow('Serial number', asset.serialNumber, bold: true),
              InfoRow('Model', asset.model),
              InfoRow('Capacity', '${asset.capacityKw.toStringAsFixed(asset.capacityKw % 1 == 0 ? 0 : 1)} kW'),
              InfoRow('Owner', d.orgName(asset.orgId)),
              InfoRow('Site', asset.address),
              InfoRow('Installed', asset.installedOn.dateLabel),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Warranty', style: AppTypography.heading)),
                  StatusBadge(covered ? 'In warranty' : 'Expired', tone: covered ? BadgeTone.success : BadgeTone.warning),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ProgressBar(
                value: total <= 0 ? 1 : (used / total).clamp(0, 1).toDouble(),
                color: !covered ? AppColors.warning : (left <= 90 ? AppColors.warning : AppColors.success),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                covered ? 'Valid until ${asset.warrantyUntil.dateLabel} · $left days left' : 'Ended on ${asset.warrantyUntil.dateLabel}',
                style: AppTypography.caption,
              ),
            ],
          ),
        ),
        const SectionHeader('Open requests'),
        if (open.isEmpty)
          const AppCard(child: EmptyStateWidget(icon: Icons.check_circle_outline_rounded, title: 'Nothing open', compact: true))
        else
          for (var i = 0; i < open.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: TicketCard(ticket: open[i], data: d, index: i, onTap: () => context.push(Routes.ticket(open[i].id))),
            ),
        const SectionHeader('Service history'),
        if (past.isEmpty)
          const AppCard(child: EmptyStateWidget(icon: Icons.history_rounded, title: 'No past service yet', compact: true))
        else
          for (final t in past)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.build_circle_outlined,
                title: '${t.number} · ${t.title}',
                subtitle: d.closureOf(t.id)?.resolution ?? t.status.label,
                trailing: Text((t.closedAt ?? t.updatedAt).dateLabel, style: AppTypography.caption),
                showChevron: false,
                onTap: () => context.push(Routes.ticket(t.id)),
              ),
            ),
      ],
    );
  }
}
