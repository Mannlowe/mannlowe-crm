import '../entities/estimate.dart';

abstract interface class EstimateRepository {
  Future<List<Estimate>> getAll({String? orgId, String? ticketId});
  Future<Estimate> getById(String id);

  /// Server assigns id and number (EST-0001).
  Future<Estimate> create(Estimate estimate);
  Future<Estimate> update(Estimate estimate);
}
