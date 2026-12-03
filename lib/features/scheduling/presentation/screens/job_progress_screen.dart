import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_services.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../tickets/presentation/widgets/ticket_details_overview.dart';

/// One on-the-day step the technician can record next.
class _Step {
  const _Step(this.label, this.icon, this.run, {this.confirm, this.needsReason = false});
  final String label;
  final IconData icon;
  final Future<Object?> Function(AppServices s, Session actor, String reason) run;
  final String? confirm;
  final bool needsReason;
}

/// Update the job's status (KT 8.8 / 9.9): only the valid next steps are shown.
class JobProgressScreen extends ConsumerWidget {
  const JobProgressScreen({super.key, required this.ticketId});
  final String ticketId;

  List<_Step> _stepsFor(TicketStatus status) {
    final wait = _Step(
      'Wait for parts',
      Icons.hourglass_bottom_rounded,
      (s, a, reason) => s.fieldProgress.waitForParts(actor: a, ticketId: ticketId, reason: reason),
      needsReason: true,
    );
    final repair = _Step(
      'Start repair',
      Icons.build_rounded,
      (s, a, _) => s.fieldProgress.startService(actor: a, ticketId: ticketId),
    );
    final complete = _Step(
      'Complete repair',
      Icons.task_alt_rounded,
      (s, a, _) => s.fieldProgress.completeRepair(actor: a, ticketId: ticketId),
      confirm: 'The customer is told the repair is finished.',
    );
    final resume = _Step('Back to repair', Icons.replay_rounded, (s, a, _) => s.fieldProgress.resumeWork(actor: a, ticketId: ticketId));
    return switch (status) {
      TicketStatus.scheduled => [
          _Step('Start travel', Icons.directions_car_filled_rounded, (s, a, _) => s.fieldProgress.startTravel(actor: a, ticketId: ticketId),
              confirm: 'The customer is told you are on the way.'),
        ],
      TicketStatus.enRoute => [
          _Step('Reached site', Icons.location_on_rounded, (s, a, _) => s.fieldProgress.confirmArrival(actor: a, ticketId: ticketId)),
        ],
      TicketStatus.onSite => [
          _Step('Start inspection', Icons.search_rounded, (s, a, _) => s.fieldProgress.startInspection(actor: a, ticketId: ticketId)),
          repair,
        ],
      TicketStatus.inspection => [repair, wait],
      TicketStatus.inProgress => [
          _Step('Start testing', Icons.science_outlined, (s, a, _) => s.fieldProgress.startTesting(actor: a, ticketId: ticketId)),
          complete,
          wait,
        ],
      TicketStatus.waitingParts => [
          _Step('Resume work', Icons.play_arrow_rounded, (s, a, _) => s.fieldProgress.resumeWork(actor: a, ticketId: ticketId)),
        ],
      TicketStatus.testing => [complete, resume],
      _ => const [],
    };
  }

  Future<void> _run(BuildContext context, WidgetRef ref, _Step step) async {
    var reason = '';
    if (step.needsReason) {
      final r = await ReasonBottomSheet.show(
        context,
        title: step.label,
        message: 'The coordinator and the customer are informed.',
        confirmLabel: 'Pause job',
        hint: 'Which part is needed?',
        destructive: false,
        minLength: 3,
      );
      if (r == null) return;
      reason = r;
    } else if (step.confirm != null) {
      final ok = await ConfirmationBottomSheet.show(context, title: '${step.label}?', message: step.confirm, confirmLabel: step.label);
      if (!ok) return;
    }
    if (!context.mounted) return;
    await ref.actions.run(context, (s, a) => step.run(s, a, reason), success: '${step.label}: done');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(ticketId);
    final mine = ticket != null &&
        d.assignmentsOf(ticket.id).any((a) => a.technicianId == s.user.id && a.status == AssignmentStatus.accepted);
    if (ticket == null || !mine) {
      return const AppScaffold(title: 'Update status', body: PermissionDeniedState(message: 'Only the assigned engineer updates a job.'));
    }
    final status = ticket.status;
    final steps = _stepsFor(status);
    final links = <(String, IconData, String, bool)>[
      ('Inspection', Icons.search_rounded, Routes.jobInspection(ticket.id), status.allowsSiteWork),
      ('Notes', Icons.edit_note_rounded, Routes.jobNotes(ticket.id), status.allowsSiteWork),
      ('Photos', Icons.photo_camera_outlined, Routes.jobImages(ticket.id), status.allowsEvidence),
      ('Parts', Icons.inventory_2_outlined, Routes.jobParts(ticket.id), status.allowsSiteWork),
    ];

    return AppScaffold.list(
      title: 'Update status',
      subtitle: '${ticket.number} · ${d.orgName(ticket.orgId)}',
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: StatusBadge.ticket(status, key: ValueKey(status)),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TicketProgressCard(status: status),
        const SizedBox(height: AppSpacing.lg),
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: i == 0
                ? PrimaryButton(label: steps[i].label, icon: steps[i].icon, onPressed: () => _run(context, ref, steps[i]))
                : SecondaryButton(label: steps[i].label, icon: steps[i].icon, onPressed: () => _run(context, ref, steps[i])),
          ),
        if (status == TicketStatus.accepted)
          PrimaryButton(label: 'Schedule visit', icon: Icons.event_outlined, onPressed: () => context.push(Routes.jobSchedule(ticket.id))),
        if (status == TicketStatus.repairCompleted)
          PrimaryButton(label: 'Submit closure report', icon: Icons.fact_check_outlined, onPressed: () => context.push(Routes.jobClosure(ticket.id))),
        if (status == TicketStatus.pendingClosure)
          const AppCard(child: Text('Closure submitted – waiting for review.', style: AppTypography.body)),
        if (status.isTerminal) const AppCard(child: Text('This job is finished.', style: AppTypography.body)),
        if (status.allowsEvidence) ...[
          const SectionHeader('Record on site'),
          QuickActionRow(
            actions: [
              for (final (label, icon, route, enabled) in links)
                if (enabled) QuickActionButton(icon: icon, label: label, onTap: () => context.push(route)),
            ],
          ),
        ],
      ],
    );
  }
}
