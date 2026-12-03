import 'package:flutter/material.dart';

import '../../shared/enums/user_role.dart';

/// Presentation-only text and icon for each role.
extension UserRoleVisuals on UserRole {
  IconData get icon => switch (this) {
        UserRole.client => Icons.business_center_outlined,
        UserRole.manager => Icons.supervisor_account_outlined,
        UserRole.admin => Icons.admin_panel_settings_outlined,
        UserRole.supervisor => Icons.fact_check_outlined,
        UserRole.technician => Icons.engineering_outlined,
      };

  /// One line shown on the demo role picker.
  String get blurb => switch (this) {
        UserRole.client => 'Raise service requests, track tickets, approve estimates and pay invoices (demo).',
        UserRole.manager => 'Monitor clients and jobs, review estimates and expenses, follow team workload and collections.',
        UserRole.admin => 'Manage users, roles, organisations, settings, reports and the audit log.',
        UserRole.supervisor => 'Run daily operations: assign technicians, handle escalations, approve RMAs and closures.',
        UserRole.technician => 'Accept jobs, schedule visits, log service work, use spare parts and close tickets.',
      };
}
