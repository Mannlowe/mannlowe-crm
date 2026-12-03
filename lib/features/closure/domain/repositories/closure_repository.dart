import '../entities/closure_report.dart';

abstract interface class ClosureRepository {
  Future<List<ClosureReport>> getAll();
  Future<ClosureReport?> forTicket(String ticketId);

  /// Create or replace the report for its ticket.
  Future<ClosureReport> save(ClosureReport report);
}
