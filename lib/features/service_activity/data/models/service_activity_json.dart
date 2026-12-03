import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/evidence.dart';
import '../../domain/entities/job_expense.dart';
import '../../domain/entities/work_log.dart';

abstract final class WorkLogJson {
  static WorkLog decode(Json j) => WorkLog(
        id: j['id'] as String,
        ticketId: j['ticketId'] as String,
        technicianId: j['technicianId'] as String,
        kind: enumByName(WorkLogKind.values, j['kind']),
        text: j['text'] as String,
        at: dateOf(j['at']),
      );

  static Json encode(WorkLog w) => {
        'id': w.id,
        'ticketId': w.ticketId,
        'technicianId': w.technicianId,
        'kind': w.kind.name,
        'text': w.text,
        'at': w.at.toIso8601String(),
      };
}

abstract final class EvidenceJson {
  static Evidence decode(Json j) => Evidence(
        id: j['id'] as String,
        ticketId: j['ticketId'] as String,
        phase: enumByName(EvidencePhase.values, j['phase']),
        caption: j['caption'] as String,
        uploadedBy: j['uploadedBy'] as String,
        at: dateOf(j['at']),
        seed: j['seed'] as int,
      );

  static Json encode(Evidence e) => {
        'id': e.id,
        'ticketId': e.ticketId,
        'phase': e.phase.name,
        'caption': e.caption,
        'uploadedBy': e.uploadedBy,
        'at': e.at.toIso8601String(),
        'seed': e.seed,
      };
}

abstract final class JobExpenseJson {
  static JobExpense decode(Json j) => JobExpense(
        id: j['id'] as String,
        ticketId: j['ticketId'] as String,
        technicianId: j['technicianId'] as String,
        category: enumByName(ExpenseCategory.values, j['category']),
        amountPaise: j['amountPaise'] as int,
        note: j['note'] as String,
        at: dateOf(j['at']),
        status: enumByName(ApprovalStatus.values, j['status']),
        decidedBy: j['decidedBy'] as String?,
      );

  static Json encode(JobExpense e) => {
        'id': e.id,
        'ticketId': e.ticketId,
        'technicianId': e.technicianId,
        'category': e.category.name,
        'amountPaise': e.amountPaise,
        'note': e.note,
        'at': e.at.toIso8601String(),
        'status': e.status.name,
        'decidedBy': e.decidedBy,
      };
}
