import 'package:flutter/material.dart' hide Feedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/ticket.dart';

/// Everything that happened on site: findings, photos, parts, returns,
/// expenses, the closure report, the rating and video calls.
class TicketWorkTab extends ConsumerWidget {
  const TicketWorkTab({super.key, required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final t = ticket;
    final internal = s.activeRole != UserRole.client;
    final logs = d.workLogsOf(t.id);
    final evidence = d.evidenceOf(t.id);
    final usages = d.usagesOf(t.id);
    final rmas = internal ? d.rmasOf(t.id) : const [];
    final expenses = internal ? d.expensesOf(t.id) : const [];
    final closure = d.closureOf(t.id);
    final feedback = d.feedbackOf(t.id);
    final calls = d.callsOf(t.id);

    final empty = logs.isEmpty && evidence.isEmpty && usages.isEmpty && rmas.isEmpty && expenses.isEmpty && closure == null && feedback == null && calls.isEmpty;
    if (empty) {
      return ListView(
        padding: pagePadding(context),
        children: const [
          EmptyStateWidget(icon: Icons.handyman_outlined, title: 'No work recorded yet', message: 'Findings, photos and parts appear here once the visit starts.'),
        ],
      );
    }

    return ListView(
      padding: pagePadding(context),
      children: [
        if (closure != null) ...[
          const SectionHeader('Closure report'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(closure.summary, style: AppTypography.bodyStrong)),
                    const SizedBox(width: AppSpacing.sm),
                    StatusBadge.approval(closure.status, dense: true),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _Labelled('Root cause', closure.rootCause),
                _Labelled('Resolution', closure.resolution),
                _Labelled('Work performed', closure.workPerformed),
                _Labelled('Remarks', closure.remarks),
                if (closure.decisionNote != null) _Labelled('Reviewer note', closure.decisionNote!),
                InfoRow('Completed', closure.completedAt.dateTimeLabel, dense: true),
                InfoRow('Labour', '${closure.labourHours} h', dense: true),
                InfoRow('Submitted by', d.userName(closure.submittedBy), dense: true),
              ],
            ),
          ),
        ],
        if (logs.isNotEmpty) ...[
          const SectionHeader('Findings & notes'),
          for (final log in logs.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusBadge(log.kind.label, tone: BadgeTone.primary, dense: true),
                        const Spacer(),
                        Text(log.at.dateTimeLabel, style: AppTypography.caption),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(log.text, style: AppTypography.body),
                    Text(d.userName(log.technicianId), style: AppTypography.caption),
                  ],
                ),
              ),
            ),
        ],
        if (evidence.isNotEmpty) ...[
          const SectionHeader('Service photos'),
          for (final phase in EvidencePhase.values)
            if (evidence.any((e) => e.phase == phase)) ...[
              Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm, top: AppSpacing.xs), child: Text(phase.label, style: AppTypography.label)),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                children: [
                  for (final e in evidence.where((e) => e.phase == phase))
                    Semantics(label: e.caption, child: MockImage(seed: e.seed)),
                ],
              ),
            ],
        ],
        if (usages.isNotEmpty) ...[
          const SectionHeader('Spare parts used'),
          AppCard(
            child: Column(
              children: [
                for (final u in usages)
                  InfoRow(
                    '${d.part(u.partId)?.name ?? 'Part'} × ${u.quantity}',
                    s.activeRole == UserRole.client ? '${u.quantity} ${u.unit}' : u.totalPaise.inr,
                  ),
              ],
            ),
          ),
        ],
        if (rmas.isNotEmpty) ...[
          const SectionHeader('Returns (RMA)'),
          for (final r in rmas)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.assignment_return_outlined,
                title: '${r.number} · ${d.part(r.partId)?.name ?? 'Part'} × ${r.quantity}',
                subtitle: r.reason,
                trailing: StatusBadge.rma(r.status, dense: true),
                showChevron: false,
                onTap: () => context.push(Routes.rma(r.id)),
              ),
            ),
        ],
        if (expenses.isNotEmpty) ...[
          const SectionHeader('Job expenses'),
          AppCard(
            child: Column(
              children: [
                for (final e in expenses)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${e.category.label} · ${e.amountPaise.inr}', style: AppTypography.bodyStrong),
                              Text(e.note, style: AppTypography.caption),
                            ],
                          ),
                        ),
                        StatusBadge.approval(e.status, dense: true),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (calls.isNotEmpty) ...[
          const SectionHeader('Video support'),
          for (final c in calls)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.videocam_outlined,
                title: c.preferredAt.dateTimeLabel,
                subtitle: c.meetingId,
                trailing: StatusBadge.call(c.status, dense: true),
                showChevron: false,
                onTap: () => context.push(Routes.call(c.id)),
              ),
            ),
        ],
        if (feedback != null) ...[
          const SectionHeader('Client rating'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    RatingStars(value: feedback.overall.toDouble(), size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Text('${feedback.average.toStringAsFixed(1)} / 5', style: AppTypography.bodyStrong),
                  ],
                ),
                if (feedback.comment.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text('“${feedback.comment}”', style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled(this.label, this.text);
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTypography.label.copyWith(color: AppColors.textSecondary)),
            Text(text, style: AppTypography.body),
          ],
        ),
      );
}
