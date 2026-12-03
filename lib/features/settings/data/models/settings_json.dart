import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../domain/entities/billing_settings.dart';
import '../../domain/entities/service_category.dart';
import '../../domain/entities/sla_policy.dart';
import '../../domain/entities/workflow_settings.dart';

abstract final class ServiceCategoryJson {
  static ServiceCategory decode(Json j) => ServiceCategory(
        id: j['id'] as String,
        name: j['name'] as String,
        iconKey: j['iconKey'] as String,
        active: (j['active'] as bool?) ?? true,
      );

  static Json encode(ServiceCategory c) =>
      {'id': c.id, 'name': c.name, 'iconKey': c.iconKey, 'active': c.active};
}

abstract final class SlaPolicyJson {
  static SlaPolicy decode(Json j) => SlaPolicy(
        priority: enumByName(TicketPriority.values, j['priority']),
        responseHours: j['responseHours'] as int,
        resolutionHours: j['resolutionHours'] as int,
      );

  static Json encode(SlaPolicy p) => {
        'priority': p.priority.name,
        'responseHours': p.responseHours,
        'resolutionHours': p.resolutionHours,
      };
}

abstract final class BillingSettingsJson {
  static BillingSettings decode(Json j) => BillingSettings(
        gstBasisPoints: j['gstBasisPoints'] as int,
        labourRatePerHourPaise: j['labourRatePerHourPaise'] as int,
        visitChargePaise: j['visitChargePaise'] as int,
        currency: j['currency'] as String,
        invoicePrefix: j['invoicePrefix'] as String,
        paymentTermsDays: j['paymentTermsDays'] as int,
      );

  static Json encode(BillingSettings b) => {
        'gstBasisPoints': b.gstBasisPoints,
        'labourRatePerHourPaise': b.labourRatePerHourPaise,
        'visitChargePaise': b.visitChargePaise,
        'currency': b.currency,
        'invoicePrefix': b.invoicePrefix,
        'paymentTermsDays': b.paymentTermsDays,
      };
}

/// role slug -> list of permission names.
abstract final class RolePermissionsJson {
  static Map<UserRole, Set<Permission>> decode(Json j) => {
        for (final e in j.entries)
          enumByName(UserRole.values, e.key): {
            for (final p in e.value as List) enumByName(Permission.values, p),
          },
      };

  static Json encode(Map<UserRole, Set<Permission>> m) => {
        for (final e in m.entries) e.key.name: [for (final p in e.value) p.name],
      };
}

abstract final class WorkflowSettingsJson {
  static WorkflowSettings decode(Json j) => WorkflowSettings(
        blockDuplicateTickets: (j['blockDuplicateTickets'] as bool?) ?? true,
        warnOutOfWarranty: (j['warnOutOfWarranty'] as bool?) ?? true,
        requireClosureImages: (j['requireClosureImages'] as bool?) ?? true,
        requirePartRemarks: (j['requirePartRemarks'] as bool?) ?? false,
        requireEstimateBeforeClosure: (j['requireEstimateBeforeClosure'] as bool?) ?? true,
      );

  static Json encode(WorkflowSettings w) => {
        'blockDuplicateTickets': w.blockDuplicateTickets,
        'warnOutOfWarranty': w.warnOutOfWarranty,
        'requireClosureImages': w.requireClosureImages,
        'requirePartRemarks': w.requirePartRemarks,
        'requireEstimateBeforeClosure': w.requireEstimateBeforeClosure,
      };
}
