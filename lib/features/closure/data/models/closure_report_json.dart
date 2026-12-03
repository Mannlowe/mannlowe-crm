import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../domain/entities/closure_report.dart';

abstract final class ClosureReportJson {
  static ClosureReport decode(Json j) => ClosureReport(
        ticketId: j['ticketId'] as String,
        summary: j['summary'] as String,
        rootCause: j['rootCause'] as String,
        resolution: j['resolution'] as String,
        workPerformed: j['workPerformed'] as String,
        remarks: j['remarks'] as String,
        labourHours: j['labourHours'] as int,
        completedAt: dateOf(j['completedAt']),
        submittedBy: j['submittedBy'] as String,
        submittedAt: dateOf(j['submittedAt']),
        status: enumByName(ApprovalStatus.values, j['status']),
        decidedBy: j['decidedBy'] as String?,
        decidedAt: dateOrNull(j['decidedAt']),
        decisionNote: j['decisionNote'] as String?,
        verified: (j['verified'] as bool?) ?? false,
      );

  static Json encode(ClosureReport c) => {
        'ticketId': c.ticketId,
        'summary': c.summary,
        'rootCause': c.rootCause,
        'resolution': c.resolution,
        'workPerformed': c.workPerformed,
        'remarks': c.remarks,
        'labourHours': c.labourHours,
        'completedAt': c.completedAt.toIso8601String(),
        'submittedBy': c.submittedBy,
        'submittedAt': c.submittedAt.toIso8601String(),
        'status': c.status.name,
        'decidedBy': c.decidedBy,
        'decidedAt': isoOrNull(c.decidedAt),
        'decisionNote': c.decisionNote,
        'verified': c.verified,
      };
}
