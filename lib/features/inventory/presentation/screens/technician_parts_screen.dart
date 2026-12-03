import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/spare_part.dart';
import '../widgets/part_picker.dart';

/// Spare parts list (KT 15.5): available stock, search, category filter and
/// "add to a job" for the engineer's on-site tickets.
class TechnicianPartsScreen extends ConsumerStatefulWidget {
  const TechnicianPartsScreen({super.key});

  @override
  ConsumerState<TechnicianPartsScreen> createState() => _TechnicianPartsScreenState();
}

class _TechnicianPartsScreenState extends ConsumerState<TechnicianPartsScreen> {
  String _query = '';
  String? _category;

  Future<void> _details(SparePart part) async {
    final d = ref.data;
    final s = ref.session;
    final onSite = d
        .ticketsFor(s)
        .where((t) => t.status.allowsSiteWork && d.currentAssignment(t.id)?.technicianId == s.user.id && d.currentAssignment(t.id)?.status == AssignmentStatus.accepted)
        .toList();
    final picked = await FormSheet.show<String>(
      context,
      title: part.name,
      subtitle: '${part.sku} · ${part.stock} ${part.unit} in ${part.warehouse}',
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoRow('Category', part.category),
          InfoRow('Unit price', part.unitPricePaise.inr),
          InfoRow('Reorder level', '${part.reorderLevel} ${part.unit}'),
          const SectionHeader('Add to a job'),
          if (onSite.isEmpty)
            const Text('You have no job at the on-site stage right now.', style: AppTypography.caption)
          else
            for (final t in onSite)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ActionTile(
                  icon: Icons.add_rounded,
                  title: '${t.number} · ${t.title}',
                  subtitle: d.orgName(t.orgId),
                  onTap: () => Navigator.of(sheet).pop(t.id),
                ),
              ),
        ],
      ),
    );
    if (picked != null && mounted) context.push(Routes.jobAddPart(picked));
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final categories = d.parts.map((p) => p.category).toSet().toList()..sort();
    final q = _query.trim().toLowerCase();
    final parts = d.parts.where((p) => (_category == null || p.category == _category) && (q.isEmpty || '${p.name} ${p.sku}'.toLowerCase().contains(q))).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final recent = d.partUsages.where((u) => u.addedBy == s.user.id).toList()..sort((a, b) => b.at.compareTo(a.at));

    return TabPage(
      title: 'Parts',
      subtitle: '${d.parts.length} items · ${d.parts.where((p) => p.lowStock).length} low',
      children: [
        SearchField(hint: 'Search name or part number', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        FilterChipRow<String?>(
          options: [null, ...categories],
          selected: _category,
          onSelected: (v) => setState(() => _category = v),
          labelOf: (v) => v ?? 'All',
        ),
        const SizedBox(height: AppSpacing.md),
        if (parts.isEmpty)
          const EmptyStateWidget(title: 'No matching part', compact: true)
        else
          for (final p in parts)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: PartTile(part: p, onTap: () => _details(p)),
            ),
        if (recent.isNotEmpty) ...[
          const SectionHeader('Your recent usage'),
          for (final u in recent.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.history_rounded,
                title: '${d.part(u.partId)?.name} × ${u.quantity}',
                subtitle: '${d.ticket(u.ticketId)?.number ?? ''} · ${u.at.dateLabel}',
                onTap: () => context.push(Routes.ticket(u.ticketId)),
              ),
            ),
        ],
      ],
    );
  }
}
