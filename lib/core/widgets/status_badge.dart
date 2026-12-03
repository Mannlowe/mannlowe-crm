import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../shared/enums/payment_enums.dart';
import '../../shared/enums/ticket_enums.dart';
import '../../shared/enums/workflow_enums.dart';

enum BadgeTone {
  neutral(AppColors.textSecondary, AppColors.neutralSoft),
  primary(AppColors.primary, AppColors.primarySoft),
  success(AppColors.success, AppColors.successSoft),
  warning(Color(0xFFB77A12), AppColors.warningSoft),
  danger(AppColors.error, AppColors.errorSoft);

  const BadgeTone(this.foreground, this.background);
  final Color foreground;
  final Color background;
}

/// Compact coloured pill. Changing [label] cross-fades (AnimatedSwitcher) so a
/// status moving from "Accepted" to "Scheduled" is visible, not abrupt.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.tone = BadgeTone.neutral, this.icon, this.dense = false});

  final String label;
  final BadgeTone tone;
  final IconData? icon;
  final bool dense;

  factory StatusBadge.ticket(TicketStatus s, {Key? key, bool dense = false}) => StatusBadge(
        s.label,
        key: key,
        dense: dense,
        tone: switch (s) {
          TicketStatus.open || TicketStatus.waitingParts || TicketStatus.pendingClosure => BadgeTone.warning,
          TicketStatus.repairCompleted || TicketStatus.closed => BadgeTone.success,
          TicketStatus.cancelled => BadgeTone.neutral,
          _ => BadgeTone.primary,
        },
      );

  factory StatusBadge.priority(TicketPriority p, {Key? key, bool dense = false}) => StatusBadge(
        p.label,
        key: key,
        dense: dense,
        icon: p == TicketPriority.critical ? Icons.priority_high_rounded : null,
        tone: switch (p) {
          TicketPriority.low => BadgeTone.neutral,
          TicketPriority.medium => BadgeTone.primary,
          TicketPriority.high => BadgeTone.warning,
          TicketPriority.critical => BadgeTone.danger,
        },
      );

  factory StatusBadge.sla(SlaState s, {Key? key, bool dense = false}) => StatusBadge(
        'SLA ${s.label.toLowerCase()}',
        key: key,
        dense: dense,
        icon: Icons.timer_outlined,
        tone: switch (s) {
          SlaState.onTrack || SlaState.met => BadgeTone.success,
          SlaState.atRisk => BadgeTone.warning,
          SlaState.breached => BadgeTone.danger,
        },
      );

  factory StatusBadge.payment(PaymentStatus s, {Key? key, bool dense = false}) => StatusBadge(
        s.label,
        key: key,
        dense: dense,
        tone: switch (s) {
          PaymentStatus.paid => BadgeTone.success,
          PaymentStatus.partial || PaymentStatus.pending => BadgeTone.warning,
          PaymentStatus.failed => BadgeTone.danger,
          PaymentStatus.refunded => BadgeTone.neutral,
        },
      );

  factory StatusBadge.approval(ApprovalStatus s, {Key? key, bool dense = false}) => StatusBadge(
        s.label,
        key: key,
        dense: dense,
        tone: switch (s) {
          ApprovalStatus.pending => BadgeTone.warning,
          ApprovalStatus.approved => BadgeTone.success,
          ApprovalStatus.rejected => BadgeTone.danger,
        },
      );

  factory StatusBadge.assignment(AssignmentStatus s, {Key? key, bool dense = false}) => StatusBadge(
        s.label,
        key: key,
        dense: dense,
        tone: switch (s) {
          AssignmentStatus.pending => BadgeTone.warning,
          AssignmentStatus.accepted || AssignmentStatus.completed => BadgeTone.success,
          AssignmentStatus.rejected => BadgeTone.danger,
          AssignmentStatus.reassigned => BadgeTone.neutral,
        },
      );

  factory StatusBadge.rma(RmaStatus s, {Key? key, bool dense = false}) => StatusBadge(
        s.label,
        key: key,
        dense: dense,
        tone: switch (s) {
          RmaStatus.requested => BadgeTone.warning,
          RmaStatus.approved || RmaStatus.completed => BadgeTone.success,
          RmaStatus.rejected => BadgeTone.danger,
          RmaStatus.shipped => BadgeTone.primary,
        },
      );

  factory StatusBadge.visit(VisitStatus s, {Key? key, bool dense = false}) => StatusBadge(
        s.label,
        key: key,
        dense: dense,
        tone: switch (s) {
          VisitStatus.scheduled || VisitStatus.enRoute => BadgeTone.primary,
          VisitStatus.arrived || VisitStatus.completed => BadgeTone.success,
          VisitStatus.cancelled => BadgeTone.neutral,
        },
      );

  factory StatusBadge.call(CallStatus s, {Key? key, bool dense = false}) => StatusBadge(
        s.label,
        key: key,
        dense: dense,
        tone: switch (s) {
          CallStatus.requested => BadgeTone.warning,
          CallStatus.scheduled => BadgeTone.primary,
          CallStatus.completed => BadgeTone.success,
          CallStatus.cancelled => BadgeTone.neutral,
        },
      );

  factory StatusBadge.availability(TechnicianAvailability s, {Key? key, bool dense = false}) => StatusBadge(
        s.label,
        key: key,
        dense: dense,
        tone: switch (s) {
          TechnicianAvailability.available => BadgeTone.success,
          TechnicianAvailability.busy => BadgeTone.warning,
          TechnicianAvailability.offDuty => BadgeTone.neutral,
        },
      );

  /// Explicit "DEMO" marker shown on every simulated transaction.
  factory StatusBadge.demo({Key? key}) => StatusBadge('DEMO', key: key, tone: BadgeTone.primary, dense: true, icon: Icons.science_outlined);

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      key: ValueKey('$label|${tone.name}'),
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
      decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: dense ? 11 : 13, color: tone.foreground), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(color: tone.foreground, fontSize: dense ? 11 : 12, letterSpacing: 0),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: AnimatedSwitcher(
          duration: AppAnimations.of(context, AppAnimations.fast),
          transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
          child: badge,
        ),
      ),
    );
  }
}
