import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities/feedback.dart';

abstract final class FeedbackJson {
  static Feedback decode(Json j) => Feedback(
        id: j['id'] as String,
        ticketId: j['ticketId'] as String,
        orgId: j['orgId'] as String,
        userId: j['userId'] as String,
        technicianId: j['technicianId'] as String,
        behaviour: j['behaviour'] as int,
        resolution: j['resolution'] as int,
        responseTime: j['responseTime'] as int,
        overall: j['overall'] as int,
        comment: (j['comment'] as String?) ?? '',
        createdAt: dateOf(j['createdAt']),
      );

  static Json encode(Feedback f) => {
        'id': f.id,
        'ticketId': f.ticketId,
        'orgId': f.orgId,
        'userId': f.userId,
        'technicianId': f.technicianId,
        'behaviour': f.behaviour,
        'resolution': f.resolution,
        'responseTime': f.responseTime,
        'overall': f.overall,
        'comment': f.comment,
        'createdAt': f.createdAt.toIso8601String(),
      };
}
