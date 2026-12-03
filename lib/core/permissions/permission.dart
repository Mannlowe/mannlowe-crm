import '../../shared/enums/user_role.dart';

/// Demo-level capabilities. UI hides/shows actions from these; real
/// enforcement must live in the backend later.
enum Permission {
  // Client
  createTicket('Create service requests'),
  approveEstimate('Approve estimates'),
  payInvoice('Pay invoices (simulated)'),
  // Technician
  respondAssignment('Accept / reject assignments'),
  scheduleVisit('Schedule visits'),
  logService('Log service activity'),
  manageParts('Add spare parts to jobs'),
  submitExpense('Submit job expenses'),
  requestRma('Raise RMA requests'),
  submitClosure('Submit closure reports'),
  // Manager / supervisor
  viewAllTickets('View all tickets'),
  assignTechnician('Assign technicians'),
  escalateTicket('Escalate tickets'),
  approveExpense('Approve expenses'),
  approveClosure('Approve closures'),
  approveRma('Approve RMA requests'),
  verifyService('Verify service'),
  viewFinance('View finance & collections'),
  viewReports('View reports'),
  // Admin
  manageUsers('Manage users'),
  manageRoles('Manage roles & permissions'),
  manageOrganizations('Manage organizations'),
  configureSettings('Configure settings'),
  configureInventory('Configure inventory'),
  viewAuditLogs('View audit logs');

  const Permission(this.label);
  final String label;
}

abstract final class DefaultRolePermissions {
  static Map<UserRole, Set<Permission>> build() => {
        UserRole.client: {Permission.createTicket, Permission.approveEstimate, Permission.payInvoice},
        UserRole.technician: {
          Permission.respondAssignment,
          Permission.scheduleVisit,
          Permission.logService,
          Permission.manageParts,
          Permission.submitExpense,
          Permission.requestRma,
          Permission.submitClosure,
        },
        UserRole.manager: {
          Permission.viewAllTickets,
          Permission.assignTechnician,
          Permission.approveExpense,
          Permission.approveClosure,
          Permission.viewFinance,
          Permission.viewReports,
        },
        UserRole.supervisor: {
          Permission.viewAllTickets,
          Permission.assignTechnician,
          Permission.escalateTicket,
          Permission.approveExpense,
          Permission.approveClosure,
          Permission.approveRma,
          Permission.verifyService,
        },
        // Spec 3.3 / 4.18: administrators also assign, reassign and escalate.
        UserRole.admin: {
          Permission.viewAllTickets,
          Permission.assignTechnician,
          Permission.escalateTicket,
          Permission.viewFinance,
          Permission.viewReports,
          Permission.manageUsers,
          Permission.manageRoles,
          Permission.manageOrganizations,
          Permission.configureSettings,
          Permission.configureInventory,
          Permission.viewAuditLogs,
          Permission.approveRma,
        },
      };
}
