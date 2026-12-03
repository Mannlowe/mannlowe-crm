import '../../../../shared/enums/workflow_enums.dart';

/// Return-merchandise authorisation. Linked to a ticket, the product
/// (asset) and the faulty component (a catalogue part).
class RmaRequest {
  const RmaRequest({
    required this.id,
    required this.number,
    required this.ticketId,
    required this.assetId,
    required this.partId,
    required this.quantity,
    required this.reason,
    required this.requestedBy,
    required this.createdAt,
    this.remarks = '',
    this.status = RmaStatus.requested,
    this.decidedBy,
    this.decisionNote,
  });

  final String id;
  final String number; // RMA-0001
  final String ticketId;
  final String assetId; // product
  final String partId; // component
  final int quantity;
  final String reason; // fault description (required)
  final String requestedBy;
  final DateTime createdAt;
  final String remarks;
  final RmaStatus status;
  final String? decidedBy;
  final String? decisionNote;

  RmaRequest copyWith({RmaStatus? status, String? decidedBy, String? decisionNote}) => RmaRequest(
        id: id,
        number: number,
        ticketId: ticketId,
        assetId: assetId,
        partId: partId,
        quantity: quantity,
        reason: reason,
        requestedBy: requestedBy,
        createdAt: createdAt,
        remarks: remarks,
        status: status ?? this.status,
        decidedBy: decidedBy ?? this.decidedBy,
        decisionNote: decisionNote ?? this.decisionNote,
      );
}
