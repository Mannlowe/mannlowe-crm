enum ApprovalStatus {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected');

  const ApprovalStatus(this.label);
  final String label;
}

enum AssignmentStatus {
  pending('Awaiting response'),
  accepted('Accepted'),
  rejected('Rejected'),
  reassigned('Reassigned'),
  completed('Completed');

  const AssignmentStatus(this.label);
  final String label;

  /// The assignment currently "owning" the job.
  bool get isActive => this == pending || this == accepted;
}

enum VisitStatus {
  scheduled('Scheduled'),
  enRoute('En route'),
  arrived('Arrived'),
  completed('Completed'),
  cancelled('Cancelled');

  const VisitStatus(this.label);
  final String label;
}

enum RmaStatus {
  requested('Requested'),
  approved('Approved'),
  rejected('Rejected'),
  shipped('In transit'),
  completed('Completed');

  const RmaStatus(this.label);
  final String label;
}

enum EvidencePhase {
  before('Before'),
  during('During'),
  after('After');

  const EvidencePhase(this.label);
  final String label;
}

enum WorkLogKind {
  inspection('Inspection'),
  diagnosis('Diagnosis'),
  repair('Repair'),
  test('Testing'),
  note('Note');

  const WorkLogKind(this.label);
  final String label;
}

enum ExpenseCategory {
  travel('Travel'),
  accommodation('Accommodation'),
  tools('Tools'),
  consumables('Consumables'),
  other('Other');

  const ExpenseCategory(this.label);
  final String label;
}

enum TechnicianAvailability {
  available('Available'),
  busy('On a job'),
  offDuty('Off duty');

  const TechnicianAvailability(this.label);
  final String label;
}

enum NotificationType {
  ticket('Ticket'),
  assignment('Assignment'),
  payment('Payment'),
  approval('Approval'),
  inventory('Inventory'),
  chat('Chat'),
  system('System');

  const NotificationType(this.label);
  final String label;
}

/// What kind of ticket-timeline event this is.
enum ActivityKind {
  created,
  statusChange,
  assignment,
  scheduling,
  work,
  evidence,
  parts,
  expense,
  rma,
  closure,
  payment,
  escalation,
  estimate,
  invoice,
  feedback,
  call,
  note,
}

enum AttachmentOwner { ticket, rma, message, closure, profile }

enum AttachmentKind {
  image('Image'),
  document('Document'),
  report('Service report');

  const AttachmentKind(this.label);
  final String label;
}

enum CallStatus {
  requested('Requested'),
  scheduled('Scheduled'),
  completed('Completed'),
  cancelled('Cancelled');

  const CallStatus(this.label);
  final String label;
}
