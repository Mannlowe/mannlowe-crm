import '../../../../shared/enums/workflow_enums.dart';

/// Closure order: resolution, work performed, remarks and completion date.
/// Spare parts used and images come from the ticket's own records.
class ClosureReport {
  const ClosureReport({
    required this.ticketId,
    required this.summary,
    required this.rootCause,
    required this.resolution,
    required this.workPerformed,
    required this.remarks,
    required this.labourHours,
    required this.completedAt,
    required this.submittedBy,
    required this.submittedAt,
    this.status = ApprovalStatus.pending,
    this.decidedBy,
    this.decidedAt,
    this.decisionNote,
    this.verified = false,
  });

  final String ticketId;
  final String summary;
  final String rootCause;
  final String resolution;
  final String workPerformed;

  /// Engineer remarks - mandatory: a ticket cannot close without them.
  final String remarks;

  /// Whole hours billed as labour.
  final int labourHours;
  final DateTime completedAt;
  final String submittedBy;
  final DateTime submittedAt;
  final ApprovalStatus status;
  final String? decidedBy;
  final DateTime? decidedAt;
  final String? decisionNote;

  /// Supervisor service-verification flag.
  final bool verified;

  ClosureReport copyWith({
    ApprovalStatus? status,
    String? decidedBy,
    DateTime? decidedAt,
    String? decisionNote,
    bool? verified,
  }) =>
      ClosureReport(
        ticketId: ticketId,
        summary: summary,
        rootCause: rootCause,
        resolution: resolution,
        workPerformed: workPerformed,
        remarks: remarks,
        labourHours: labourHours,
        completedAt: completedAt,
        submittedBy: submittedBy,
        submittedAt: submittedAt,
        status: status ?? this.status,
        decidedBy: decidedBy ?? this.decidedBy,
        decidedAt: decidedAt ?? this.decidedAt,
        decisionNote: decisionNote ?? this.decisionNote,
        verified: verified ?? this.verified,
      );
}
