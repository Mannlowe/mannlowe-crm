import '../../../../shared/enums/ticket_enums.dart';

class Ticket {
  const Ticket({
    required this.id,
    required this.number,
    required this.orgId,
    required this.assetId,
    required this.createdBy,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.priority,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.slaDueAt,
    this.closedAt,
    this.escalated = false,
    this.escalationReason,
    this.contactName,
    this.contactPhone,
    this.contactEmail,
    this.siteAddress,
  });

  final String id;
  final String number; // e.g. FC-1001
  final String orgId;
  final String assetId;
  final String createdBy;
  final String title;
  final String description;
  final String categoryId;
  final TicketPriority priority;
  final TicketStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime slaDueAt;
  final DateTime? closedAt;
  final bool escalated;
  final String? escalationReason;

  /// Who to reach on site and where, as captured on the request (KT 9.4).
  final String? contactName;
  final String? contactPhone;
  final String? contactEmail;
  final String? siteAddress;

  SlaState slaState(DateTime now) {
    if (status == TicketStatus.closed) {
      return (closedAt ?? now).isAfter(slaDueAt) ? SlaState.breached : SlaState.met;
    }
    if (status == TicketStatus.cancelled) return SlaState.met;
    if (now.isAfter(slaDueAt)) return SlaState.breached;
    final total = slaDueAt.difference(createdAt).inMinutes;
    final left = slaDueAt.difference(now).inMinutes;
    return (total > 0 && left * 4 < total) ? SlaState.atRisk : SlaState.onTrack;
  }

  Ticket copyWith({
    TicketStatus? status,
    TicketPriority? priority,
    DateTime? updatedAt,
    DateTime? closedAt,
    bool? escalated,
    String? escalationReason,
  }) =>
      Ticket(
        id: id,
        number: number,
        orgId: orgId,
        assetId: assetId,
        createdBy: createdBy,
        title: title,
        description: description,
        categoryId: categoryId,
        priority: priority ?? this.priority,
        status: status ?? this.status,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        slaDueAt: slaDueAt,
        closedAt: closedAt ?? this.closedAt,
        escalated: escalated ?? this.escalated,
        escalationReason: escalationReason ?? this.escalationReason,
        contactName: contactName,
        contactPhone: contactPhone,
        contactEmail: contactEmail,
        siteAddress: siteAddress,
      );
}
