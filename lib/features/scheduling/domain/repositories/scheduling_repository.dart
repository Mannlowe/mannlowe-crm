import '../entities/visit.dart';

abstract interface class SchedulingRepository {
  Future<List<Visit>> getVisits({String? ticketId, String? technicianId});
  Future<Visit> create(Visit visit);
  Future<Visit> update(Visit visit);
}
