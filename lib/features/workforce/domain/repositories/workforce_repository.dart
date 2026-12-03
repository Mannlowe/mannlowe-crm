import '../entities/technician_profile.dart';

abstract interface class WorkforceRepository {
  Future<List<TechnicianProfile>> getProfiles();
  Future<TechnicianProfile> getProfile(String userId);
  Future<TechnicianProfile> update(TechnicianProfile profile);
}
