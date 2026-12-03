import '../entities/call_request.dart';

abstract interface class CallRequestRepository {
  Future<List<CallRequest>> getAll({String? requestedBy, String? ticketId, String? hostId});
  Future<CallRequest> getById(String id);

  /// Server assigns id and meeting id (FCM-0001).
  Future<CallRequest> create(CallRequest request);
  Future<CallRequest> update(CallRequest request);
}
