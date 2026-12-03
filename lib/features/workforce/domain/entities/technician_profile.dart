import '../../../../shared/enums/workflow_enums.dart';

/// Workforce data for a user holding the technician role.
class TechnicianProfile {
  const TechnicianProfile({
    required this.userId,
    required this.reportsTo,
    required this.skills,
    required this.zone,
    required this.rating,
    required this.availability,
    required this.mapX,
    required this.mapY,
    required this.jobsCompleted,
  });

  final String userId;

  /// Team lead (supervisor / manager) - drives "My Team" and team hierarchy.
  final String reportsTo;
  final List<String> skills;
  final String zone;

  /// Historic rating; live ratings are derived from customer feedback.
  final double rating;
  final TechnicianAvailability availability;

  /// Mock location on a normalised 0..1 map canvas (no real GPS).
  final double mapX;
  final double mapY;
  final int jobsCompleted;

  TechnicianProfile copyWith({TechnicianAvailability? availability, int? jobsCompleted}) => TechnicianProfile(
        userId: userId,
        reportsTo: reportsTo,
        skills: skills,
        zone: zone,
        rating: rating,
        availability: availability ?? this.availability,
        mapX: mapX,
        mapY: mapY,
        jobsCompleted: jobsCompleted ?? this.jobsCompleted,
      );
}
