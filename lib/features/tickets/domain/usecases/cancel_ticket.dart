import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../role_management/domain/entities/session.dart';
import '../entities/ticket.dart';
import 'update_ticket_status.dart';

class CancelTicket {
  CancelTicket(this._update, this._uow);
  final UpdateTicketStatus _update;
  final UnitOfWork _uow;

  Future<Ticket> call({required Session actor, required String ticketId, String? reason}) => _uow.run(() => _update(
        actor: actor,
        ticketId: ticketId,
        to: TicketStatus.cancelled,
        message: reason == null || reason.trim().isEmpty ? 'Ticket cancelled' : 'Ticket cancelled: ${reason.trim()}',
      ));
}
