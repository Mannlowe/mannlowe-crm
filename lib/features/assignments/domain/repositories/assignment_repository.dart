import '../entities/assignment.dart';

abstract interface class AssignmentRepository {
  Future<List<Assignment>> getAll({String? ticketId, String? technicianId});
  Future<Assignment> getById(String id);
  Future<Assignment> create(Assignment assignment);
  Future<Assignment> update(Assignment assignment);
}
