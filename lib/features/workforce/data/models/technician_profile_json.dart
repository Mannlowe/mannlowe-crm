import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/technician_profile.dart';

abstract final class TechnicianProfileJson {
  static TechnicianProfile decode(Json j) => TechnicianProfile(
        userId: j['userId'] as String,
        reportsTo: j['reportsTo'] as String,
        skills: [for (final s in j['skills'] as List) s as String],
        zone: j['zone'] as String,
        rating: (j['rating'] as num).toDouble(),
        availability: enumByName(TechnicianAvailability.values, j['availability']),
        mapX: (j['mapX'] as num).toDouble(),
        mapY: (j['mapY'] as num).toDouble(),
        jobsCompleted: j['jobsCompleted'] as int,
      );

  static Json encode(TechnicianProfile t) => {
        'userId': t.userId,
        'reportsTo': t.reportsTo,
        'skills': t.skills,
        'zone': t.zone,
        'rating': t.rating,
        'availability': t.availability.name,
        'mapX': t.mapX,
        'mapY': t.mapY,
        'jobsCompleted': t.jobsCompleted,
      };
}
