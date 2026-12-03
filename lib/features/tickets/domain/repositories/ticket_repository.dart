import '../entities/activity_event.dart';
import '../entities/ticket.dart';

abstract interface class TicketRepository {
  Future<List<Ticket>> getAll();
  Future<Ticket> getById(String id);

  /// Server assigns [Ticket.id] and [Ticket.number] when blank.
  Future<Ticket> create(Ticket ticket);
  Future<Ticket> update(Ticket ticket);

  /// Timeline events, optionally for a single ticket. Append-only.
  Future<List<ActivityEvent>> getActivity({String? ticketId});
  Future<ActivityEvent> addActivity(ActivityEvent event);
}
