// The app's dependency container: wires datasources -> repositories -> use cases
// once, from an [ApiClient]. Riverpod exposes it through `servicesProvider`.
import '../core/network/api_client.dart';
import '../core/network/api_unit_of_work.dart';
import '../core/utils/clock.dart';
import '../core/utils/unit_of_work.dart';
import '../features/assets/data/datasources/asset_remote_datasource.dart';
import '../features/assets/data/repositories/asset_repository_impl.dart';
import '../features/assets/domain/repositories/asset_repository.dart';
import '../features/assignments/data/datasources/assignment_remote_datasource.dart';
import '../features/assignments/data/repositories/assignment_repository_impl.dart';
import '../features/assignments/domain/repositories/assignment_repository.dart';
import '../features/assignments/domain/usecases/assign_technician.dart';
import '../features/assignments/domain/usecases/assignment_guard.dart';
import '../features/assignments/domain/usecases/respond_to_assignment.dart';
import '../features/audit_logs/data/datasources/audit_log_remote_datasource.dart';
import '../features/audit_logs/data/repositories/audit_log_repository_impl.dart';
import '../features/audit_logs/domain/repositories/audit_log_repository.dart';
import '../features/audit_logs/domain/usecases/record_audit.dart';
import '../features/authentication/data/datasources/auth_remote_datasource.dart';
import '../features/authentication/data/datasources/user_remote_datasource.dart';
import '../features/authentication/data/repositories/auth_repository_impl.dart';
import '../features/authentication/data/repositories/user_repository_impl.dart';
import '../features/authentication/domain/repositories/auth_repository.dart';
import '../features/authentication/domain/repositories/user_repository.dart';
import '../features/authentication/domain/usecases/auth_usecases.dart';
import '../features/authentication/domain/usecases/manage_users.dart';
import '../features/chat/data/datasources/chat_remote_datasource.dart';
import '../features/chat/data/repositories/chat_repository_impl.dart';
import '../features/chat/domain/repositories/chat_repository.dart';
import '../features/chat/domain/usecases/send_message.dart';
import '../features/clients/data/datasources/client_remote_datasource.dart';
import '../features/clients/data/repositories/client_repository_impl.dart';
import '../features/clients/domain/repositories/client_repository.dart';
import '../features/clients/domain/usecases/manage_organizations.dart';
import '../features/closure/data/datasources/closure_remote_datasource.dart';
import '../features/closure/data/repositories/closure_repository_impl.dart';
import '../features/closure/domain/repositories/closure_repository.dart';
import '../features/closure/domain/usecases/closure_usecases.dart';
import '../features/estimates/data/datasources/estimate_remote_datasource.dart';
import '../features/estimates/data/repositories/estimate_repository_impl.dart';
import '../features/estimates/domain/repositories/estimate_repository.dart';
import '../features/estimates/domain/usecases/estimate_usecases.dart';
import '../features/feedback/data/datasources/feedback_remote_datasource.dart';
import '../features/feedback/data/repositories/feedback_repository_impl.dart';
import '../features/feedback/domain/repositories/feedback_repository.dart';
import '../features/feedback/domain/usecases/submit_feedback.dart';
import '../features/inventory/data/datasources/inventory_remote_datasource.dart';
import '../features/inventory/data/repositories/inventory_repository_impl.dart';
import '../features/inventory/domain/repositories/inventory_repository.dart';
import '../features/inventory/domain/usecases/inventory_usecases.dart';
import '../features/invoices/data/datasources/invoice_remote_datasource.dart';
import '../features/invoices/data/repositories/invoice_repository_impl.dart';
import '../features/invoices/domain/repositories/invoice_repository.dart';
import '../features/invoices/domain/usecases/invoice_usecases.dart';
import '../features/notifications/data/datasources/notification_remote_datasource.dart';
import '../features/notifications/data/repositories/notification_repository_impl.dart';
import '../features/notifications/domain/repositories/notification_repository.dart';
import '../features/notifications/domain/usecases/notification_actions.dart';
import '../features/notifications/domain/usecases/notify_users.dart';
import '../features/notifications/domain/usecases/send_announcement.dart';
import '../features/payments/data/datasources/payment_remote_datasource.dart';
import '../features/payments/data/repositories/payment_repository_impl.dart';
import '../features/payments/domain/repositories/payment_repository.dart';
import '../features/payments/domain/usecases/payment_usecases.dart';
import '../features/rma/data/datasources/rma_remote_datasource.dart';
import '../features/rma/data/repositories/rma_repository_impl.dart';
import '../features/rma/domain/repositories/rma_repository.dart';
import '../features/rma/domain/usecases/rma_usecases.dart';
import '../features/scheduling/data/datasources/scheduling_remote_datasource.dart';
import '../features/scheduling/data/repositories/scheduling_repository_impl.dart';
import '../features/scheduling/domain/repositories/scheduling_repository.dart';
import '../features/scheduling/domain/usecases/field_progress.dart';
import '../features/scheduling/domain/usecases/schedule_visit.dart';
import '../features/service_activity/data/datasources/service_activity_remote_datasource.dart';
import '../features/service_activity/data/repositories/service_activity_repository_impl.dart';
import '../features/service_activity/domain/repositories/service_activity_repository.dart';
import '../features/service_activity/domain/usecases/service_activity_usecases.dart';
import '../features/settings/data/datasources/settings_remote_datasource.dart';
import '../features/settings/data/repositories/demo_control_repository_impl.dart';
import '../features/settings/data/repositories/settings_repository_impl.dart';
import '../features/settings/domain/repositories/demo_control_repository.dart';
import '../features/settings/domain/repositories/settings_repository.dart';
import '../features/settings/domain/usecases/manage_settings.dart';
import '../features/tickets/data/datasources/attachment_remote_datasource.dart';
import '../features/tickets/data/datasources/ticket_remote_datasource.dart';
import '../features/tickets/data/repositories/attachment_repository_impl.dart';
import '../features/tickets/data/repositories/ticket_repository_impl.dart';
import '../features/tickets/domain/repositories/attachment_repository.dart';
import '../features/tickets/domain/repositories/ticket_repository.dart';
import '../features/tickets/domain/usecases/cancel_ticket.dart';
import '../features/tickets/domain/usecases/create_ticket.dart';
import '../features/tickets/domain/usecases/escalate_ticket.dart';
import '../features/tickets/domain/usecases/log_activity.dart';
import '../features/tickets/domain/usecases/save_attachments.dart';
import '../features/tickets/domain/usecases/update_ticket_status.dart';
import '../features/video_support/data/datasources/call_request_remote_datasource.dart';
import '../features/video_support/data/repositories/call_request_repository_impl.dart';
import '../features/video_support/domain/repositories/call_request_repository.dart';
import '../features/video_support/domain/usecases/call_usecases.dart';
import '../features/workforce/data/datasources/workforce_remote_datasource.dart';
import '../features/workforce/data/repositories/workforce_repository_impl.dart';
import '../features/workforce/domain/repositories/workforce_repository.dart';

class AppServices {
  AppServices({required this.api, required this.clock})
    : uow = ApiUnitOfWork(api) {
    // Repositories
    auth = AuthRepositoryImpl(AuthRemoteDataSource(api));
    users = UserRepositoryImpl(UserRemoteDataSource(api));
    clients = ClientRepositoryImpl(ClientRemoteDataSource(api));
    assets = AssetRepositoryImpl(AssetRemoteDataSource(api));
    tickets = TicketRepositoryImpl(TicketRemoteDataSource(api));
    attachments = AttachmentRepositoryImpl(AttachmentRemoteDataSource(api));
    assignments = AssignmentRepositoryImpl(AssignmentRemoteDataSource(api));
    workforce = WorkforceRepositoryImpl(WorkforceRemoteDataSource(api));
    scheduling = SchedulingRepositoryImpl(SchedulingRemoteDataSource(api));
    serviceActivity = ServiceActivityRepositoryImpl(
      ServiceActivityRemoteDataSource(api),
    );
    estimates = EstimateRepositoryImpl(EstimateRemoteDataSource(api));
    invoices = InvoiceRepositoryImpl(InvoiceRemoteDataSource(api));
    payments = PaymentRepositoryImpl(PaymentRemoteDataSource(api));
    inventory = InventoryRepositoryImpl(InventoryRemoteDataSource(api));
    rma = RmaRepositoryImpl(RmaRemoteDataSource(api));
    closures = ClosureRepositoryImpl(ClosureRemoteDataSource(api));
    feedback = FeedbackRepositoryImpl(FeedbackRemoteDataSource(api));
    callRequests = CallRequestRepositoryImpl(CallRequestRemoteDataSource(api));
    chat = ChatRepositoryImpl(ChatRemoteDataSource(api));
    notifications = NotificationRepositoryImpl(
      NotificationRemoteDataSource(api),
    );
    auditLogs = AuditLogRepositoryImpl(AuditLogRemoteDataSource(api));
    settings = SettingsRepositoryImpl(SettingsRemoteDataSource(api));
    demo = DemoControlRepositoryImpl(api);
    // Use cases
    recordAudit = RecordAudit(auditLogs, clock);
    logActivity = LogActivity(tickets, clock);
    notifyUsers = NotifyUsers(notifications, users, clock);
    updateTicketStatus = UpdateTicketStatus(
      tickets,
      logActivity,
      recordAudit,
      clock,
    );
    saveAttachments = SaveAttachments(attachments, clock);
    checkTicketRequest = CheckTicketRequest(tickets, assets, settings, clock);
    createTicket = CreateTicket(
      tickets,
      settings,
      checkTicketRequest,
      saveAttachments,
      logActivity,
      recordAudit,
      notifyUsers,
      clock,
      uow,
    );
    escalateTicket = EscalateTicket(
      tickets,
      logActivity,
      recordAudit,
      notifyUsers,
      clock,
      uow,
    );
    cancelTicket = CancelTicket(updateTicketStatus, uow);
    assignmentGuard = AssignmentGuard(assignments);
    assignTechnician = AssignTechnician(
      tickets,
      assignments,
      users,
      scheduling,
      updateTicketStatus,
      logActivity,
      notifyUsers,
      recordAudit,
      clock,
      uow,
    );
    respondToAssignment = RespondToAssignment(
      assignments,
      tickets,
      updateTicketStatus,
      notifyUsers,
      recordAudit,
      clock,
      uow,
    );
    scheduleVisit = ScheduleVisit(
      tickets,
      assignments,
      scheduling,
      users,
      updateTicketStatus,
      logActivity,
      notifyUsers,
      clock,
      uow,
    );
    fieldProgress = FieldProgress(
      tickets,
      scheduling,
      workforce,
      assignmentGuard,
      updateTicketStatus,
      notifyUsers,
      clock,
      uow,
    );
    addWorkLog = AddWorkLog(
      serviceActivity,
      tickets,
      assignmentGuard,
      logActivity,
      clock,
      uow,
    );
    addEvidence = AddEvidence(
      serviceActivity,
      tickets,
      assignmentGuard,
      logActivity,
      clock,
      uow,
    );
    submitExpense = SubmitExpense(
      serviceActivity,
      tickets,
      assignmentGuard,
      logActivity,
      notifyUsers,
      clock,
      uow,
    );
    decideExpense = DecideExpense(
      serviceActivity,
      logActivity,
      notifyUsers,
      recordAudit,
      uow,
    );
    addPartToJob = AddPartToJob(
      inventory,
      tickets,
      settings,
      assignmentGuard,
      logActivity,
      notifyUsers,
      clock,
      uow,
    );
    adjustPart = AdjustPart(inventory, notifyUsers, recordAudit, uow);
    raiseRma = RaiseRma(
      rma,
      tickets,
      inventory,
      assignmentGuard,
      saveAttachments,
      logActivity,
      notifyUsers,
      recordAudit,
      clock,
      uow,
    );
    decideRma = DecideRma(
      rma,
      inventory,
      logActivity,
      notifyUsers,
      recordAudit,
      uow,
    );
    advanceRma = AdvanceRma(rma, logActivity, recordAudit, uow);
    createEstimate = CreateEstimate(
      estimates,
      tickets,
      settings,
      logActivity,
      notifyUsers,
      recordAudit,
      clock,
      uow,
    );
    updateEstimate = UpdateEstimate(
      estimates,
      settings,
      logActivity,
      recordAudit,
      uow,
    );
    decideEstimate = DecideEstimate(
      estimates,
      tickets,
      logActivity,
      notifyUsers,
      recordAudit,
      clock,
      uow,
    );
    allocateAdvances = AllocateAdvances(payments, clock);
    generateInvoice = GenerateInvoice(
      invoices,
      estimates,
      settings,
      inventory,
      allocateAdvances,
      logActivity,
      clock,
    );
    submitClosureReport = SubmitClosureReport(
      closures,
      tickets,
      serviceActivity,
      settings,
      assignmentGuard,
      updateTicketStatus,
      notifyUsers,
      clock,
      uow,
    );
    decideClosure = DecideClosure(
      closures,
      tickets,
      estimates,
      settings,
      assignments,
      scheduling,
      workforce,
      payments,
      updateTicketStatus,
      generateInvoice,
      notifyUsers,
      recordAudit,
      clock,
      uow,
    );
    recordPayment = RecordPayment(
      payments,
      invoices,
      logActivity,
      notifyUsers,
      recordAudit,
      clock,
      uow,
    );
    recordAdvancePayment = RecordAdvancePayment(
      payments,
      tickets,
      invoices,
      logActivity,
      notifyUsers,
      recordAudit,
      clock,
      uow,
    );
    resolvePendingPayment = ResolvePendingPayment(
      payments,
      invoices,
      logActivity,
      recordAudit,
      clock,
      uow,
    );
    refundPayment = RefundPayment(
      payments,
      logActivity,
      notifyUsers,
      recordAudit,
      clock,
      uow,
    );
    submitFeedback = SubmitFeedback(
      feedback,
      tickets,
      assignments,
      logActivity,
      notifyUsers,
      clock,
      uow,
    );
    requestCall = RequestCall(
      callRequests,
      tickets,
      logActivity,
      notifyUsers,
      clock,
      uow,
    );
    scheduleCall = ScheduleCall(callRequests, logActivity, notifyUsers, uow);
    finishCall = FinishCall(callRequests, logActivity, uow);
    sendMessage = SendMessage(chat, saveAttachments, notifyUsers, clock, uow);
    markConversationRead = MarkConversationRead(chat, uow);
    startConversation = StartConversation(chat, notifyUsers, uow);
    inviteToConversation = InviteToConversation(chat, notifyUsers, uow);
    deleteConversation = DeleteConversation(chat, uow);
    sendAnnouncement = SendAnnouncement(notifyUsers, recordAudit, uow);
    markNotificationsRead = MarkNotificationsRead(notifications, uow);
    signIn = SignIn(auth);
    requestPasswordReset = RequestPasswordReset(auth);
    changePassword = ChangePassword(auth, recordAudit);
    updateProfile = UpdateProfile(users, uow);
    manageUsers = ManageUsers(users, recordAudit, uow);
    manageOrganizations = ManageOrganizations(clients, recordAudit, uow);
    manageSettings = ManageSettings(settings, recordAudit, uow);
  }

  final ApiClient api;
  final Clock clock;
  final UnitOfWork uow;

  // ---- repositories
  late final AuthRepository auth;
  late final UserRepository users;
  late final ClientRepository clients;
  late final AssetRepository assets;
  late final TicketRepository tickets;
  late final AttachmentRepository attachments;
  late final AssignmentRepository assignments;
  late final WorkforceRepository workforce;
  late final SchedulingRepository scheduling;
  late final ServiceActivityRepository serviceActivity;
  late final EstimateRepository estimates;
  late final InvoiceRepository invoices;
  late final PaymentRepository payments;
  late final InventoryRepository inventory;
  late final RmaRepository rma;
  late final ClosureRepository closures;
  late final FeedbackRepository feedback;
  late final CallRequestRepository callRequests;
  late final ChatRepository chat;
  late final NotificationRepository notifications;
  late final AuditLogRepository auditLogs;
  late final SettingsRepository settings;
  late final DemoControlRepository demo;

  // ---- use cases
  late final RecordAudit recordAudit;
  late final LogActivity logActivity;
  late final NotifyUsers notifyUsers;
  late final UpdateTicketStatus updateTicketStatus;
  late final SaveAttachments saveAttachments;
  late final CheckTicketRequest checkTicketRequest;
  late final CreateTicket createTicket;
  late final EscalateTicket escalateTicket;
  late final CancelTicket cancelTicket;
  late final AssignmentGuard assignmentGuard;
  late final AssignTechnician assignTechnician;
  late final RespondToAssignment respondToAssignment;
  late final ScheduleVisit scheduleVisit;
  late final FieldProgress fieldProgress;
  late final AddWorkLog addWorkLog;
  late final AddEvidence addEvidence;
  late final SubmitExpense submitExpense;
  late final DecideExpense decideExpense;
  late final AddPartToJob addPartToJob;
  late final AdjustPart adjustPart;
  late final RaiseRma raiseRma;
  late final DecideRma decideRma;
  late final AdvanceRma advanceRma;
  late final CreateEstimate createEstimate;
  late final UpdateEstimate updateEstimate;
  late final DecideEstimate decideEstimate;
  late final AllocateAdvances allocateAdvances;
  late final GenerateInvoice generateInvoice;
  late final SubmitClosureReport submitClosureReport;
  late final DecideClosure decideClosure;
  late final RecordPayment recordPayment;
  late final RecordAdvancePayment recordAdvancePayment;
  late final ResolvePendingPayment resolvePendingPayment;
  late final RefundPayment refundPayment;
  late final SubmitFeedback submitFeedback;
  late final RequestCall requestCall;
  late final ScheduleCall scheduleCall;
  late final FinishCall finishCall;
  late final SendMessage sendMessage;
  late final MarkConversationRead markConversationRead;
  late final StartConversation startConversation;
  late final InviteToConversation inviteToConversation;
  late final DeleteConversation deleteConversation;
  late final MarkNotificationsRead markNotificationsRead;
  late final SendAnnouncement sendAnnouncement;
  late final SignIn signIn;
  late final RequestPasswordReset requestPasswordReset;
  late final ChangePassword changePassword;
  late final UpdateProfile updateProfile;
  late final ManageUsers manageUsers;
  late final ManageOrganizations manageOrganizations;
  late final ManageSettings manageSettings;
}
