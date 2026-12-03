import '../../../../shared/enums/workflow_enums.dart';

class WorkLog {
  const WorkLog({
    required this.id,
    required this.ticketId,
    required this.technicianId,
    required this.kind,
    required this.text,
    required this.at,
  });

  final String id;
  final String ticketId;
  final String technicianId;
  final WorkLogKind kind;
  final String text;
  final DateTime at;
}
