import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';

/// Engineer dashboard (KT 8.3): welcome, assigned and completed counts, today's
/// visits, new offers, the job in progress and a performance summary.
class TechnicianHomeScreen extends ConsumerWidget {
  const TechnicianHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final me = s.user.id;
    final tickets = d.ticketsFor(s);
    final pending = d.pendingAssignmentsFor(me);
    final assigned = tickets.where((t) => t.status.isActive && d.currentAssignment(t.id)?.status == AssignmentStatus.accepted).toList();
    final completed = tickets.where((t) => t.status == TicketStatus.closed).toList();
    final visits = d.visitsFor(s).where((v) => v.status != VisitStatus.cancelled && v.status != VisitStatus.completed).toList();
    final today = visits.where((v) => DateUtils.isSameDay(v.start, d.now)).toList();
    final next = visits.where((v) => v.start.isAfter(d.now.subtract(const Duration(hours: 12)))).firstOrNull;
    final active = assigned.where((t) => t.status.isFieldActive).firstOrNull;
    final rating = d.ratingOf(me);
    final slaMet = completed.isEmpty ? null : completed.where((t) => t.slaState(d.now) == SlaState.met).length / completed.length;
    final hour = d.now.hour;
    final greeting = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');

    return TabPage(
      title: greeting,
      subtitle: d.profile(me)?.zone,
      children: [
        ParallaxHero(
          height: 156,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Welcome, ${s.user.name.split(' ').first}', style: AppTypography.title.copyWith(color: Colors.white, fontSize: 22)),
              const SizedBox(height: 4),
              Text(
                today.isEmpty ? 'No visits booked for today.' : '${today.length} visit${today.length == 1 ? '' : 's'} today.',
                style: AppTypography.body.copyWith(color: Colors.white70),
              ),
              const Spacer(),
              StatusBadge.availability(d.availabilityOf(me)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        MetricGrid(
          children: [
            MetricCard(label: 'Assigned jobs', value: assigned.length, icon: Icons.work_outline_rounded, onTap: () => context.go(Routes.technicianJobs)),
            MetricCard(
              label: 'New assignments',
              value: pending.length,
              icon: Icons.assignment_late_outlined,
              tone: pending.isEmpty ? BadgeTone.success : BadgeTone.warning,
              onTap: () => context.go(Routes.technicianJobs),
            ),
            MetricCard(label: "Today's visits", value: today.length, icon: Icons.today_outlined, onTap: () => context.go(Routes.technicianSchedule)),
            MetricCard(
              label: 'Completed jobs',
              value: completed.length,
              icon: Icons.task_alt_rounded,
              tone: BadgeTone.success,
              onTap: () => context.push(Routes.workHistory),
            ),
          ],
        ),
        if (pending.isNotEmpty) ...[
          const SectionHeader('Needs your response'),
          for (final a in pending)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.assignment_turned_in_outlined,
                tone: BadgeTone.warning,
                title: '${d.ticket(a.ticketId)?.number} · ${d.ticket(a.ticketId)?.title}',
                subtitle: '${d.orgName(d.ticket(a.ticketId)?.orgId)} · offered ${a.assignedAt.relativeTo(d.now)}',
                onTap: () => context.push(Routes.jobRespond(a.ticketId)),
              ),
            ),
        ],
        if (active != null) ...[
          const SectionHeader('Job in progress'),
          TicketCard(
            ticket: active,
            data: d,
            showClient: true,
            showTechnician: false,
            onTap: () => context.push(Routes.ticket(active.id)),
            trailing: PrimaryButton(label: 'Update status', onPressed: () => context.push(Routes.jobProgress(active.id))),
          ),
        ],
        SectionHeader('Next visit', actionLabel: 'Schedule', onAction: () => context.go(Routes.technicianSchedule)),
        if (next == null)
          const AppCard(child: EmptyStateWidget(icon: Icons.event_available_outlined, title: 'Nothing booked', compact: true))
        else
          AppCard(
            onTap: () => context.push(Routes.ticket(next.ticketId)),
            child: Row(
              children: [
                const IconWell(Icons.location_on_outlined),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(next.start.dateTimeLabel, style: AppTypography.bodyStrong),
                      Text('${d.ticket(next.ticketId)?.number} · ${d.orgName(d.ticket(next.ticketId)?.orgId)}', style: AppTypography.caption),
                      Text(
                        d.ticket(next.ticketId)?.siteAddress ?? '',
                        style: AppTypography.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                StatusBadge.visit(next.status, dense: true),
              ],
            ),
          ),
        const SectionHeader('Performance'),
        AppCard(
          child: Column(
            children: [
              InfoRow('Customer rating', rating == null ? '—' : '${rating.toStringAsFixed(1)} / 5', bold: true),
              InfoRow('Closed within SLA', slaMet == null ? '—' : '${(slaMet * 100).round()}%'),
              InfoRow('Jobs completed', '${d.profile(me)?.jobsCompleted ?? completed.length}'),
              if (slaMet != null) ...[
                const SizedBox(height: AppSpacing.sm),
                ProgressBar(value: slaMet, color: slaMet >= 0.8 ? AppColors.success : AppColors.warning),
              ],
            ],
          ),
        ),
        const SectionHeader('Quick access'),
        QuickActionRow(
          actions: [
            QuickActionButton(icon: Icons.history_rounded, label: 'Work history', onTap: () => context.push(Routes.workHistory)),
            QuickActionButton(icon: Icons.groups_outlined, label: 'My team', onTap: () => context.push(Routes.team)),
            QuickActionButton(icon: Icons.chat_bubble_outline_rounded, label: 'Chat', badge: d.totalUnreadChat(s), onTap: () => context.push(Routes.chats)),
            QuickActionButton(icon: Icons.videocam_outlined, label: 'Video calls', onTap: () => context.push(Routes.calls)),
          ],
        ),
      ],
    );
  }
}
