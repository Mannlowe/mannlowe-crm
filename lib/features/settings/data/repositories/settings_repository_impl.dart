import '../../../../core/permissions/permission.dart';
import '../../../../shared/enums/user_role.dart';
import '../../domain/entities/billing_settings.dart';
import '../../domain/entities/service_category.dart';
import '../../domain/entities/sla_policy.dart';
import '../../domain/entities/workflow_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_remote_datasource.dart';
import '../models/settings_json.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._ds);
  final SettingsRemoteDataSource _ds;

  @override
  Future<List<ServiceCategory>> getCategories() => _ds.categories.list();
  @override
  Future<ServiceCategory> createCategory(ServiceCategory c) => _ds.categories.create(c);
  @override
  Future<ServiceCategory> updateCategory(ServiceCategory c) => _ds.categories.update(c.id, c);

  @override
  Future<List<SlaPolicy>> getSlaPolicies() => _ds.slaPolicies.list();
  @override
  Future<SlaPolicy> updateSlaPolicy(SlaPolicy p) => _ds.slaPolicies.update(p.priority.name, p);

  @override
  Future<BillingSettings> getBilling() async => BillingSettingsJson.decode(await _ds.api.getOne('settings/billing'));
  @override
  Future<BillingSettings> saveBilling(BillingSettings s) async =>
      BillingSettingsJson.decode(await _ds.api.put('settings/billing', BillingSettingsJson.encode(s)));

  @override
  Future<WorkflowSettings> getWorkflow() async => WorkflowSettingsJson.decode(await _ds.api.getOne('settings/workflow'));
  @override
  Future<WorkflowSettings> saveWorkflow(WorkflowSettings w) async =>
      WorkflowSettingsJson.decode(await _ds.api.put('settings/workflow', WorkflowSettingsJson.encode(w)));

  @override
  Future<Map<UserRole, Set<Permission>>> getRolePermissions() async =>
      RolePermissionsJson.decode(await _ds.api.getOne('settings/role-permissions'));
  @override
  Future<Map<UserRole, Set<Permission>>> saveRolePermissions(Map<UserRole, Set<Permission>> p) async =>
      RolePermissionsJson.decode(await _ds.api.put('settings/role-permissions', RolePermissionsJson.encode(p)));
}
