import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/models/money.dart';

/// Quotation the client approves before work proceeds (proposed extension).
class Estimate {
  const Estimate({
    required this.id,
    required this.number,
    required this.ticketId,
    required this.orgId,
    required this.charges,
    required this.createdBy,
    required this.createdAt,
    this.status = ApprovalStatus.pending,
    this.decidedAt,
    this.note,
  });

  final String id;
  final String number; // EST-0001
  final String ticketId;
  final String orgId;
  final ChargeBreakdown charges;
  final String createdBy;
  final DateTime createdAt;
  final ApprovalStatus status;
  final DateTime? decidedAt;
  final String? note;

  int get totalPaise => charges.totalPaise;

  Estimate copyWith({ChargeBreakdown? charges, ApprovalStatus? status, DateTime? decidedAt, String? note}) => Estimate(
        id: id,
        number: number,
        ticketId: ticketId,
        orgId: orgId,
        charges: charges ?? this.charges,
        createdBy: createdBy,
        createdAt: createdAt,
        status: status ?? this.status,
        decidedAt: decidedAt ?? this.decidedAt,
        note: note ?? this.note,
      );
}
