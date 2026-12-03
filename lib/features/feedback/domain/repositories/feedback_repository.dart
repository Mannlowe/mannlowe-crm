import '../entities/feedback.dart';

abstract interface class FeedbackRepository {
  Future<List<Feedback>> getAll({String? ticketId, String? technicianId, String? orgId});
  Future<Feedback> create(Feedback feedback);
}
