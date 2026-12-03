import '../../../../shared/enums/workflow_enums.dart';

/// Photo evidence. The prototype has no real images: [seed] picks a
/// deterministic placeholder tile.
class Evidence {
  const Evidence({
    required this.id,
    required this.ticketId,
    required this.phase,
    required this.caption,
    required this.uploadedBy,
    required this.at,
    required this.seed,
  });

  final String id;
  final String ticketId;
  final EvidencePhase phase;
  final String caption;
  final String uploadedBy;
  final DateTime at;
  final int seed;
}
