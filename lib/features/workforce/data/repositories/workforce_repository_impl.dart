import '../../domain/entities/technician_profile.dart';
import '../../domain/repositories/workforce_repository.dart';
import '../datasources/workforce_remote_datasource.dart';

class WorkforceRepositoryImpl implements WorkforceRepository {
  WorkforceRepositoryImpl(this._ds);
  final WorkforceRemoteDataSource _ds;

  @override
  Future<List<TechnicianProfile>> getProfiles() => _ds.profiles.list();
  @override
  Future<TechnicianProfile> getProfile(String userId) => _ds.profiles.get(userId);
  @override
  Future<TechnicianProfile> update(TechnicianProfile p) => _ds.profiles.update(p.userId, p);
}
