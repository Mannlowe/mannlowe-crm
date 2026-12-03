import '../../../../shared/enums/workflow_enums.dart';

/// Ticket-linked video consultation (Jitsi in the real app; simulated here).
class CallRequest {
  const CallRequest({
    required this.id,
    required this.meetingId,
    required this.ticketId,
    required this.requestedBy,
    required this.preferredAt,
    required this.status,
    required this.createdAt,
    this.hostId,
    this.note = '',
    this.durationSeconds,
  });

  final String id;
  final String meetingId; // FCM-0001
  final String ticketId;
  final String requestedBy;
  final String? hostId; // technician / support engineer
  final DateTime preferredAt;
  final CallStatus status;
  final DateTime createdAt;
  final String note;
  final int? durationSeconds;

  CallRequest copyWith({String? hostId, DateTime? preferredAt, CallStatus? status, int? durationSeconds}) => CallRequest(
        id: id,
        meetingId: meetingId,
        ticketId: ticketId,
        requestedBy: requestedBy,
        preferredAt: preferredAt ?? this.preferredAt,
        status: status ?? this.status,
        createdAt: createdAt,
        hostId: hostId ?? this.hostId,
        note: note,
        durationSeconds: durationSeconds ?? this.durationSeconds,
      );
}
