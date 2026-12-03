import '../../../../shared/enums/ticket_enums.dart';

class SlaPolicy {
  const SlaPolicy({required this.priority, required this.responseHours, required this.resolutionHours});

  final TicketPriority priority;
  final int responseHours;
  final int resolutionHours;

  SlaPolicy copyWith({int? responseHours, int? resolutionHours}) => SlaPolicy(
        priority: priority,
        responseHours: responseHours ?? this.responseHours,
        resolutionHours: resolutionHours ?? this.resolutionHours,
      );
}
