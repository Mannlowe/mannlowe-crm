import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';

/// An engineer's profile as seen by managers, supervisors and admins.
class TechnicianDetailsScreen extends ConsumerWidget {
  const TechnicianDetailsScreen({super.key, required this.userId});
  final String userId;

  Future<void> _chat(BuildContext context, WidgetRef ref, String name) async {
    final s = ref.session;
    final existing = ref.data
        .conversationsFor(s)
        .where((c) => c.ticketId == null && c.participantIds.length == 2 && c.participantIds.contains(userId))
        .firstOrNull;
    if (existing != null) {
      context.push(Routes.chat(existing.id));
      return;
    }
    final conversation = await ref.actions.call(
      context,
      (sv, a) => sv.startConversation(actor: a, title: '$name · ${a.user.name}', participantIds: [userId]),
    );
    if (conversation != null && context.mounted) context.push(Routes.chat(conversation.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final user = d.user(userId);
    final profile = d.profile(userId);
    if (user == null || profile == null || ref.session.activeRole == UserRole.client) {
      return const AppScaffold(title: 'Technician', body: PermissionDeniedState(message: 'Technician details are not available.'));
    }
    final jobs = d.tickets.where((t) => d.assignmentsOf(t.id).any((a) => a.technicianId == userId && a.status != AssignmentStatus.rejected && a.status != AssignmentStatus.reassigned)).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final active = jobs.where((t) => t.status.isActive).toList();
    final closed = jobs.where((t) => t.status == TicketStatus.closed).take(5).toList();
    final upcoming = d.visits.where((v) => v.technicianId == userId && v.status == VisitStatus.scheduled && v.start.isAfter(d.now)).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final rating = d.ratingOf(userId) ?? profile.rating;

    return AppScaffold.list(
      title: user.name,
      subtitle: profile.zone,
      bottomBar: PrimaryButton(label: 'Message ${user.name.split(' ').first}', icon: Icons.chat_bubble_outline_rounded, onPressed: () => _chat(context, ref, user.name)),
      children: [
        AppCard(
          child: Column(
            children: [
              UserAvatar(name: user.name, seed: user.photoSeed, size: 72),
              const SizedBox(height: AppSpacing.sm),
              Text(user.name, style: AppTypography.title),
              Text(user.title, style: AppTypography.caption),
              const SizedBox(height: AppSpacing.sm),
              StatusBadge.availability(profile.availability),
              const SizedBox(height: AppSpacing.md),
              InfoRow('Mobile', user.phone, valueWidget: _CopyValue(user.phone)),
              InfoRow('Email', user.email, valueWidget: _CopyValue(user.email)),
              InfoRow('Reports to', d.userName(profile.reportsTo)),
              InfoRow('Rating', '★ ${rating.toStringAsFixed(1)}'),
              InfoRow('Jobs completed', '${profile.jobsCompleted}'),
              const SizedBox(height: AppSpacing.sm),
              Wrap(spacing: AppSpacing.sm, children: [for (final skill in profile.skills) StatusBadge(skill, tone: BadgeTone.primary, dense: true)]),
            ],
          ),
        ),
        SectionHeader('Active jobs (${active.length})'),
        if (active.isEmpty)
          const AppCard(child: EmptyStateWidget(title: 'No active job', compact: true))
        else
          for (final t in active)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: TicketCard(ticket: t, data: d, showClient: true, showTechnician: false, onTap: () => context.push(Routes.ticket(t.id))),
            ),
        if (upcoming.isNotEmpty) ...[
          const SectionHeader('Upcoming visits'),
          for (final v in upcoming)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.event_outlined,
                title: v.start.dateTimeLabel,
                subtitle: '${d.ticket(v.ticketId)?.number} · ${d.orgName(d.ticket(v.ticketId)?.orgId)}',
                onTap: () => context.push(Routes.ticket(v.ticketId)),
              ),
            ),
        ],
        if (closed.isNotEmpty) ...[
          const SectionHeader('Recently completed'),
          for (final t in closed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.task_alt_rounded,
                tone: BadgeTone.success,
                title: '${t.number} · ${t.title}',
                subtitle: (t.closedAt ?? t.updatedAt).dateLabel,
                onTap: () => context.push(Routes.ticket(t.id)),
              ),
            ),
        ],
      ],
    );
  }
}

class _CopyValue extends StatelessWidget {
  const _CopyValue(this.value);
  final String value;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () {
          Clipboard.setData(ClipboardData(text: value));
          AppSnack.show(context, 'Copied');
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Flexible(child: Text(value, style: AppTypography.body, textAlign: TextAlign.end, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 4),
            const Icon(Icons.copy_rounded, size: 14),
          ],
        ),
      );
}
