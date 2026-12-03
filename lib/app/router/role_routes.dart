import 'package:flutter/material.dart';

import '../../shared/enums/user_role.dart';
import 'routes.dart';

/// One bottom-navigation tab of a role shell.
class RoleTab {
  const RoleTab(this.label, this.icon, this.selectedIcon, this.path);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String path;
}

/// Role-specific navigation (spec section 6) and the route guard rules.
/// UI-level only: real authorisation must be enforced by the backend later.
abstract final class RoleRoutes {
  static const clientTabs = [
    RoleTab('Home', Icons.home_outlined, Icons.home_rounded, Routes.clientHome),
    RoleTab('Tickets', Icons.confirmation_number_outlined, Icons.confirmation_number_rounded, Routes.clientTickets),
    RoleTab('Payments', Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded, Routes.clientPayments),
    RoleTab('Chat', Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, Routes.clientChat),
    RoleTab('Profile', Icons.person_outline_rounded, Icons.person_rounded, Routes.clientProfile),
  ];

  static const managerTabs = [
    RoleTab('Overview', Icons.dashboard_outlined, Icons.dashboard_rounded, Routes.managerOverview),
    RoleTab('Clients', Icons.apartment_outlined, Icons.apartment_rounded, Routes.managerClients),
    RoleTab('Jobs', Icons.assignment_outlined, Icons.assignment_rounded, Routes.managerJobs),
    RoleTab('Team', Icons.groups_outlined, Icons.groups_rounded, Routes.managerTeam),
    RoleTab('Finance', Icons.payments_outlined, Icons.payments_rounded, Routes.managerFinance),
  ];

  static const adminTabs = [
    RoleTab('Dashboard', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, Routes.adminDashboard),
    RoleTab('Users', Icons.manage_accounts_outlined, Icons.manage_accounts_rounded, Routes.adminUsers),
    RoleTab('Operations', Icons.engineering_outlined, Icons.engineering_rounded, Routes.adminOperations),
    RoleTab('Reports', Icons.insights_outlined, Icons.insights_rounded, Routes.adminReports),
    RoleTab('Settings', Icons.settings_outlined, Icons.settings_rounded, Routes.adminSettings),
  ];

  static const supervisorTabs = [
    RoleTab('Overview', Icons.dashboard_outlined, Icons.dashboard_rounded, Routes.supervisorOverview),
    RoleTab('Queue', Icons.inbox_outlined, Icons.inbox_rounded, Routes.supervisorQueue),
    RoleTab('Technicians', Icons.engineering_outlined, Icons.engineering_rounded, Routes.supervisorTechnicians),
    RoleTab('Approvals', Icons.fact_check_outlined, Icons.fact_check_rounded, Routes.supervisorApprovals),
    RoleTab('Alerts', Icons.notifications_active_outlined, Icons.notifications_active_rounded, Routes.supervisorAlerts),
  ];

  static const technicianTabs = [
    RoleTab('Home', Icons.home_outlined, Icons.home_rounded, Routes.technicianHome),
    RoleTab('My Jobs', Icons.work_outline_rounded, Icons.work_rounded, Routes.technicianJobs),
    RoleTab('Schedule', Icons.calendar_month_outlined, Icons.calendar_month_rounded, Routes.technicianSchedule),
    RoleTab('Parts', Icons.inventory_2_outlined, Icons.inventory_2_rounded, Routes.technicianParts),
    RoleTab('Profile', Icons.person_outline_rounded, Icons.person_rounded, Routes.technicianProfile),
  ];

  static List<RoleTab> tabsOf(UserRole role) => switch (role) {
        UserRole.client => clientTabs,
        UserRole.manager => managerTabs,
        UserRole.admin => adminTabs,
        UserRole.supervisor => supervisorTabs,
        UserRole.technician => technicianTabs,
      };

  static String homeOf(UserRole role) => tabsOf(role).first.path;

  /// `/client/...` -> client, `/job/...` -> technician, ... or null for shared screens.
  static UserRole? ownerOf(String location) {
    for (final r in UserRole.values) {
      if (location == '/${r.slug}' || location.startsWith('/${r.slug}/')) return r;
    }
    return null;
  }

  /// Paths shared by a subset of roles (everything else is open to any signed-in role).
  static const _restricted = <String, Set<UserRole>>{
    '/job/': {UserRole.technician},
    '/work-history': {UserRole.technician},
    '/assign/': {UserRole.manager, UserRole.supervisor, UserRole.admin},
    '/closure/': {UserRole.manager, UserRole.supervisor, UserRole.admin},
    '/expenses': {UserRole.manager, UserRole.supervisor},
    '/escalations': {UserRole.supervisor, UserRole.admin},
    '/audit': {UserRole.admin},
    '/clients/': {UserRole.manager, UserRole.admin, UserRole.supervisor},
    '/technicians/': {UserRole.manager, UserRole.admin, UserRole.supervisor},
    '/outstanding': {UserRole.manager, UserRole.admin},
    '/tickets/new': {UserRole.client},
  };

  /// May [role] open [location]?
  static bool canAccess(UserRole role, String location) {
    final owner = ownerOf(location);
    if (owner != null) return owner == role;
    for (final e in _restricted.entries) {
      final bare = e.key.endsWith('/') ? e.key.substring(0, e.key.length - 1) : e.key;
      if (location == bare || location.startsWith('$bare/')) return e.value.contains(role);
    }
    return true;
  }
}
