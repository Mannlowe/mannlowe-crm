import '../../../../core/errors/failures.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../role_management/domain/entities/session.dart';
import '../entities/billing_settings.dart';
import '../entities/service_category.dart';
import '../entities/sla_policy.dart';
import '../entities/workflow_settings.dart';
import '../repositories/settings_repository.dart';

/// Administrator configuration: categories, SLA targets, billing, workflow
/// rules and the role permission matrix. Every change is audited.
class ManageSettings {
  ManageSettings(this._settings, this._audit, this._uow);
  final SettingsRepository _settings;
  final RecordAudit _audit;
  final UnitOfWork _uow;

  static void _requireAdmin(Session actor) {
    if (actor.activeRole != UserRole.admin) throw const RuleViolation('Only an administrator can change configuration.');
  }

  /// An empty id adds a new category.
  Future<ServiceCategory> saveCategory({required Session actor, required ServiceCategory category}) async {
    _requireAdmin(actor);
    if (category.name.trim().length < 3) throw const ValidationFailure('Give the category a name (3+ characters).');
    final others = (await _settings.getCategories()).where((c) => c.id != category.id);
    if (others.any((c) => c.name.toLowerCase() == category.name.trim().toLowerCase())) {
      throw const RuleViolation('A category with that name already exists.');
    }
    return _uow.run(() async {
      final creating = category.id.isEmpty;
      final saved = creating ? await _settings.createCategory(category) : await _settings.updateCategory(category);
      await _audit(actor, creating ? 'category.created' : 'category.updated', 'category', saved.id, newValue: saved.name);
      return saved;
    });
  }

  Future<void> saveSla({required Session actor, required SlaPolicy policy}) async {
    _requireAdmin(actor);
    if (policy.responseHours < 1) throw const ValidationFailure('Response time must be at least 1 hour.');
    if (policy.resolutionHours < policy.responseHours) {
      throw const ValidationFailure('Resolution time cannot be shorter than response time.');
    }
    await _uow.run(() async {
      await _settings.updateSlaPolicy(policy);
      await _audit(actor, 'sla.updated', 'sla', policy.priority.name,
          newValue: '${policy.responseHours} h / ${policy.resolutionHours} h');
    });
  }

  Future<void> saveBilling({required Session actor, required BillingSettings billing}) async {
    _requireAdmin(actor);
    if (billing.gstBasisPoints < 0 || billing.gstBasisPoints > 5000) throw const ValidationFailure('Tax must be between 0% and 50%.');
    if (billing.labourRatePerHourPaise <= 0) throw const ValidationFailure('Labour rate must be greater than zero.');
    if (billing.visitChargePaise < 0) throw const ValidationFailure('Visit charge cannot be negative.');
    if (billing.paymentTermsDays < 0 || billing.paymentTermsDays > 90) throw const ValidationFailure('Payment terms must be 0–90 days.');
    await _uow.run(() async {
      await _settings.saveBilling(billing);
      await _audit(actor, 'billing.updated', 'settings', 'billing', newValue: 'GST ${billing.gstBasisPoints / 100}%');
    });
  }

  Future<void> saveWorkflow({required Session actor, required WorkflowSettings workflow}) async {
    _requireAdmin(actor);
    await _uow.run(() async {
      await _settings.saveWorkflow(workflow);
      await _audit(actor, 'workflow.updated', 'settings', 'workflow');
    });
  }

  Future<void> saveRolePermissions({required Session actor, required Map<UserRole, Set<Permission>> permissions}) async {
    _requireAdmin(actor);
    final admin = permissions[UserRole.admin] ?? const <Permission>{};
    if (!admin.contains(Permission.manageRoles) || !admin.contains(Permission.manageUsers)) {
      throw const RuleViolation('Administrators must keep user and role management.');
    }
    await _uow.run(() async {
      await _settings.saveRolePermissions(permissions);
      await _audit(actor, 'permissions.updated', 'settings', 'role-permissions');
    });
  }
}
