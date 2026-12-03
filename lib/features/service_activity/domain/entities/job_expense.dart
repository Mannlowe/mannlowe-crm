import '../../../../shared/enums/workflow_enums.dart';

class JobExpense {
  const JobExpense({
    required this.id,
    required this.ticketId,
    required this.technicianId,
    required this.category,
    required this.amountPaise,
    required this.note,
    required this.at,
    this.status = ApprovalStatus.pending,
    this.decidedBy,
  });

  final String id;
  final String ticketId;
  final String technicianId;
  final ExpenseCategory category;
  final int amountPaise;
  final String note;
  final DateTime at;
  final ApprovalStatus status;
  final String? decidedBy;

  JobExpense copyWith({ApprovalStatus? status, String? decidedBy}) => JobExpense(
        id: id,
        ticketId: ticketId,
        technicianId: technicianId,
        category: category,
        amountPaise: amountPaise,
        note: note,
        at: at,
        status: status ?? this.status,
        decidedBy: decidedBy ?? this.decidedBy,
      );
}
