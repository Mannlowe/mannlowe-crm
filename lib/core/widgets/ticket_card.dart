import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../features/tickets/domain/entities/ticket.dart';
import '../../shared/enums/ticket_enums.dart';
import '../../shared/models/app_data.dart';
import '../extensions/formatters.dart';
import 'app_card.dart';
import 'motion.dart';
import 'status_badge.dart';
import 'user_avatar.dart';

/// Human text for a ticket's SLA, e.g. "Due in 5 h" / "Overdue by 2 d".
String slaText(Ticket t, DateTime now) {
  if (t.status == TicketStatus.closed) return t.closedAt == null ? 'Closed' : 'Closed ${t.closedAt!.dateLabel}';
  if (t.status == TicketStatus.cancelled) return 'Cancelled';
  final left = t.slaDueAt.difference(now);
  String span(Duration d) {
    final a = d.abs();
    if (a.inDays >= 1) return '${a.inDays} d';
    if (a.inHours >= 1) return '${a.inHours} h';
    return '${a.inMinutes.clamp(1, 59)} min';
  }

  return left.isNegative ? 'Overdue by ${span(left)}' : 'Due in ${span(left)}';
}

Color slaColor(SlaState s) => switch (s) {
      SlaState.onTrack || SlaState.met => AppColors.success,
      SlaState.atRisk => AppColors.warning,
      SlaState.breached => AppColors.error,
    };

/// Ticket summary row used in every list (client, technician, manager, supervisor, admin).
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.ticket,
    required this.data,
    this.onTap,
    this.showClient = false,
    this.showTechnician = true,
    this.index = 0,
    this.trailing,
  });

  final Ticket ticket;
  final AppData data;
  final VoidCallback? onTap;

  /// Show the customer organisation (hide it for clients - it is always their own).
  final bool showClient;
  final bool showTechnician;

  /// Position in the list, for the staggered entrance.
  final int index;

  /// Extra widget under the divider (e.g. approve / reject buttons).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tech = data.assignedTechnician(ticket.id);
    final asset = data.asset(ticket.assetId);
    final active = ticket.status.isActive;
    final sla = ticket.slaState(data.now);
    final subtitle = [
      if (showClient) data.orgName(ticket.orgId),
      if (asset != null) asset.name,
      data.categoryName(ticket.categoryId),
    ].join(' · ');
    return FadeSlideIn(
      index: index,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.lg),
        semanticLabel: 'Ticket ${ticket.number}, ${ticket.title}, ${ticket.status.label}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(ticket.number, style: AppTypography.bodyStrong.copyWith(color: AppColors.primary)),
                if (ticket.escalated && active) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.flag_rounded, size: 16, color: AppColors.error),
                ],
                const Spacer(),
                StatusBadge.priority(ticket.priority, dense: true),
                const SizedBox(width: 6),
                StatusBadge.ticket(ticket.status, dense: true),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(ticket.title, style: AppTypography.heading, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(subtitle, style: AppTypography.caption.copyWith(fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                if (showTechnician) ...[
                  if (tech != null) UserAvatar(name: tech.name, seed: tech.photoSeed, size: 24) else const Icon(Icons.person_off_outlined, size: 20, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tech?.name ?? 'Not assigned yet',
                      style: AppTypography.caption.copyWith(fontSize: 12.5, color: tech == null ? AppColors.textSecondary : AppColors.textMain),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ] else
                  const Spacer(),
                Icon(active ? Icons.timer_outlined : Icons.check_circle_outline_rounded, size: 15, color: active ? slaColor(sla) : AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  slaText(ticket, data.now),
                  style: AppTypography.caption.copyWith(fontSize: 12, color: active ? slaColor(sla) : AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            if (trailing != null) ...[const SizedBox(height: AppSpacing.md), trailing!],
          ],
        ),
      ),
    );
  }
}
