import '../../domain/entities/assignment.dart';
import '../../domain/repositories/assignment_repository.dart';
import '../datasources/assignment_remote_datasource.dart';

class AssignmentRepositoryImpl implements AssignmentRepository {
  AssignmentRepositoryImpl(this._ds);
  final AssignmentRemoteDataSource _ds;

  @override
  Future<List<Assignment>> getAll({String? ticketId, String? technicianId}) => _ds.assignments.list(where: {
        'ticketId': ?ticketId,
        'technicianId': ?technicianId,
      });
  @override
  Future<Assignment> getById(String id) => _ds.assignments.get(id);
  @override
  Future<Assignment> create(Assignment a) => _ds.assignments.create(a);
  @override
  Future<Assignment> update(Assignment a) => _ds.assignments.update(a.id, a);
}
