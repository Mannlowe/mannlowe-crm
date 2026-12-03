import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/models/app_data.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/audit_event.dart';

/// Append-only audit history (KT 9.2). No edit or delete: corrections add a
/// new, compensating event.
class AuditLogScreen extends ConsumerStatefulWidget {
  const AuditLogScreen({super.key});

  @override
  ConsumerState<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends ConsumerState<AuditLogScreen> {
  String _query = '';
  String? _entity;
  int _limit = 60;

  String? _routeFor(AuditEvent e, AppData d) => switch (e.entityType) {
        'ticket' => d.ticket(e.entityId) == null ? null : Routes.ticket(e.entityId),
        'invoice' => d.invoice(e.entityId) == null ? null : Routes.invoice(e.entityId),
        'payment' => Routes.payment(e.entityId),
        'estimate' => Routes.estimate(e.entityId),
        'rma' => Routes.rma(e.entityId),
        'user' => Routes.adminUser(e.entityId),
        'organization' => Routes.adminOrganization(e.entityId),
        _ => null,
      };

  void _details(AuditEvent e, AppData d) {
    final route = _routeFor(e, d);
    FormSheet.show<void>(
      context,
      title: e.action,
      subtitle: e.id,
      builder: (sheet) => Column(
        children: [
          InfoRow('Actor', '${e.actorName} (${e.actorId})'),
          InfoRow('Role', e.actorRole),
          InfoRow('Entity', '${e.entityType} · ${e.entityId}'),
          if (e.previousValue != null) InfoRow('Previous', e.previousValue!),
          if (e.newValue != null) InfoRow('New value', e.newValue!),
          if (e.remarks != null) InfoRow('Remarks', e.remarks!),
          InfoRow('When', e.at.dateTimeLabel),
          if (route != null) ...[
            const SizedBox(height: AppSpacing.md),
            SecondaryButton(
              label: 'Open ${e.entityType}',
              onPressed: () {
                Navigator.of(sheet).pop();
                context.push(route);
              },
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    if (!ref.can(Permission.viewAuditLogs)) {
      return const AppScaffold(title: 'Audit log', body: PermissionDeniedState(message: 'Only administrators view the audit log.'));
    }
    final all = d.audit.toList()..sort((a, b) => b.at.compareTo(a.at));
    final entities = all.map((e) => e.entityType).toSet().toList()..sort();
    final q = _query.trim().toLowerCase();
    final shown = all
        .where((e) =>
            (_entity == null || e.entityType == _entity) &&
            (q.isEmpty || '${e.actorName} ${e.action} ${e.entityId} ${e.newValue} ${e.remarks}'.toLowerCase().contains(q)))
        .toList();
    final day = DateFormat('EEEE, d MMM yyyy');
    final children = <Widget>[
      SearchField(hint: 'Search actor, action, entity', onChanged: (v) => setState(() => _query = v)),
      const SizedBox(height: AppSpacing.md),
      FilterChipRow<String?>(
        options: [null, ...entities],
        selected: _entity,
        onSelected: (v) => setState(() => _entity = v),
        labelOf: (v) => v ?? 'All',
      ),
      const SizedBox(height: AppSpacing.sm),
      Text('${shown.length} events', style: AppTypography.caption),
    ];
    String? group;
    for (final e in shown.take(_limit)) {
      final label = day.format(e.at);
      if (label != group) {
        group = label;
        children.add(SectionHeader(label));
      }
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: AppCard(
          onTap: () => _details(e, d),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(e.action, style: AppTypography.bodyStrong)),
                  Text(e.at.timeLabel, style: AppTypography.caption),
                ],
              ),
              Text('${e.actorName} · ${e.actorRole} · ${e.entityType} ${e.entityId}', style: AppTypography.caption),
              if (e.previousValue != null || e.newValue != null)
                Text('${e.previousValue ?? '—'} → ${e.newValue ?? '—'}', style: AppTypography.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ));
    }
    if (shown.isEmpty) {
      children.add(const Padding(padding: EdgeInsets.only(top: AppSpacing.xl), child: EmptyStateWidget(title: 'No events', compact: true)));
    }
    if (shown.length > _limit) {
      children.add(SecondaryButton(label: 'Show more', onPressed: () => setState(() => _limit += 60)));
    }
    return AppScaffold.list(title: 'Audit log', children: children);
  }
}
