import '../entities/rma_request.dart';

abstract interface class RmaRepository {
  Future<List<RmaRequest>> getAll({String? ticketId});
  Future<RmaRequest> create(RmaRequest request);
  Future<RmaRequest> update(RmaRequest request);
}
