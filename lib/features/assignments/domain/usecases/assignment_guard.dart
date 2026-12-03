import '../../../../core/errors/failures.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../role_management/domain/entities/session.dart';
import '../entities/assignment.dart';
import '../repositories/assignment_repository.dart';

/// "Only the assigned engineer can do this" - used by every technician-side
/// workflow (travel, service activity, parts, RMA, closure).
class AssignmentGuard {
  AssignmentGuard(this._assignments);
  final AssignmentRepository _assignments;

  Future<Assignment> requireAssignedEngineer(Session actor, String ticketId) async {
    final all = await _assignments.getAll(ticketId: ticketId);
    final mine = all.where((a) => a.technicianId == actor.user.id && a.status == AssignmentStatus.accepted);
    if (mine.isEmpty) {
      throw const RuleViolation('Only the engineer assigned to this ticket can do that.');
    }
    return mine.first;
  }
}
