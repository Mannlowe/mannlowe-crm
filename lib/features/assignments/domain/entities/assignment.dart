import '../../../../shared/enums/workflow_enums.dart';

class Assignment {
  const Assignment({
    required this.id,
    required this.ticketId,
    required this.technicianId,
    required this.assignedBy,
    required this.assignedAt,
    required this.status,
    this.respondedAt,
    this.reason,
  });

  final String id;
  final String ticketId;
  final String technicianId;
  final String assignedBy;
  final DateTime assignedAt;
  final AssignmentStatus status;
  final DateTime? respondedAt;

  /// Mandatory when [status] is rejected.
  final String? reason;

  Assignment copyWith({AssignmentStatus? status, DateTime? respondedAt, String? reason}) => Assignment(
        id: id,
        ticketId: ticketId,
        technicianId: technicianId,
        assignedBy: assignedBy,
        assignedAt: assignedAt,
        status: status ?? this.status,
        respondedAt: respondedAt ?? this.respondedAt,
        reason: reason ?? this.reason,
      );
}
