import '../../domain/entities/activity_event.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/repositories/ticket_repository.dart';
import '../datasources/ticket_remote_datasource.dart';

class TicketRepositoryImpl implements TicketRepository {
  TicketRepositoryImpl(this._ds);
  final TicketRemoteDataSource _ds;

  @override
  Future<List<Ticket>> getAll() => _ds.tickets.list();
  @override
  Future<Ticket> getById(String id) => _ds.tickets.get(id);
  @override
  Future<Ticket> create(Ticket ticket) => _ds.tickets.create(ticket);
  @override
  Future<Ticket> update(Ticket ticket) => _ds.tickets.update(ticket.id, ticket);

  @override
  Future<List<ActivityEvent>> getActivity({String? ticketId}) =>
      _ds.activity.list(where: {'ticketId': ?ticketId});
  @override
  Future<ActivityEvent> addActivity(ActivityEvent event) => _ds.activity.create(event);
}
