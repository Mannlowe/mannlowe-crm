import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/models/charge_json.dart';
import '../../domain/entities/invoice.dart';

abstract final class InvoiceJson {
  static Invoice decode(Json j) => Invoice(
        id: j['id'] as String,
        number: j['number'] as String,
        ticketId: j['ticketId'] as String,
        orgId: j['orgId'] as String,
        charges: ChargeJson.decode(j['charges'] as Json),
        issuedAt: dateOf(j['issuedAt']),
        dueAt: dateOf(j['dueAt']),
        estimateId: j['estimateId'] as String?,
      );

  static Json encode(Invoice i) => {
        'id': i.id,
        'number': i.number,
        'ticketId': i.ticketId,
        'orgId': i.orgId,
        'charges': ChargeJson.encode(i.charges),
        'issuedAt': i.issuedAt.toIso8601String(),
        'dueAt': i.dueAt.toIso8601String(),
        'estimateId': i.estimateId,
      };
}
