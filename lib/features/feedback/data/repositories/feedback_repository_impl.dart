import '../../domain/entities/feedback.dart';
import '../../domain/repositories/feedback_repository.dart';
import '../datasources/feedback_remote_datasource.dart';

class FeedbackRepositoryImpl implements FeedbackRepository {
  FeedbackRepositoryImpl(this._ds);
  final FeedbackRemoteDataSource _ds;

  @override
  Future<List<Feedback>> getAll({String? ticketId, String? technicianId, String? orgId}) =>
      _ds.feedback.list(where: {'ticketId': ?ticketId, 'technicianId': ?technicianId, 'orgId': ?orgId});
  @override
  Future<Feedback> create(Feedback f) => _ds.feedback.create(f);
}
