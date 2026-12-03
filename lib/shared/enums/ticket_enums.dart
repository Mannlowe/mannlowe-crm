enum TicketPriority {
  low('Low'),
  medium('Medium'),
  high('High'),
  critical('Critical');

  const TicketPriority(this.label);
  final String label;
}

/// Ticket lifecycle (KT ticket progress stages, KT 9.9).
///
///   open -> assigned -> accepted -> scheduled -> enRoute (travel started)
///        -> onSite (reached site) -> inspection -> inProgress (repair started)
///        -> (waitingParts <-> inProgress) -> testing -> repairCompleted
///        -> pendingClosure -> closed
///
/// Inspection and testing are recorded stages but may be skipped.
///
/// Allowed moves live in [TicketStatus.allowedNext] so the same rule set drives
/// use cases, UI actions and unit tests.
enum TicketStatus {
  open('Open'),
  assigned('Assigned'),
  accepted('Accepted'),
  scheduled('Scheduled'),
  enRoute('En route'),
  onSite('On site'),
  inspection('Inspection'),
  inProgress('In progress'),
  waitingParts('Waiting for parts'),
  testing('Testing'),
  repairCompleted('Repair completed'),
  pendingClosure('Pending closure'),
  closed('Closed'),
  cancelled('Cancelled');

  const TicketStatus(this.label);
  final String label;

  Set<TicketStatus> get allowedNext => switch (this) {
        open => {assigned, cancelled},
        assigned => {accepted, open, cancelled},
        accepted => {scheduled, assigned, cancelled},
        scheduled => {enRoute, assigned, cancelled},
        enRoute => {onSite},
        onSite => {inspection, inProgress},
        inspection => {inProgress, waitingParts},
        inProgress => {waitingParts, testing, repairCompleted},
        waitingParts => {inProgress},
        testing => {repairCompleted, inProgress},
        repairCompleted => {pendingClosure, inProgress},
        pendingClosure => {closed, inProgress},
        closed => const {},
        cancelled => const {},
      };

  bool canTransitionTo(TicketStatus next) => allowedNext.contains(next);

  bool get isTerminal => this == closed || this == cancelled;
  bool get isActive => !isTerminal;

  /// Technician is travelling or working (counts towards "busy").
  bool get isFieldActive => this == enRoute || allowsSiteWork || this == repairCompleted;

  /// Notes, diagnosis and spare parts can be recorded.
  bool get allowsSiteWork =>
      this == onSite || this == inspection || this == inProgress || this == waitingParts || this == testing;

  /// Photos can be attached (also right after the repair is completed).
  bool get allowsEvidence => allowsSiteWork || this == repairCompleted;

  /// An advance can still be asked for: the work is not finished yet.
  bool get acceptsAdvance => isActive && index < repairCompleted.index;

  /// A job that has been accepted and is not yet finished.
  bool get isOngoingJob => index >= accepted.index && index <= pendingClosure.index;
}

enum SlaState {
  onTrack('On track'),
  atRisk('At risk'),
  breached('Breached'),
  met('Met');

  const SlaState(this.label);
  final String label;
}
