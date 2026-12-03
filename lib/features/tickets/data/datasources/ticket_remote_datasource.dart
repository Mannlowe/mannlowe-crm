import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/activity_event.dart';
import '../../domain/entities/ticket.dart';
import '../models/activity_event_json.dart';
import '../models/ticket_json.dart';

class TicketRemoteDataSource {
  TicketRemoteDataSource(ApiClient api)
      : tickets = RemoteCollection(api, 'tickets', decode: TicketJson.decode, encode: TicketJson.encode),
        activity = RemoteCollection(api, 'activity', decode: ActivityEventJson.decode, encode: ActivityEventJson.encode);
  final RemoteCollection<Ticket> tickets;
  final RemoteCollection<ActivityEvent> activity;
}
