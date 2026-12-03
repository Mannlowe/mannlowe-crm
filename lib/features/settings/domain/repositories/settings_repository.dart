import '../../../../core/permissions/permission.dart';
import '../../../../shared/enums/user_role.dart';
import '../entities/billing_settings.dart';
import '../entities/service_category.dart';
import '../entities/sla_policy.dart';
import '../entities/workflow_settings.dart';

abstract interface class SettingsRepository {
  Future<List<ServiceCategory>> getCategories();
  Future<ServiceCategory> createCategory(ServiceCategory category);
  Future<ServiceCategory> updateCategory(ServiceCategory category);

  Future<List<SlaPolicy>> getSlaPolicies();
  Future<SlaPolicy> updateSlaPolicy(SlaPolicy policy);

  Future<BillingSettings> getBilling();
  Future<BillingSettings> saveBilling(BillingSettings settings);

  Future<WorkflowSettings> getWorkflow();
  Future<WorkflowSettings> saveWorkflow(WorkflowSettings settings);

  Future<Map<UserRole, Set<Permission>>> getRolePermissions();
  Future<Map<UserRole, Set<Permission>>> saveRolePermissions(Map<UserRole, Set<Permission>> permissions);
}
