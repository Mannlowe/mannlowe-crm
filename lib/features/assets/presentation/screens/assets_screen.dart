import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/models/app_data.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/equipment_asset.dart';

enum _Warranty {
  all('All'),
  covered('In warranty'),
  expiring('Expiring soon'),
  expired('Expired');

  const _Warranty(this.label);
  final String label;

  bool matches(EquipmentAsset a, DateTime now) => switch (this) {
        all => true,
        covered => a.underWarranty(now),
        expiring => a.underWarranty(now) && a.warrantyUntil.difference(now).inDays <= 90,
        expired => !a.underWarranty(now),
      };
}

/// The equipment installed for the client (or the organisations in scope).
class AssetsScreen extends ConsumerStatefulWidget {
  const AssetsScreen({super.key});

  @override
  ConsumerState<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends ConsumerState<AssetsScreen> {
  String _query = '';
  _Warranty _filter = _Warranty.all;

  bool _matches(EquipmentAsset a, AppData d) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return '${a.name} ${a.model} ${a.serialNumber} ${a.site} ${d.orgName(a.orgId)}'.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final isClient = s.activeRole == UserRole.client;
    final all = d.assetsFor(s);
    final shown = all.where((a) => _filter.matches(a, d.now) && _matches(a, d)).toList();

    return AppScaffold.list(
      title: isClient ? 'My equipment' : 'Equipment',
      subtitle: isClient ? d.orgName(s.user.orgId) : null,
      children: [
        SearchField(hint: 'Search name, model, serial…', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        FilterChipRow<_Warranty>(
          options: _Warranty.values,
          selected: _filter,
          onSelected: (f) => setState(() => _filter = f),
          labelOf: (f) => f.label,
          countOf: (f) => all.where((a) => f.matches(a, d.now)).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          EmptyStateWidget(
            icon: Icons.solar_power_outlined,
            title: all.isEmpty ? 'No equipment registered' : 'No matching equipment',
            compact: true,
          )
        else
          for (var i = 0; i < shown.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: FadeSlideIn(index: i, child: _AssetCard(asset: shown[i], data: d, showClient: !isClient)),
            ),
      ],
    );
  }
}

class _AssetCard extends StatelessWidget {
  const _AssetCard({required this.asset, required this.data, required this.showClient});
  final EquipmentAsset asset;
  final AppData data;
  final bool showClient;

  @override
  Widget build(BuildContext context) {
    final covered = asset.underWarranty(data.now);
    final open = data.tickets.where((t) => t.assetId == asset.id && t.status.isActive).length;
    return AppCard(
      onTap: () => context.push(Routes.asset(asset.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconWell(Icons.solar_power_outlined),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(asset.name, style: AppTypography.bodyStrong),
                Text('${asset.model} · ${asset.serialNumber}', style: AppTypography.caption),
                Text(showClient ? '${data.orgName(asset.orgId)} · ${asset.site}' : asset.site, style: AppTypography.caption),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    StatusBadge(
                      covered ? 'Warranty to ${asset.warrantyUntil.dateLabel}' : 'Out of warranty',
                      tone: covered ? BadgeTone.success : BadgeTone.warning,
                      dense: true,
                    ),
                    if (open > 0) StatusBadge('$open open', tone: BadgeTone.primary, dense: true),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
