/// Customer feedback after ticket closure. Ratings are 1-5 stars.
class Feedback {
  const Feedback({
    required this.id,
    required this.ticketId,
    required this.orgId,
    required this.userId,
    required this.technicianId,
    required this.behaviour,
    required this.resolution,
    required this.responseTime,
    required this.overall,
    required this.comment,
    required this.createdAt,
  });

  final String id;
  final String ticketId;
  final String orgId;
  final String userId;
  final String technicianId;
  final int behaviour; // engineer behaviour
  final int resolution; // resolution quality
  final int responseTime;
  final int overall; // overall satisfaction
  final String comment;
  final DateTime createdAt;

  double get average => (behaviour + resolution + responseTime + overall) / 4;
}
