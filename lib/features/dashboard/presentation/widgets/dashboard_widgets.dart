import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/models/app_data.dart';
import '../../../tickets/domain/entities/ticket.dart';

/// Ticket counts grouped into the stages people talk about.
List<ChartDatum> statusMix(Iterable<Ticket> tickets) {
  int count(bool Function(TicketStatus s) test) => tickets.where((t) => test(t.status)).length;
  return [
    ChartDatum('Open', count((s) => s == TicketStatus.open).toDouble(), color: AppColors.warning),
    ChartDatum(
      'Assigned',
      count((s) => s == TicketStatus.assigned || s == TicketStatus.accepted || s == TicketStatus.scheduled).toDouble(),
      color: AppColors.accent,
    ),
    ChartDatum('In field', count((s) => s.isFieldActive && s != TicketStatus.waitingParts).toDouble(), color: AppColors.primary),
    ChartDatum('Waiting parts', count((s) => s == TicketStatus.waitingParts).toDouble(), color: AppColors.error),
    ChartDatum('Closure review', count((s) => s == TicketStatus.pendingClosure).toDouble(), color: AppColors.primaryDark),
    ChartDatum('Closed', count((s) => s == TicketStatus.closed).toDouble(), color: AppColors.success),
  ];
}

List<ChartDatum> priorityMix(Iterable<Ticket> tickets) => [
      for (final p in TicketPriority.values)
        ChartDatum(p.label, tickets.where((t) => t.status.isActive && t.priority == p).length.toDouble(), color: switch (p) {
          TicketPriority.low => AppColors.textSecondary,
          TicketPriority.medium => AppColors.accent,
          TicketPriority.high => AppColors.warning,
          TicketPriority.critical => AppColors.error,
        }),
    ];

/// The latest timeline events across the tickets in scope.
class RecentActivity extends StatelessWidget {
  const RecentActivity({super.key, required this.data, required this.tickets, this.limit = 6});
  final AppData data;
  final List<Ticket> tickets;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final ids = tickets.map((t) => t.id).toSet();
    final events = data.activity.where((e) => ids.contains(e.ticketId)).toList()..sort((a, b) => b.at.compareTo(a.at));
    if (events.isEmpty) return const AppCard(child: EmptyStateWidget(title: 'No activity yet', compact: true));
    return AppCard(
      child: Column(
        children: [
          for (final e in events.take(limit))
            InkWell(
              onTap: () => context.push(Routes.ticket(e.ticketId)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(activityIcon(e.kind), size: 18, color: AppColors.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.message, style: AppTypography.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                          Text(
                            '${data.ticket(e.ticketId)?.number ?? ''} · ${data.userName(e.actorId)} · ${e.at.relativeTo(data.now)}',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Engineer row with workload, availability and rating.
class TechnicianWorkloadTile extends StatelessWidget {
  const TechnicianWorkloadTile({super.key, required this.data, required this.userId, this.onTap});
  final AppData data;
  final String userId;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final user = data.user(userId);
    final profile = data.profile(userId);
    final active = data.activeJobCount(userId);
    final today = data.visits.where((v) => v.technicianId == userId && DateUtils.isSameDay(v.start, data.now)).length;
    final rating = data.ratingOf(userId) ?? profile?.rating ?? 0;
    return AppCard(
      onTap: onTap ?? () => context.push(Routes.technician(userId)),
      child: Row(
        children: [
          UserAvatar(name: user?.name ?? '?', seed: user?.photoSeed),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(user?.name ?? '', style: AppTypography.bodyStrong, overflow: TextOverflow.ellipsis)),
                    StatusBadge.availability(data.availabilityOf(userId), dense: true),
                  ],
                ),
                Text('${profile?.zone ?? ''} · ★ ${rating.toStringAsFixed(1)} · $today visit(s) today', style: AppTypography.caption),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(child: ProgressBar(value: active / 5, height: 6, color: active >= 4 ? AppColors.error : (active >= 2 ? AppColors.warning : AppColors.success))),
                    const SizedBox(width: AppSpacing.sm),
                    Text('$active active', style: AppTypography.caption),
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
