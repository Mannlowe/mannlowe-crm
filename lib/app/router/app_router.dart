import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/widgets.dart';
import '../../features/authentication/presentation/screens/change_password_screen.dart';
import '../../features/authentication/presentation/screens/demo_role_selection_screen.dart';
import '../../features/authentication/presentation/screens/forgot_password_screen.dart';
import '../../features/authentication/presentation/screens/login_screen.dart';
import '../../features/authentication/presentation/screens/splash_screen.dart';
import '../../features/role_management/domain/entities/session.dart';
import '../../shared/enums/user_role.dart';
import '../../shared/providers/app_providers.dart';
import '../../features/assets/presentation/screens/asset_details_screen.dart';
import '../../features/assets/presentation/screens/assets_screen.dart';
import '../../features/assets/presentation/screens/service_history_screen.dart';
import '../../features/assignments/presentation/screens/assign_technician_screen.dart';
import '../../features/assignments/presentation/screens/assignment_response_screen.dart';
import '../../features/audit_logs/presentation/screens/audit_log_screen.dart';
import '../../features/authentication/presentation/screens/admin_users_screen.dart';
import '../../features/authentication/presentation/screens/user_editor_screen.dart';
import '../../features/chat/presentation/screens/chat_details_screen.dart';
import '../../features/chat/presentation/screens/chat_list_screen.dart';
import '../../features/chat/presentation/screens/chat_thread_screen.dart';
import '../../features/chat/presentation/screens/image_viewer_screen.dart';
import '../../features/chat/presentation/screens/invite_users_screen.dart';
import '../../features/chat/presentation/screens/new_chat_screen.dart';
import '../../features/clients/presentation/screens/client_details_screen.dart';
import '../../features/clients/presentation/screens/manager_clients_screen.dart';
import '../../features/clients/presentation/screens/organization_editor_screen.dart';
import '../../features/clients/presentation/screens/organizations_screen.dart';
import '../../features/closure/presentation/screens/closure_order_screen.dart';
import '../../features/closure/presentation/screens/closure_review_screen.dart';
import '../../features/closure/presentation/screens/supervisor_approvals_screen.dart';
import '../../features/dashboard/presentation/screens/admin_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/client_home_screen.dart';
import '../../features/dashboard/presentation/screens/manager_overview_screen.dart';
import '../../features/dashboard/presentation/screens/supervisor_alerts_screen.dart';
import '../../features/dashboard/presentation/screens/supervisor_overview_screen.dart';
import '../../features/dashboard/presentation/screens/technician_home_screen.dart';
import '../../features/estimates/presentation/screens/create_estimate_screen.dart';
import '../../features/estimates/presentation/screens/estimate_details_screen.dart';
import '../../features/estimates/presentation/screens/estimate_list_screen.dart';
import '../../features/feedback/presentation/screens/feedback_list_screen.dart';
import '../../features/feedback/presentation/screens/feedback_screen.dart';
import '../../features/inventory/presentation/screens/add_spare_part_screen.dart';
import '../../features/inventory/presentation/screens/inventory_admin_screen.dart';
import '../../features/inventory/presentation/screens/job_parts_screen.dart';
import '../../features/inventory/presentation/screens/technician_parts_screen.dart';
import '../../features/invoices/presentation/screens/invoice_details_screen.dart';
import '../../features/invoices/presentation/screens/invoice_list_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/payments/presentation/screens/client_payments_screen.dart';
import '../../features/payments/presentation/screens/manager_finance_screen.dart';
import '../../features/payments/presentation/screens/outstanding_balances_screen.dart';
import '../../features/payments/presentation/screens/pay_advance_screen.dart';
import '../../features/payments/presentation/screens/pay_invoice_screen.dart';
import '../../features/payments/presentation/screens/payment_history_screen.dart';
import '../../features/payments/presentation/screens/payment_receipt_screen.dart';
import '../../features/payments/presentation/screens/refund_details_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/reports/presentation/screens/admin_reports_screen.dart';
import '../../features/rma/presentation/screens/rma_details_screen.dart';
import '../../features/rma/presentation/screens/rma_list_screen.dart';
import '../../features/rma/presentation/screens/rma_request_screen.dart';
import '../../features/role_management/presentation/screens/role_permissions_screen.dart';
import '../../features/scheduling/presentation/screens/job_progress_screen.dart';
import '../../features/scheduling/presentation/screens/schedule_visit_screen.dart';
import '../../features/scheduling/presentation/screens/technician_schedule_screen.dart';
import '../../features/service_activity/presentation/screens/expense_review_screen.dart';
import '../../features/service_activity/presentation/screens/inspection_screen.dart';
import '../../features/service_activity/presentation/screens/job_expenses_screen.dart';
import '../../features/service_activity/presentation/screens/service_images_screen.dart';
import '../../features/service_activity/presentation/screens/service_notes_screen.dart';
import '../../features/settings/presentation/screens/admin_settings_screen.dart';
import '../../features/settings/presentation/screens/billing_settings_screen.dart';
import '../../features/settings/presentation/screens/categories_screen.dart';
import '../../features/settings/presentation/screens/demo_control_screen.dart';
import '../../features/settings/presentation/screens/local_api_console_screen.dart';
import '../../features/settings/presentation/screens/payment_config_screen.dart';
import '../../features/settings/presentation/screens/sla_settings_screen.dart';
import '../../features/settings/presentation/screens/workflow_rules_screen.dart';
import '../../features/team/presentation/screens/my_team_screen.dart';
import '../../features/tickets/presentation/screens/admin_operations_screen.dart';
import '../../features/tickets/presentation/screens/client_tickets_screen.dart';
import '../../features/tickets/presentation/screens/create_ticket_screen.dart';
import '../../features/tickets/presentation/screens/escalation_queue_screen.dart';
import '../../features/tickets/presentation/screens/manager_jobs_screen.dart';
import '../../features/tickets/presentation/screens/supervisor_queue_screen.dart';
import '../../features/tickets/presentation/screens/technician_jobs_screen.dart';
import '../../features/tickets/presentation/screens/ticket_details_screen.dart';
import '../../features/video_support/presentation/screens/call_requests_screen.dart';
import '../../features/video_support/presentation/screens/request_call_screen.dart';
import '../../features/video_support/presentation/screens/video_call_screen.dart';
import '../../features/workforce/presentation/screens/manager_team_screen.dart';
import '../../features/workforce/presentation/screens/supervisor_technicians_screen.dart';
import '../../features/workforce/presentation/screens/technician_details_screen.dart';
import '../../features/workforce/presentation/screens/work_history_screen.dart';
import 'role_routes.dart';
import 'role_shell.dart';
import 'routes.dart';

/// Root navigator: pushed detail screens use it so they cover the bottom navigation.
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Single GoRouter for the app. It re-evaluates [_redirect] whenever the session
/// changes, so signing in, signing out, role switching and an expired session
/// all move the user to the right place without any screen doing navigation work.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _SessionRefresh();
  ref.listen(sessionProvider, (_, _) => refresh.notify());
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => _redirect(ref.read(sessionProvider), state.uri.path),
    errorBuilder: (context, state) => const _NotFoundScreen(),
    routes: _routes,
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _SessionRefresh extends ChangeNotifier {
  void notify() => notifyListeners();
}

const _publicPaths = {Routes.splash, Routes.login, Routes.forgotPassword, Routes.demo};

/// Route guard (UI-level only; real authorisation belongs on the server).
String? _redirect(Session? session, String path) {
  if (session == null) return _publicPaths.contains(path) ? null : Routes.login;
  if (path == Routes.splash) return null; // the splash screen hands over after its short intro
  if (_publicPaths.contains(path)) return RoleRoutes.homeOf(session.activeRole);
  if (path == Routes.denied) return null;
  if (RoleRoutes.canAccess(session.activeRole, path)) return null;
  // A role-switch leaves the old role's URL behind: send the user home.
  final owner = RoleRoutes.ownerOf(path);
  if (owner != null && session.user.hasRole(owner)) return RoleRoutes.homeOf(session.activeRole);
  return Routes.denied;
}

final _routes = <RouteBase>[
    GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
    GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
    GoRoute(path: Routes.forgotPassword, builder: (_, _) => const ForgotPasswordScreen()),
    GoRoute(path: Routes.demo, builder: (_, _) => const DemoRoleSelectionScreen()),
    GoRoute(path: Routes.changePassword, builder: (_, _) => const ChangePasswordScreen()),
    GoRoute(path: Routes.denied, builder: (_, _) => const _DeniedScreen()),

    // ---- one shell per role; the five tabs keep their own navigation state
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => RoleShell(role: UserRole.client, navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.clientHome, builder: (_, _) => const ClientHomeScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.clientTickets, builder: (_, _) => const ClientTicketsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.clientPayments, builder: (_, _) => const ClientPaymentsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.clientChat, builder: (_, _) => const ChatListScreen(asTab: true)),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.clientProfile, builder: (_, _) => const ProfileScreen(asTab: true)),
          ],
        ),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => RoleShell(role: UserRole.manager, navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.managerOverview, builder: (_, _) => const ManagerOverviewScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.managerClients, builder: (_, _) => const ManagerClientsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.managerJobs, builder: (_, _) => const ManagerJobsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.managerTeam, builder: (_, _) => const ManagerTeamScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.managerFinance, builder: (_, _) => const ManagerFinanceScreen()),
          ],
        ),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => RoleShell(role: UserRole.admin, navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.adminDashboard, builder: (_, _) => const AdminDashboardScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.adminUsers, builder: (_, _) => const AdminUsersScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.adminOperations, builder: (_, _) => const AdminOperationsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.adminReports, builder: (_, _) => const AdminReportsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.adminSettings, builder: (_, _) => const AdminSettingsScreen()),
          ],
        ),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => RoleShell(role: UserRole.supervisor, navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.supervisorOverview, builder: (_, _) => const SupervisorOverviewScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.supervisorQueue, builder: (_, _) => const SupervisorQueueScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.supervisorTechnicians, builder: (_, _) => const SupervisorTechniciansScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.supervisorApprovals, builder: (_, _) => const SupervisorApprovalsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.supervisorAlerts, builder: (_, _) => const SupervisorAlertsScreen()),
          ],
        ),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => RoleShell(role: UserRole.technician, navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.technicianHome, builder: (_, _) => const TechnicianHomeScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.technicianJobs, builder: (_, _) => const TechnicianJobsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.technicianSchedule, builder: (_, _) => const TechnicianScheduleScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.technicianParts, builder: (_, _) => const TechnicianPartsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: Routes.technicianProfile, builder: (_, _) => const ProfileScreen(asTab: true)),
          ],
        ),
      ],
    ),

    // ---- screens pushed above the tabs (cover the bottom navigation)
    GoRoute(path: Routes.chats, builder: (_, _) => AppDataGate(child: const ChatListScreen())),
    GoRoute(path: Routes.profile, builder: (_, _) => AppDataGate(child: const ProfileScreen())),
    GoRoute(path: Routes.notifications, builder: (_, _) => AppDataGate(child: const NotificationsScreen())),
    GoRoute(path: Routes.editProfile, builder: (_, _) => AppDataGate(child: const EditProfileScreen())),
    GoRoute(path: Routes.team, builder: (_, _) => AppDataGate(child: const MyTeamScreen())),
    GoRoute(path: Routes.newTicket, builder: (_, _) => AppDataGate(child: const CreateTicketScreen())),
    GoRoute(path: Routes.ticketPattern, builder: (_, state) => AppDataGate(child: TicketDetailsScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.assignPattern, builder: (_, state) => AppDataGate(child: AssignTechnicianScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.assets, builder: (_, _) => AppDataGate(child: const AssetsScreen())),
    GoRoute(path: Routes.assetPattern, builder: (_, state) => AppDataGate(child: AssetDetailsScreen(assetId: state.pathParameters['id']!))),
    GoRoute(path: Routes.serviceHistory, builder: (_, _) => AppDataGate(child: const ServiceHistoryScreen())),
    GoRoute(path: Routes.feedbackList, builder: (_, _) => AppDataGate(child: const FeedbackListScreen())),
    GoRoute(path: Routes.feedbackPattern, builder: (_, state) => AppDataGate(child: FeedbackScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.calls, builder: (_, _) => AppDataGate(child: const CallRequestsScreen())),
    GoRoute(path: Routes.requestCallPattern, builder: (_, state) => AppDataGate(child: RequestCallScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.callPattern, builder: (_, state) => AppDataGate(child: VideoCallScreen(callId: state.pathParameters['id']!))),
    GoRoute(path: Routes.newChat, builder: (_, _) => AppDataGate(child: const NewChatScreen())),
    GoRoute(path: Routes.chatPattern, builder: (_, state) => AppDataGate(child: ChatThreadScreen(conversationId: state.pathParameters['id']!))),
    GoRoute(path: Routes.chatDetailsPattern, builder: (_, state) => AppDataGate(child: ChatDetailsScreen(conversationId: state.pathParameters['id']!))),
    GoRoute(path: Routes.chatInvitePattern, builder: (_, state) => AppDataGate(child: InviteUsersScreen(conversationId: state.pathParameters['id']!))),
    GoRoute(path: Routes.imagePattern, builder: (_, state) => AppDataGate(child: ImageViewerScreen(attachmentId: state.pathParameters['id']!))),
    GoRoute(path: Routes.estimates, builder: (_, _) => AppDataGate(child: const EstimateListScreen())),
    GoRoute(path: Routes.estimatePattern, builder: (_, state) => AppDataGate(child: EstimateDetailsScreen(estimateId: state.pathParameters['id']!))),
    GoRoute(path: Routes.newEstimatePattern, builder: (_, state) => AppDataGate(child: CreateEstimateScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.invoices, builder: (_, _) => AppDataGate(child: const InvoiceListScreen())),
    GoRoute(path: Routes.invoicePattern, builder: (_, state) => AppDataGate(child: InvoiceDetailsScreen(invoiceId: state.pathParameters['id']!))),
    GoRoute(path: Routes.payments, builder: (_, _) => AppDataGate(child: const PaymentHistoryScreen())),
    GoRoute(path: Routes.paymentPattern, builder: (_, state) => AppDataGate(child: PaymentReceiptScreen(paymentId: state.pathParameters['id']!))),
    GoRoute(path: Routes.payInvoicePattern, builder: (_, state) => AppDataGate(child: PayInvoiceScreen(invoiceId: state.pathParameters['id']!))),
    GoRoute(path: Routes.payAdvancePattern, builder: (_, state) => AppDataGate(child: PayAdvanceScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.outstanding, builder: (_, _) => AppDataGate(child: const OutstandingBalancesScreen())),
    GoRoute(path: Routes.refundPattern, builder: (_, state) => AppDataGate(child: RefundDetailsScreen(refundId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobRespondPattern, builder: (_, state) => AppDataGate(child: AssignmentResponseScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobSchedulePattern, builder: (_, state) => AppDataGate(child: ScheduleVisitScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobProgressPattern, builder: (_, state) => AppDataGate(child: JobProgressScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobInspectionPattern, builder: (_, state) => AppDataGate(child: InspectionScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobNotesPattern, builder: (_, state) => AppDataGate(child: ServiceNotesScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobImagesPattern, builder: (_, state) => AppDataGate(child: ServiceImagesScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobExpensesPattern, builder: (_, state) => AppDataGate(child: JobExpensesScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobPartsPattern, builder: (_, state) => AppDataGate(child: JobPartsScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobAddPartPattern, builder: (_, state) => AppDataGate(child: AddSparePartScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobRmaPattern, builder: (_, state) => AppDataGate(child: RmaRequestScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.jobClosurePattern, builder: (_, state) => AppDataGate(child: ClosureOrderScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.workHistory, builder: (_, _) => AppDataGate(child: const WorkHistoryScreen())),
    GoRoute(path: Routes.rmaList, builder: (_, _) => AppDataGate(child: const RmaListScreen())),
    GoRoute(path: Routes.rmaPattern, builder: (_, state) => AppDataGate(child: RmaDetailsScreen(rmaId: state.pathParameters['id']!))),
    GoRoute(path: Routes.closureReviewPattern, builder: (_, state) => AppDataGate(child: ClosureReviewScreen(ticketId: state.pathParameters['id']!))),
    GoRoute(path: Routes.expenseReview, builder: (_, _) => AppDataGate(child: const ExpenseReviewScreen())),
    GoRoute(path: Routes.escalations, builder: (_, _) => AppDataGate(child: const EscalationQueueScreen())),
    GoRoute(path: Routes.clientPattern, builder: (_, state) => AppDataGate(child: ClientDetailsScreen(orgId: state.pathParameters['id']!))),
    GoRoute(path: Routes.technicianPattern, builder: (_, state) => AppDataGate(child: TechnicianDetailsScreen(userId: state.pathParameters['id']!))),
    GoRoute(path: Routes.adminRoles, builder: (_, _) => AppDataGate(child: const RolePermissionsScreen())),
    GoRoute(path: Routes.adminOrganizations, builder: (_, _) => AppDataGate(child: const OrganizationsScreen())),
    GoRoute(path: Routes.adminCategories, builder: (_, _) => AppDataGate(child: const CategoriesScreen())),
    GoRoute(path: Routes.adminSla, builder: (_, _) => AppDataGate(child: const SlaSettingsScreen())),
    GoRoute(path: Routes.adminInventory, builder: (_, _) => AppDataGate(child: const InventoryAdminScreen())),
    GoRoute(path: Routes.adminBilling, builder: (_, _) => AppDataGate(child: const BillingSettingsScreen())),
    GoRoute(path: Routes.adminPaymentConfig, builder: (_, _) => AppDataGate(child: const PaymentConfigScreen())),
    GoRoute(path: Routes.adminWorkflow, builder: (_, _) => AppDataGate(child: const WorkflowRulesScreen())),
    GoRoute(path: Routes.adminApiConsole, builder: (_, _) => AppDataGate(child: const LocalApiConsoleScreen())),
    GoRoute(path: Routes.adminDemo, builder: (_, _) => AppDataGate(child: const DemoControlScreen())),
    GoRoute(path: Routes.audit, builder: (_, _) => AppDataGate(child: const AuditLogScreen())),
    GoRoute(path: Routes.adminUserNew, builder: (_, _) => AppDataGate(child: const UserEditorScreen())),
    GoRoute(path: Routes.adminUserPattern, builder: (_, state) => AppDataGate(child: UserEditorScreen(userId: state.pathParameters['id']))),
    GoRoute(path: Routes.adminOrganizationNew, builder: (_, _) => AppDataGate(child: const OrganizationEditorScreen())),
    GoRoute(path: Routes.adminOrganizationPattern, builder: (_, state) => AppDataGate(child: OrganizationEditorScreen(orgId: state.pathParameters['id']))),
];

class _DeniedScreen extends ConsumerWidget {
  const _DeniedScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      body: PermissionDeniedState(
        onBack: session == null ? () => context.go(Routes.login) : () => context.go(RoleRoutes.homeOf(session.activeRole)),
      ),
    );
  }
}

class _NotFoundScreen extends ConsumerWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      body: EmptyStateWidget(
        icon: Icons.travel_explore_rounded,
        title: 'Page not found',
        message: 'That link does not lead anywhere in this demo.',
        actionLabel: session == null ? 'Go to sign in' : 'Go to my home',
        onAction: () => context.go(session == null ? Routes.login : RoleRoutes.homeOf(session.activeRole)),
      ),
    );
  }
}
