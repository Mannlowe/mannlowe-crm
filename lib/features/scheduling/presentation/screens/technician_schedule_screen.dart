import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';

/// Visits day by day, plus accepted jobs that still need a slot.
class TechnicianScheduleScreen extends ConsumerStatefulWidget {
  const TechnicianScheduleScreen({super.key});

  @override
  ConsumerState<TechnicianScheduleScreen> createState() => _TechnicianScheduleScreenState();
}

class _TechnicianScheduleScreenState extends ConsumerState<TechnicianScheduleScreen> {
  DateTime? _day;

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final today = DateUtils.dateOnly(d.now);
    final selected = _day ?? today;
    final visits = d.visitsFor(s).where((v) => v.status != VisitStatus.cancelled).toList();
    final onDay = visits.where((v) => DateUtils.isSameDay(v.start, selected)).toList();
    final days = [for (var i = -1; i < 13; i++) today.add(Duration(days: i))];
    final toSchedule = d
        .ticketsFor(s)
        .where((t) => t.status == TicketStatus.accepted && d.currentAssignment(t.id)?.technicianId == s.user.id)
        .toList();

    return TabPage(
      title: 'Schedule',
      subtitle: DateFormat('MMMM yyyy').format(selected),
      children: [
        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, i) {
              final day = days[i];
              final on = DateUtils.isSameDay(day, selected);
              final count = visits.where((v) => DateUtils.isSameDay(v.start, day)).length;
              return Semantics(
                button: true,
                selected: on,
                label: '${DateFormat('EEEE d MMMM').format(day)}, $count visits',
                child: InkWell(
                  borderRadius: AppRadius.cardBorder,
                  onTap: () => setState(() => _day = day),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 56,
                    decoration: BoxDecoration(
                      color: on ? AppColors.primary : AppColors.surface,
                      borderRadius: AppRadius.cardBorder,
                      border: Border.all(color: on ? AppColors.primary : AppColors.border),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(DateFormat('EEE').format(day), style: AppTypography.caption.copyWith(color: on ? Colors.white70 : AppColors.textSecondary)),
                        Text('${day.day}', style: AppTypography.heading.copyWith(color: on ? Colors.white : AppColors.textMain)),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: count == 0 ? Colors.transparent : (on ? Colors.white : AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SectionHeader(DateUtils.isSameDay(selected, today) ? "Today's visits" : DateFormat('EEEE, d MMM').format(selected)),
        if (onDay.isEmpty)
          const AppCard(child: EmptyStateWidget(icon: Icons.event_available_outlined, title: 'No visits this day', compact: true))
        else
          for (final v in onDay)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: AppCard(
                onTap: () => context.push(Routes.ticket(v.ticketId)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 64,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(v.start.timeLabel, style: AppTypography.bodyStrong),
                          Text(v.end.timeLabel, style: AppTypography.caption),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${d.ticket(v.ticketId)?.number} · ${d.ticket(v.ticketId)?.title}', style: AppTypography.bodyStrong),
                          Text(d.orgName(d.ticket(v.ticketId)?.orgId), style: AppTypography.caption),
                          Text(d.ticket(v.ticketId)?.siteAddress ?? '', style: AppTypography.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.sm,
                            children: [
                              StatusBadge.visit(v.status, dense: true),
                              if (v.status == VisitStatus.scheduled)
                                InkWell(
                                  onTap: () => context.push(Routes.jobSchedule(v.ticketId)),
                                  child: Text('Reschedule', style: AppTypography.label.copyWith(color: AppColors.primary)),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        if (toSchedule.isNotEmpty) ...[
          const SectionHeader('Needs a schedule'),
          for (final t in toSchedule)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.event_note_outlined,
                tone: BadgeTone.warning,
                title: '${t.number} · ${t.title}',
                subtitle: '${d.orgName(t.orgId)} · resolve by ${t.slaDueAt.dateTimeLabel}',
                onTap: () => context.push(Routes.jobSchedule(t.id)),
              ),
            ),
        ],
      ],
    );
  }
}
