import 'package:flutter/material.dart' hide Feedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/models/app_data.dart';
import '../../../../shared/providers/providers.dart';
import '../../../tickets/domain/entities/ticket.dart';

/// Closed and cancelled requests, newest first, grouped by month.
class ServiceHistoryScreen extends ConsumerStatefulWidget {
  const ServiceHistoryScreen({super.key});

  @override
  ConsumerState<ServiceHistoryScreen> createState() => _ServiceHistoryScreenState();
}

class _ServiceHistoryScreenState extends ConsumerState<ServiceHistoryScreen> {
  String _query = '';
  String? _assetId;

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final past = d.ticketsFor(s).where((t) => t.status.isTerminal).toList()
      ..sort((a, b) => (b.closedAt ?? b.updatedAt).compareTo(a.closedAt ?? a.updatedAt));
    final q = _query.trim().toLowerCase();
    final shown = past.where((t) {
      if (_assetId != null && t.assetId != _assetId) return false;
      if (q.isEmpty) return true;
      return '${t.number} ${t.title} ${d.asset(t.assetId)?.name ?? ''} ${d.assignedTechnician(t.id)?.name ?? ''}'.toLowerCase().contains(q);
    }).toList();

    final assetIds = past.map((t) => t.assetId).toSet().toList();
    final month = DateFormat('MMMM yyyy');
    final children = <Widget>[
      SearchField(hint: 'Search number, title, engineer…', onChanged: (v) => setState(() => _query = v)),
      const SizedBox(height: AppSpacing.md),
      AppDropdown<String?>(
        label: 'Equipment',
        hint: 'All equipment',
        value: _assetId,
        options: [
          const DropdownOption<String?>(null, 'All equipment'),
          for (final id in assetIds) DropdownOption<String?>(id, d.asset(id)?.name ?? id),
        ],
        onChanged: (v) => setState(() => _assetId = v),
      ),
      const SizedBox(height: AppSpacing.md),
    ];

    if (shown.isEmpty) {
      children.add(EmptyStateWidget(
        icon: Icons.history_rounded,
        title: past.isEmpty ? 'No service history yet' : 'Nothing matches',
        message: past.isEmpty ? 'Completed requests will be listed here.' : null,
        compact: true,
      ));
    } else {
      String? group;
      for (var i = 0; i < shown.length; i++) {
        final t = shown[i];
        final label = month.format(t.closedAt ?? t.updatedAt);
        if (label != group) {
          group = label;
          children.add(SectionHeader(label));
        }
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: _HistoryCard(ticket: t, data: d, isClient: s.activeRole == UserRole.client),
        ));
      }
    }

    return AppScaffold.list(title: 'Service history', children: children);
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.ticket, required this.data, required this.isClient});
  final Ticket ticket;
  final AppData data;
  final bool isClient;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    final closure = data.closureOf(t.id);
    final feedback = data.feedbackOf(t.id);
    final invoice = data.invoiceOf(t.id);
    final engineer = data.assignedTechnician(t.id);
    return AppCard(
      onTap: () => context.push(Routes.ticket(t.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(t.number, style: AppTypography.label.copyWith(color: AppColors.primary)),
              const SizedBox(width: AppSpacing.sm),
              StatusBadge.ticket(t.status, dense: true),
              const Spacer(),
              Text((t.closedAt ?? t.updatedAt).dateLabel, style: AppTypography.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(t.title, style: AppTypography.bodyStrong),
          Text(
            '${data.asset(t.assetId)?.name ?? 'Equipment'}${engineer == null ? '' : ' · ${engineer.name}'}',
            style: AppTypography.caption,
          ),
          if (closure != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(closure.resolution, style: AppTypography.body, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
          if (t.status == TicketStatus.closed) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                if (feedback != null)
                  RatingStars(value: feedback.average, size: 18)
                else if (isClient)
                  TextButton.icon(
                    onPressed: () => context.push(Routes.feedback(t.id)),
                    icon: const Icon(Icons.star_outline_rounded, size: 18),
                    label: const Text('Rate service'),
                  ),
                const Spacer(),
                if (invoice != null) ...[
                  Text('${invoice.totalPaise.inr} · ', style: AppTypography.caption),
                  StatusBadge.payment(data.invoiceStatus(invoice), dense: true),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
