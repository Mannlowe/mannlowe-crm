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
import '../../../../shared/providers/providers.dart';

/// The technician's completed jobs with ratings and time on site.
class WorkHistoryScreen extends ConsumerStatefulWidget {
  const WorkHistoryScreen({super.key});

  @override
  ConsumerState<WorkHistoryScreen> createState() => _WorkHistoryScreenState();
}

class _WorkHistoryScreenState extends ConsumerState<WorkHistoryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final done = d.ticketsFor(s).where((t) => t.status == TicketStatus.closed).toList()
      ..sort((a, b) => (b.closedAt ?? b.updatedAt).compareTo(a.closedAt ?? a.updatedAt));
    final q = _query.trim().toLowerCase();
    final shown = done
        .where((t) => q.isEmpty || '${t.number} ${t.title} ${d.orgName(t.orgId)} ${d.asset(t.assetId)?.name}'.toLowerCase().contains(q))
        .toList();
    final rating = d.ratingOf(s.user.id);
    final avgHours = done.isEmpty
        ? null
        : done.fold<int>(0, (sum, t) => sum + (t.closedAt ?? t.updatedAt).difference(t.createdAt).inHours) / done.length;
    final month = DateFormat('MMMM yyyy');

    final children = <Widget>[
      MetricGrid(
        columns: 3,
        height: 120,
        children: [
          MetricCard(label: 'Jobs closed', value: done.length),
          MetricCard(label: 'Rating', value: rating ?? 0, format: (v) => rating == null ? '—' : v.toStringAsFixed(1), tone: BadgeTone.warning),
          MetricCard(label: 'Avg. to close', value: avgHours ?? 0, format: (v) => '${v.round()} h', tone: BadgeTone.success),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      SearchField(hint: 'Search number, customer, equipment', onChanged: (v) => setState(() => _query = v)),
    ];
    if (shown.isEmpty) {
      children.add(const Padding(
        padding: EdgeInsets.only(top: AppSpacing.xl),
        child: EmptyStateWidget(icon: Icons.history_rounded, title: 'No completed jobs', compact: true),
      ));
    }
    String? group;
    for (final t in shown) {
      final label = month.format(t.closedAt ?? t.updatedAt);
      if (label != group) {
        group = label;
        children.add(SectionHeader(label));
      }
      final closure = d.closureOf(t.id);
      final feedback = d.feedbackOf(t.id);
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: AppCard(
          onTap: () => context.push(Routes.ticket(t.id)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(t.number, style: AppTypography.label.copyWith(color: AppColors.primary)),
                  const Spacer(),
                  Text((t.closedAt ?? t.updatedAt).dateLabel, style: AppTypography.caption),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(t.title, style: AppTypography.bodyStrong),
              Text('${d.orgName(t.orgId)} · ${d.asset(t.assetId)?.name ?? ''}', style: AppTypography.caption),
              if (closure != null) Text(closure.resolution, style: AppTypography.body, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  if (feedback != null) RatingStars(value: feedback.average, size: 16),
                  const Spacer(),
                  if (closure != null) Text('${closure.labourHours} h on site', style: AppTypography.caption),
                ],
              ),
            ],
          ),
        ),
      ));
    }
    return AppScaffold.list(title: 'Work history', children: children);
  }
}
