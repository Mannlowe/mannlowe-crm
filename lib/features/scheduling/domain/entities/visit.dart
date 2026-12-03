import '../../../../shared/enums/workflow_enums.dart';

class Visit {
  const Visit({
    required this.id,
    required this.ticketId,
    required this.technicianId,
    required this.start,
    required this.end,
    required this.status,
    this.travelStartedAt,
    this.arrivedAt,
    this.completedAt,
    this.note,
  });

  final String id;
  final String ticketId;
  final String technicianId;
  final DateTime start;
  final DateTime end;
  final VisitStatus status;
  final DateTime? travelStartedAt;
  final DateTime? arrivedAt;
  final DateTime? completedAt;
  final String? note;

  Visit copyWith({
    DateTime? start,
    DateTime? end,
    VisitStatus? status,
    DateTime? travelStartedAt,
    DateTime? arrivedAt,
    DateTime? completedAt,
    String? technicianId,
  }) =>
      Visit(
        id: id,
        ticketId: ticketId,
        technicianId: technicianId ?? this.technicianId,
        start: start ?? this.start,
        end: end ?? this.end,
        status: status ?? this.status,
        travelStartedAt: travelStartedAt ?? this.travelStartedAt,
        arrivedAt: arrivedAt ?? this.arrivedAt,
        completedAt: completedAt ?? this.completedAt,
        note: note,
      );
}
