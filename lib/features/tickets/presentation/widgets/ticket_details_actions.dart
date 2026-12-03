import 'package:flutter/material.dart' hide Feedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../../assignments/domain/usecases/assign_technician.dart';
import '../../domain/entities/ticket.dart';

/// One thing the signed-in role may do with the ticket right now.
class TicketAction {
  const TicketAction({required this.label, required this.icon, required this.onTap, this.destructive = false, this.isChat = false});
  final String label;
  final IconData icon;
  final Future<void> Function() onTap;
  final bool destructive;
  final bool isChat;
}

/// Role-honest actions, most important first. Each one is only offered when the
/// ticket's real state (and the role's permissions) allow the use case behind it.
List<TicketAction> ticketActions(BuildContext context, WidgetRef ref, Ticket t) {
  final d = ref.data;
  final s = ref.session;
  final status = t.status;
  final role = s.activeRole;
  final actions = <TicketAction>[];

  void push(String label, IconData icon, String route) =>
      actions.add(TicketAction(label: label, icon: icon, onTap: () => context.push<void>(route)));

  Future<void> openChat() async {
    final existing = d.conversationsFor(s).where((c) => c.ticketId == t.id).toList();
    if (existing.isNotEmpty) {
      context.push(Routes.chat(existing.first.id));
      return;
    }
    final technician = d.assignedTechnician(t.id);
    final participants = <String>{
      t.createdBy,
      ?technician?.id,
      ?d.org(t.orgId)?.managerId,
    }..remove(s.user.id);
    final conversation = await ref.actions.call(
      context,
      (sv, a) => sv.startConversation(actor: a, title: '${t.number} · ${t.title}', participantIds: participants.toList(), ticketId: t.id),
    );
    if (conversation != null && context.mounted) context.push(Routes.chat(conversation.id));
  }

  Future<void> cancel() async {
    final reason = await ReasonBottomSheet.show(
      context,
      title: role == UserRole.client ? 'Cancel this request?' : 'Cancel ticket ${t.number}?',
      message: 'The ticket will be closed as cancelled. This cannot be undone.',
      confirmLabel: 'Cancel ticket',
      hint: 'Why is it being cancelled?',
    );
    if (reason == null || !context.mounted) return;
    await ref.actions.run(context, (sv, a) => sv.cancelTicket(actor: a, ticketId: t.id, reason: reason), success: '${t.number} cancelled');
  }

  Future<void> escalate() async {
    final reason = await ReasonBottomSheet.show(
      context,
      title: 'Escalate ${t.number}?',
      message: 'Managers and administrators are notified.',
      confirmLabel: 'Escalate',
      hint: 'Why does it need attention?',
      destructive: false,
    );
    if (reason == null || !context.mounted) return;
    await ref.actions.run(context, (sv, a) => sv.escalateTicket(actor: a, ticketId: t.id, reason: reason), success: 'Ticket escalated');
  }

  final chat = TicketAction(label: 'Chat', icon: Icons.chat_bubble_outline_rounded, onTap: openChat, isChat: true);
  final calls = d.callsOf(t.id);
  final scheduledCall = calls.where((c) => c.status == CallStatus.scheduled).toList();
  final openCall = calls.any((c) => c.status == CallStatus.requested || c.status == CallStatus.scheduled);

  switch (role) {
    case UserRole.client:
      final estimate = d.latestEstimate(t.id);
      final invoice = d.invoiceOf(t.id);
      if (estimate != null && estimate.status == ApprovalStatus.pending && ref.can(Permission.approveEstimate)) {
        push('Review estimate', Icons.request_quote_outlined, Routes.estimate(estimate.id));
      }
      if (invoice != null && d.outstanding(invoice) > 0 && ref.can(Permission.payInvoice)) {
        push('Pay invoice', Icons.account_balance_wallet_outlined, Routes.payInvoice(invoice.id));
      }
      if (invoice == null &&
          status.acceptsAdvance &&
          d.estimatesOf(t.id).any((e) => e.status == ApprovalStatus.approved) &&
          d.advanceCredit(t.id) == 0 &&
          ref.can(Permission.payInvoice)) {
        push('Pay advance', Icons.savings_outlined, Routes.payAdvance(t.id));
      }
      if (scheduledCall.isNotEmpty) push('Join video call', Icons.videocam_outlined, Routes.call(scheduledCall.first.id));
      if (status == TicketStatus.closed && d.feedbackOf(t.id) == null) {
        push('Rate service', Icons.star_outline_rounded, Routes.feedback(t.id));
      }
      actions.add(chat);
      if (status.isActive && !openCall) push('Request video call', Icons.video_call_outlined, Routes.requestCall(t.id));
      if (status.canTransitionTo(TicketStatus.cancelled)) {
        actions.add(TicketAction(label: 'Cancel request', icon: Icons.cancel_outlined, onTap: cancel, destructive: true));
      }

    case UserRole.technician:
      final pending = d.pendingAssignmentFor(t.id, s.user.id);
      final mine = d.assignmentsOf(t.id).any((a) => a.technicianId == s.user.id && a.status == AssignmentStatus.accepted);
      if (pending != null && ref.can(Permission.respondAssignment)) {
        push('Respond to job', Icons.assignment_turned_in_outlined, Routes.jobRespond(t.id));
      }
      if (mine) {
        if ((status == TicketStatus.accepted || status == TicketStatus.scheduled) && ref.can(Permission.scheduleVisit)) {
          push(status == TicketStatus.accepted ? 'Schedule visit' : 'Reschedule', Icons.event_outlined, Routes.jobSchedule(t.id));
        }
        if (status == TicketStatus.repairCompleted && ref.can(Permission.submitClosure)) {
          push('Submit closure', Icons.task_alt_rounded, Routes.jobClosure(t.id));
        }
        if (status == TicketStatus.scheduled || status.isFieldActive) {
          push('Update status', Icons.published_with_changes_rounded, Routes.jobProgress(t.id));
        }
      }
      if (scheduledCall.any((c) => c.hostId == s.user.id)) {
        push('Join video call', Icons.videocam_outlined, Routes.call(scheduledCall.firstWhere((c) => c.hostId == s.user.id).id));
      }
      if (pending != null || mine) actions.add(chat);

    case UserRole.manager || UserRole.supervisor || UserRole.admin:
      if (status == TicketStatus.pendingClosure) {
        push(ref.can(Permission.approveClosure) ? 'Review closure' : 'View closure', Icons.fact_check_outlined, Routes.closureReview(t.id));
      }
      if (ref.can(Permission.assignTechnician) && AssignTechnician.assignable.contains(status)) {
        final held = d.currentAssignment(t.id)?.status.isActive ?? false;
        push(held ? 'Reassign' : 'Assign technician', Icons.person_add_alt_1_outlined, Routes.assign(t.id));
      }
      final pendingEstimate = d.estimatesOf(t.id).any((e) => e.status == ApprovalStatus.pending);
      if (role != UserRole.admin && status.isActive && !pendingEstimate && d.invoiceOf(t.id) == null) {
        push('Create estimate', Icons.request_quote_outlined, Routes.newEstimate(t.id));
      }
      if (ref.can(Permission.escalateTicket) && status.isActive && !t.escalated) {
        actions.add(TicketAction(label: 'Escalate', icon: Icons.priority_high_rounded, onTap: escalate));
      }
      actions.add(chat);
      if (calls.any((c) => c.status == CallStatus.requested)) push('Video requests', Icons.video_call_outlined, Routes.calls);
      if (status.canTransitionTo(TicketStatus.cancelled)) {
        actions.add(TicketAction(label: 'Cancel ticket', icon: Icons.cancel_outlined, onTap: cancel, destructive: true));
      }
  }
  return actions;
}

/// Bottom bar: the most important action as the button, chat one tap away and
/// everything else behind "More" (stays readable on narrow phones).
class TicketActionBar extends StatelessWidget {
  const TicketActionBar({super.key, required this.actions});
  final List<TicketAction> actions;

  void _more(BuildContext context, List<TicketAction> rest) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final a in rest)
                  ListTile(
                    leading: Icon(a.icon, color: a.destructive ? AppColors.error : AppColors.primary),
                    title: Text(a.label, style: TextStyle(color: a.destructive ? AppColors.error : null)),
                    onTap: () {
                      Navigator.of(sheet).pop();
                      a.onTap();
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // A destructive action is never the big button unless it is the only one.
    final primary = actions.firstWhere((a) => !a.destructive, orElse: () => actions.first);
    final chat = actions.where((a) => a.isChat && a != primary).firstOrNull;
    final rest = actions.where((a) => a != primary && a != chat).toList();
    return Row(
      children: [
        if (chat != null) ...[
          AppIconButton(icon: chat.icon, tooltip: chat.label, onPressed: chat.onTap),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(child: PrimaryButton(label: primary.label, destructive: primary.destructive, onPressed: primary.onTap)),
        if (rest.isNotEmpty) ...[
          const SizedBox(width: AppSpacing.sm),
          AppIconButton(icon: Icons.more_horiz_rounded, tooltip: 'More actions', onPressed: () => _more(context, rest)),
        ],
      ],
    );
  }
}
