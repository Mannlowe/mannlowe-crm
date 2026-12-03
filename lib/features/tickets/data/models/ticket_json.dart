import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../domain/entities/ticket.dart';

abstract final class TicketJson {
  static Ticket decode(Json j) => Ticket(
        id: j['id'] as String,
        number: j['number'] as String,
        orgId: j['orgId'] as String,
        assetId: j['assetId'] as String,
        createdBy: j['createdBy'] as String,
        title: j['title'] as String,
        description: j['description'] as String,
        categoryId: j['categoryId'] as String,
        priority: enumByName(TicketPriority.values, j['priority']),
        status: enumByName(TicketStatus.values, j['status']),
        createdAt: dateOf(j['createdAt']),
        updatedAt: dateOf(j['updatedAt']),
        slaDueAt: dateOf(j['slaDueAt']),
        closedAt: dateOrNull(j['closedAt']),
        escalated: (j['escalated'] as bool?) ?? false,
        escalationReason: j['escalationReason'] as String?,
        contactName: j['contactName'] as String?,
        contactPhone: j['contactPhone'] as String?,
        contactEmail: j['contactEmail'] as String?,
        siteAddress: j['siteAddress'] as String?,
      );

  static Json encode(Ticket t) => {
        'id': t.id,
        'number': t.number,
        'orgId': t.orgId,
        'assetId': t.assetId,
        'createdBy': t.createdBy,
        'title': t.title,
        'description': t.description,
        'categoryId': t.categoryId,
        'priority': t.priority.name,
        'status': t.status.name,
        'createdAt': t.createdAt.toIso8601String(),
        'updatedAt': t.updatedAt.toIso8601String(),
        'slaDueAt': t.slaDueAt.toIso8601String(),
        'closedAt': isoOrNull(t.closedAt),
        'escalated': t.escalated,
        'escalationReason': t.escalationReason,
        'contactName': t.contactName,
        'contactPhone': t.contactPhone,
        'contactEmail': t.contactEmail,
        'siteAddress': t.siteAddress,
      };
}
