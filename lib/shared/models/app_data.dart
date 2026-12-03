import '../../app/app_services.dart';
import '../../core/permissions/permission.dart';
import '../../features/assets/domain/entities/equipment_asset.dart';
import '../../features/assignments/domain/entities/assignment.dart';
import '../../features/audit_logs/domain/entities/audit_event.dart';
import '../../features/authentication/domain/entities/app_user.dart';
import '../../features/chat/domain/entities/chat_message.dart';
import '../../features/chat/domain/entities/conversation.dart';
import '../../features/clients/domain/entities/client_org.dart';
import '../../features/closure/domain/entities/closure_report.dart';
import '../../features/estimates/domain/entities/estimate.dart';
import '../../features/feedback/domain/entities/feedback.dart';
import '../../features/inventory/domain/entities/part_usage.dart';
import '../../features/inventory/domain/entities/spare_part.dart';
import '../../features/invoices/domain/entities/invoice.dart';
import '../../features/notifications/domain/entities/app_notification.dart';
import '../../features/payments/domain/entities/payment_allocation.dart';
import '../../features/payments/domain/entities/payment_transaction.dart';
import '../../features/payments/domain/entities/refund.dart';
import '../../features/payments/domain/usecases/payment_calculator.dart';
import '../../features/rma/domain/entities/rma_request.dart';
import '../../features/role_management/domain/entities/session.dart';
import '../../features/scheduling/domain/entities/visit.dart';
import '../../features/service_activity/domain/entities/evidence.dart';
import '../../features/service_activity/domain/entities/job_expense.dart';
import '../../features/service_activity/domain/entities/work_log.dart';
import '../../features/settings/domain/entities/billing_settings.dart';
import '../../features/settings/domain/entities/service_category.dart';
import '../../features/settings/domain/entities/sla_policy.dart';
import '../../features/settings/domain/entities/workflow_settings.dart';
import '../../features/tickets/domain/entities/activity_event.dart';
import '../../features/tickets/domain/entities/attachment.dart';
import '../../features/tickets/domain/entities/ticket.dart';
import '../../features/video_support/domain/entities/call_request.dart';
import '../../features/workforce/domain/entities/technician_profile.dart';
import '../enums/payment_enums.dart';
import '../enums/ticket_enums.dart';
import '../enums/user_role.dart';
import '../enums/workflow_enums.dart';

/// One immutable snapshot of everything the signed-in user's screens need,
/// fetched from the local API. Every list, count, timeline and payment total
/// in the UI is derived from this single object, so screens can never
/// disagree with each other.
///
/// Screens never mutate it: they call a use case (see `Actions`), the
/// backend changes, and a fresh snapshot is loaded.
class AppData {
  AppData({
    required this.now,
    this.viewerId,
    this.users = const [],
    this.orgs = const [],
    this.assets = const [],
    this.tickets = const [],
    this.activity = const [],
    this.attachments = const [],
    this.assignments = const [],
    this.technicians = const [],
    this.visits = const [],
    this.workLogs = const [],
    this.evidence = const [],
    this.expenses = const [],
    this.estimates = const [],
    this.invoices = const [],
    this.payments = const [],
    this.allocations = const [],
    this.refunds = const [],
    this.parts = const [],
    this.partUsages = const [],
    this.rmas = const [],
    this.closures = const [],
    this.feedback = const [],
    this.calls = const [],
    this.conversations = const [],
    this.messages = const [],
    this.notifications = const [],
    this.audit = const [],
    this.categories = const [],
    this.slaPolicies = const [],
    this.billing = const BillingSettings(),
    this.workflow = const WorkflowSettings(),
    Map<UserRole, Set<Permission>>? rolePermissions,
  }) : rolePermissions = rolePermissions ?? DefaultRolePermissions.build();

  factory AppData.empty(DateTime now) => AppData(now: now);

  /// Demo clock reading when the snapshot was loaded.
  final DateTime now;

  /// The user this snapshot was loaded for (notifications are per user).
  final String? viewerId;

  final List<AppUser> users;
  final List<ClientOrg> orgs;
  final List<EquipmentAsset> assets;
  final List<Ticket> tickets;
  final List<ActivityEvent> activity;
  final List<Attachment> attachments;
  final List<Assignment> assignments;
  final List<TechnicianProfile> technicians;
  final List<Visit> visits;
  final List<WorkLog> workLogs;
  final List<Evidence> evidence;
  final List<JobExpense> expenses;
  final List<Estimate> estimates;
  final List<Invoice> invoices;
  final List<PaymentTransaction> payments;
  final List<PaymentAllocation> allocations;
  final List<Refund> refunds;
  final List<SparePart> parts;
  final List<PartUsage> partUsages;
  final List<RmaRequest> rmas;
  final List<ClosureReport> closures;
  final List<Feedback> feedback;
  final List<CallRequest> calls;
  final List<Conversation> conversations;
  final List<ChatMessage> messages;

  /// Only the signed-in user's notifications.
  final List<AppNotification> notifications;
  final List<AuditEvent> audit;
  final List<ServiceCategory> categories;
  final List<SlaPolicy> slaPolicies;
  final BillingSettings billing;
  final WorkflowSettings workflow;
  final Map<UserRole, Set<Permission>> rolePermissions;

  // ----------------------------------------------------------------- loading

  static Future<AppData> load(AppServices s, {required Session session}) async {
    final r = await Future.wait<Object?>([
      s.users.getAll(), // 0
      s.clients.getAll(),
      s.assets.getAll(),
      s.tickets.getAll(),
      s.tickets.getActivity(),
      s.attachments.getAll(), // 5
      s.assignments.getAll(),
      s.workforce.getProfiles(),
      s.scheduling.getVisits(),
      s.serviceActivity.getWorkLogs(),
      s.serviceActivity.getEvidence(), // 10
      s.serviceActivity.getExpenses(),
      s.estimates.getAll(),
      s.invoices.getInvoices(),
      s.payments.getPayments(),
      s.payments.getAllocations(), // 15
      s.payments.getRefunds(),
      s.inventory.getParts(),
      s.inventory.getUsages(),
      s.rma.getAll(),
      s.closures.getAll(), // 20
      s.feedback.getAll(),
      s.callRequests.getAll(),
      s.chat.getConversations(),
      s.chat.getMessages(),
      s.notifications.getAll(userId: session.user.id), // 25
      s.auditLogs.getAll(),
      s.settings.getCategories(),
      s.settings.getSlaPolicies(),
      s.settings.getBilling(),
      s.settings.getWorkflow(), // 30
      s.settings.getRolePermissions(),
    ]);
    return AppData(
      now: s.clock.now(),
      viewerId: session.user.id,
      users: r[0]! as List<AppUser>,
      orgs: r[1]! as List<ClientOrg>,
      assets: r[2]! as List<EquipmentAsset>,
      tickets: r[3]! as List<Ticket>,
      activity: r[4]! as List<ActivityEvent>,
      attachments: r[5]! as List<Attachment>,
      assignments: r[6]! as List<Assignment>,
      technicians: r[7]! as List<TechnicianProfile>,
      visits: r[8]! as List<Visit>,
      workLogs: r[9]! as List<WorkLog>,
      evidence: r[10]! as List<Evidence>,
      expenses: r[11]! as List<JobExpense>,
      estimates: r[12]! as List<Estimate>,
      invoices: r[13]! as List<Invoice>,
      payments: r[14]! as List<PaymentTransaction>,
      allocations: r[15]! as List<PaymentAllocation>,
      refunds: r[16]! as List<Refund>,
      parts: r[17]! as List<SparePart>,
      partUsages: r[18]! as List<PartUsage>,
      rmas: r[19]! as List<RmaRequest>,
      closures: r[20]! as List<ClosureReport>,
      feedback: r[21]! as List<Feedback>,
      calls: r[22]! as List<CallRequest>,
      conversations: r[23]! as List<Conversation>,
      messages: r[24]! as List<ChatMessage>,
      notifications: r[25]! as List<AppNotification>,
      audit: r[26]! as List<AuditEvent>,
      categories: r[27]! as List<ServiceCategory>,
      slaPolicies: r[28]! as List<SlaPolicy>,
      billing: r[29]! as BillingSettings,
      workflow: r[30]! as WorkflowSettings,
      rolePermissions: r[31]! as Map<UserRole, Set<Permission>>,
    );
  }

  // ------------------------------------------------------------------ lookup

  late final Map<String, AppUser> _userById = {for (final u in users) u.id: u};
  late final Map<String, ClientOrg> _orgById = {for (final o in orgs) o.id: o};
  late final Map<String, EquipmentAsset> _assetById = {for (final a in assets) a.id: a};
  late final Map<String, Ticket> _ticketById = {for (final t in tickets) t.id: t};
  late final Map<String, SparePart> _partById = {for (final p in parts) p.id: p};
  late final Map<String, Invoice> _invoiceById = {for (final i in invoices) i.id: i};
  late final Map<String, ServiceCategory> _categoryById = {for (final c in categories) c.id: c};
  late final Map<String, TechnicianProfile> _profileById = {for (final p in technicians) p.userId: p};

  AppUser? user(String? id) => id == null ? null : _userById[id];
  ClientOrg? org(String? id) => id == null ? null : _orgById[id];
  EquipmentAsset? asset(String? id) => id == null ? null : _assetById[id];
  Ticket? ticket(String? id) => id == null ? null : _ticketById[id];
  SparePart? part(String? id) => id == null ? null : _partById[id];
  Invoice? invoice(String? id) => id == null ? null : _invoiceById[id];
  ServiceCategory? category(String? id) => id == null ? null : _categoryById[id];
  TechnicianProfile? profile(String? userId) => userId == null ? null : _profileById[userId];

  /// Display name, with "System" for automated events and a safe fallback.
  String userName(String? id) {
    if (id == null) return '—';
    if (id == 'system') return 'System';
    return _userById[id]?.name ?? 'Unknown user';
  }

  String orgName(String? id) => org(id)?.name ?? '—';
  String categoryName(String? id) => category(id)?.name ?? '—';

  // -------------------------------------------------------- ticket-centred

  late final Map<String, List<ActivityEvent>> _activityByTicket = _group(activity, (e) => e.ticketId);
  late final Map<String, List<Assignment>> _assignmentsByTicket = _group(assignments, (e) => e.ticketId);
  late final Map<String, List<Visit>> _visitsByTicket = _group(visits, (e) => e.ticketId);
  late final Map<String, List<WorkLog>> _logsByTicket = _group(workLogs, (e) => e.ticketId);
  late final Map<String, List<Evidence>> _evidenceByTicket = _group(evidence, (e) => e.ticketId);
  late final Map<String, List<PartUsage>> _usageByTicket = _group(partUsages, (e) => e.ticketId);
  late final Map<String, List<RmaRequest>> _rmaByTicket = _group(rmas, (e) => e.ticketId);
  late final Map<String, List<JobExpense>> _expensesByTicket = _group(expenses, (e) => e.ticketId);
  late final Map<String, List<Estimate>> _estimatesByTicket = _group(estimates, (e) => e.ticketId);
  late final Map<String, List<Attachment>> _attachmentsByTicket =
      _group(attachments.where((a) => a.ticketId != null), (e) => e.ticketId!);
  late final Map<String, List<CallRequest>> _callsByTicket = _group(calls, (e) => e.ticketId);
  late final Map<String, List<PaymentTransaction>> _paymentsByTicket = _group(payments, (e) => e.ticketId);

  static Map<String, List<T>> _group<T>(Iterable<T> items, String Function(T) key) {
    final map = <String, List<T>>{};
    for (final i in items) {
      (map[key(i)] ??= []).add(i);
    }
    return map;
  }

  /// Timeline, oldest first.
  List<ActivityEvent> timelineOf(String ticketId) =>
      List.of(_activityByTicket[ticketId] ?? const [])..sort((a, b) => a.at.compareTo(b.at));

  /// All assignments ever made on the ticket (history), oldest first.
  List<Assignment> assignmentsOf(String ticketId) =>
      List.of(_assignmentsByTicket[ticketId] ?? const [])..sort((a, b) => a.assignedAt.compareTo(b.assignedAt));

  /// The assignment currently owning the job (pending / accepted / completed), if any.
  Assignment? currentAssignment(String ticketId) {
    final list = assignmentsOf(ticketId);
    for (final a in list.reversed) {
      if (a.status.isActive || a.status == AssignmentStatus.completed) return a;
    }
    return null;
  }

  AppUser? assignedTechnician(String ticketId) => user(currentAssignment(ticketId)?.technicianId);

  /// Assignment awaiting the technician's answer.
  Assignment? pendingAssignmentFor(String ticketId, String technicianId) {
    for (final a in assignmentsOf(ticketId)) {
      if (a.technicianId == technicianId && a.status == AssignmentStatus.pending) return a;
    }
    return null;
  }

  List<Visit> visitsOf(String ticketId) =>
      List.of(_visitsByTicket[ticketId] ?? const [])..sort((a, b) => a.start.compareTo(b.start));

  /// The visit that is scheduled or in progress (not cancelled / completed).
  Visit? liveVisit(String ticketId) {
    for (final v in visitsOf(ticketId).reversed) {
      if (v.status == VisitStatus.scheduled || v.status == VisitStatus.enRoute || v.status == VisitStatus.arrived) return v;
    }
    return null;
  }

  List<WorkLog> workLogsOf(String ticketId) =>
      List.of(_logsByTicket[ticketId] ?? const [])..sort((a, b) => a.at.compareTo(b.at));
  List<Evidence> evidenceOf(String ticketId) =>
      List.of(_evidenceByTicket[ticketId] ?? const [])..sort((a, b) => a.at.compareTo(b.at));
  List<PartUsage> usagesOf(String ticketId) =>
      List.of(_usageByTicket[ticketId] ?? const [])..sort((a, b) => a.at.compareTo(b.at));
  List<RmaRequest> rmasOf(String ticketId) =>
      List.of(_rmaByTicket[ticketId] ?? const [])..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  List<JobExpense> expensesOf(String ticketId) =>
      List.of(_expensesByTicket[ticketId] ?? const [])..sort((a, b) => a.at.compareTo(b.at));
  List<Estimate> estimatesOf(String ticketId) =>
      List.of(_estimatesByTicket[ticketId] ?? const [])..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  List<Attachment> attachmentsOf(String ticketId) =>
      List.of(_attachmentsByTicket[ticketId] ?? const [])..sort((a, b) => a.at.compareTo(b.at));
  List<CallRequest> callsOf(String ticketId) =>
      List.of(_callsByTicket[ticketId] ?? const [])..sort((a, b) => a.preferredAt.compareTo(b.preferredAt));
  List<PaymentTransaction> paymentsOfTicket(String ticketId) =>
      List.of(_paymentsByTicket[ticketId] ?? const [])..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Attachments of any owner (ticket supporting images, RMA photos, message images, reports).
  List<Attachment> attachmentsFor(AttachmentOwner owner, String ownerId) =>
      attachments.where((a) => a.ownerType == owner && a.ownerId == ownerId).toList();
  Attachment? attachment(String? id) {
    if (id == null) return null;
    for (final a in attachments) {
      if (a.id == id) return a;
    }
    return null;
  }

  ClosureReport? closureOf(String ticketId) {
    for (final c in closures) {
      if (c.ticketId == ticketId) return c;
    }
    return null;
  }

  Feedback? feedbackOf(String ticketId) {
    for (final f in feedback) {
      if (f.ticketId == ticketId) return f;
    }
    return null;
  }

  Invoice? invoiceOf(String ticketId) {
    for (final i in invoices) {
      if (i.ticketId == ticketId) return i;
    }
    return null;
  }

  /// The estimate the client is being asked about (latest), if any.
  Estimate? latestEstimate(String ticketId) {
    final list = estimatesOf(ticketId);
    return list.isEmpty ? null : list.last;
  }

  TechnicianAvailability availabilityOf(String technicianId) =>
      profile(technicianId)?.availability ?? TechnicianAvailability.offDuty;

  /// Live (not closed / cancelled) tickets the technician currently holds.
  int activeJobCount(String technicianId) => tickets
      .where((t) => t.status.isActive && assignmentsOf(t.id).any((a) => a.technicianId == technicianId && a.status.isActive))
      .length;

  // --------------------------------------------------------------- payments

  late final PaymentLedger ledger = PaymentLedger(payments: payments, allocations: allocations, refunds: refunds);

  int outstanding(Invoice invoice) => ledger.outstanding(invoice);
  int paidAmount(Invoice invoice) => ledger.netPaid(invoice.id);
  PaymentStatus invoiceStatus(Invoice invoice) => ledger.statusOf(invoice);
  bool isOverdue(Invoice invoice) => outstanding(invoice) > 0 && invoice.dueAt.isBefore(now);

  /// Advance money held for a ticket that has not been applied to an invoice yet.
  int advanceCredit(String ticketId) => ledger.advanceCredit(ticketId);

  List<PaymentTransaction> paymentsForInvoice(Invoice invoice) => ledger.paymentsFor(invoice);
  List<Refund> refundsOfPayment(String paymentId) =>
      refunds.where((r) => r.paymentId == paymentId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  FinanceSummary financeSummary(Iterable<Invoice> scope) {
    var invoiced = 0, received = 0, outstandingTotal = 0, overdue = 0, overdueCount = 0, refunded = 0;
    for (final i in scope) {
      invoiced += i.totalPaise;
      received += ledger.allocatedTo(i.id);
      refunded += ledger.refundedOn(i.id);
      final o = ledger.outstanding(i);
      outstandingTotal += o;
      if (o > 0 && i.dueAt.isBefore(now)) {
        overdue += o;
        overdueCount++;
      }
    }
    return FinanceSummary(
      invoicedPaise: invoiced,
      receivedPaise: received - refunded,
      outstandingPaise: outstandingTotal,
      overduePaise: overdue,
      overdueCount: overdueCount,
      refundedPaise: refunded,
      invoiceCount: scope.length,
    );
  }

  // ---------------------------------------------------------- role scoping

  Set<Permission> permissionsOf(UserRole role) => rolePermissions[role] ?? const {};
  bool can(Session s, Permission p) => permissionsOf(s.activeRole).contains(p);

  /// Orgs the manager is responsible for.
  List<ClientOrg> orgsManagedBy(String userId) => orgs.where((o) => o.managerId == userId).toList();

  /// Technicians reporting to [leadId] (My Team / team hierarchy).
  List<AppUser> teamOf(String leadId) =>
      technicians.where((p) => p.reportsTo == leadId).map((p) => user(p.userId)).whereType<AppUser>().toList();

  List<AppUser> get technicianUsers => technicians.map((p) => user(p.userId)).whereType<AppUser>().toList();

  /// Tickets the signed-in role is allowed to see, most recently updated first.
  ///
  ///  * client      - every ticket of their organisation
  ///  * technician  - tickets assigned to them (pending, accepted or completed)
  ///  * manager     - tickets of the organisations they manage
  ///  * supervisor / admin - everything
  List<Ticket> ticketsFor(Session s) {
    final result = switch (s.activeRole) {
      UserRole.client => tickets.where((t) => t.orgId == s.user.orgId),
      UserRole.technician => tickets.where((t) => assignmentsOf(t.id).any((a) =>
          a.technicianId == s.user.id &&
          (a.status == AssignmentStatus.pending || a.status == AssignmentStatus.accepted || a.status == AssignmentStatus.completed))),
      UserRole.manager => tickets.where((t) => org(t.orgId)?.managerId == s.user.id),
      UserRole.supervisor || UserRole.admin => tickets,
    };
    return result.toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  /// May the role see data belonging to [orgId]?
  bool canSeeOrg(Session s, String orgId) => switch (s.activeRole) {
        UserRole.client => s.user.orgId == orgId,
        UserRole.manager => org(orgId)?.managerId == s.user.id,
        UserRole.technician => false,
        UserRole.supervisor || UserRole.admin => true,
      };

  List<ClientOrg> orgsFor(Session s) => orgs.where((o) => canSeeOrg(s, o.id)).toList();

  List<Invoice> invoicesFor(Session s) =>
      invoices.where((i) => canSeeOrg(s, i.orgId)).toList()..sort((a, b) => b.issuedAt.compareTo(a.issuedAt));

  List<PaymentTransaction> paymentsFor(Session s) =>
      payments.where((p) => canSeeOrg(s, p.orgId)).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Estimate> estimatesFor(Session s) =>
      estimates.where((e) => canSeeOrg(s, e.orgId)).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<EquipmentAsset> assetsFor(Session s) => assets.where((a) => canSeeOrg(s, a.orgId)).toList();

  List<JobExpense> expensesFor(Session s) {
    final list = switch (s.activeRole) {
      UserRole.technician => expenses.where((e) => e.technicianId == s.user.id),
      UserRole.client => const <JobExpense>[],
      _ => expenses.where((e) {
          final t = ticket(e.ticketId);
          return t != null && canSeeOrg(s, t.orgId);
        }),
    };
    return list.toList()..sort((a, b) => b.at.compareTo(a.at));
  }

  List<RmaRequest> rmasFor(Session s) {
    final list = switch (s.activeRole) {
      UserRole.technician => rmas.where((r) => r.requestedBy == s.user.id),
      UserRole.client => const <RmaRequest>[],
      _ => rmas.where((r) {
          final t = ticket(r.ticketId);
          return t != null && canSeeOrg(s, t.orgId);
        }),
    };
    return list.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<CallRequest> callsFor(Session s) {
    final visible = ticketsFor(s).map((t) => t.id).toSet();
    return calls.where((c) => visible.contains(c.ticketId) || c.requestedBy == s.user.id || c.hostId == s.user.id).toList()
      ..sort((a, b) => b.preferredAt.compareTo(a.preferredAt));
  }

  List<Feedback> feedbackFor(Session s) {
    final visible = ticketsFor(s).map((t) => t.id).toSet();
    return feedback.where((f) => visible.contains(f.ticketId)).toList();
  }

  List<Visit> visitsFor(Session s) {
    final visible = ticketsFor(s).map((t) => t.id).toSet();
    final list = s.activeRole == UserRole.technician
        ? visits.where((v) => v.technicianId == s.user.id)
        : visits.where((v) => visible.contains(v.ticketId));
    return list.toList()..sort((a, b) => a.start.compareTo(b.start));
  }

  // ------------------------------------------------------- work queues

  /// Closure reports waiting for a manager / supervisor decision.
  List<ClosureReport> pendingClosuresFor(Session s) {
    final visible = ticketsFor(s).map((t) => t.id).toSet();
    return closures.where((c) => c.status == ApprovalStatus.pending && visible.contains(c.ticketId)).toList()
      ..sort((a, b) => a.submittedAt.compareTo(b.submittedAt));
  }

  /// RMA requests waiting for approval.
  List<RmaRequest> pendingRmasFor(Session s) => rmasFor(s).where((r) => r.status == RmaStatus.requested).toList();

  /// Job expenses waiting for approval.
  List<JobExpense> pendingExpensesFor(Session s) => expensesFor(s).where((e) => e.status == ApprovalStatus.pending).toList();

  /// Estimates waiting for the client's decision.
  List<Estimate> pendingEstimatesFor(Session s) => estimatesFor(s).where((e) => e.status == ApprovalStatus.pending).toList();

  /// Active tickets that need attention: escalated, SLA breached or at risk (most urgent first).
  List<Ticket> alertTicketsFor(Session s) => ticketsFor(s)
      .where((t) => t.status.isActive && (t.escalated || t.slaState(now) == SlaState.breached || t.slaState(now) == SlaState.atRisk))
      .toList()
    ..sort((a, b) => a.slaDueAt.compareTo(b.slaDueAt));

  /// Jobs offered to a technician that they have not answered yet.
  List<Assignment> pendingAssignmentsFor(String technicianId) => assignments
      .where((a) => a.technicianId == technicianId && a.status == AssignmentStatus.pending && (ticket(a.ticketId)?.status.isActive ?? false))
      .toList()
    ..sort((a, b) => b.assignedAt.compareTo(a.assignedAt));

  // ------------------------------------------------------------------ chat

  List<Conversation> conversationsFor(Session s) {
    final list = conversations.where((c) => c.participantIds.contains(s.user.id)).toList();
    list.sort((a, b) {
      final x = lastMessage(a.id)?.sentAt, y = lastMessage(b.id)?.sentAt;
      if (x == null && y == null) return 0;
      if (x == null) return 1;
      if (y == null) return -1;
      return y.compareTo(x);
    });
    return list;
  }

  late final Map<String, List<ChatMessage>> _messagesByConversation = _group(messages, (m) => m.conversationId);

  List<ChatMessage> messagesOf(String conversationId) =>
      List.of(_messagesByConversation[conversationId] ?? const [])..sort((a, b) => a.sentAt.compareTo(b.sentAt));

  ChatMessage? lastMessage(String conversationId) {
    final list = _messagesByConversation[conversationId];
    if (list == null || list.isEmpty) return null;
    return list.reduce((a, b) => a.sentAt.isAfter(b.sentAt) ? a : b);
  }

  int unreadCount(String conversationId, String userId) =>
      (_messagesByConversation[conversationId] ?? const []).where((m) => m.isUnreadFor(userId)).length;

  int totalUnreadChat(Session s) => conversationsFor(s).fold(0, (sum, c) => sum + unreadCount(c.id, s.user.id));

  int get unreadNotifications => notifications.where((n) => !n.read).length;

  // ------------------------------------------------------------------ stats

  TicketStats statsOf(Iterable<Ticket> scope) => TicketStats(scope.toList(), now, this);

  /// Open tickets with nobody holding the job (the supervisor's queue).
  List<Ticket> unassignedTickets(Iterable<Ticket> scope) =>
      scope.where((t) => t.status == TicketStatus.open && currentAssignment(t.id) == null).toList()
        ..sort((a, b) => a.slaDueAt.compareTo(b.slaDueAt));

  /// Average customer rating (1-5) for a technician, or null when none.
  double? ratingOf(String technicianId) {
    final mine = feedback.where((f) => f.technicianId == technicianId).toList();
    if (mine.isEmpty) return null;
    return mine.fold<double>(0, (s, f) => s + f.average) / mine.length;
  }

  SlaPolicy? slaFor(TicketPriority p) {
    for (final s in slaPolicies) {
      if (s.priority == p) return s;
    }
    return null;
  }
}

/// Counts derived from a set of tickets (dashboards, queues, badges).
class TicketStats {
  TicketStats(this.tickets, this.now, this._data);
  final List<Ticket> tickets;
  final DateTime now;
  final AppData _data;

  int get total => tickets.length;
  int count(bool Function(Ticket) test) => tickets.where(test).length;
  int status(TicketStatus s) => count((t) => t.status == s);

  int get open => status(TicketStatus.open);
  int get active => count((t) => t.status.isActive);
  int get closed => status(TicketStatus.closed);
  int get cancelled => status(TicketStatus.cancelled);
  int get inField => count((t) => t.status.isFieldActive);
  int get waitingParts => status(TicketStatus.waitingParts);
  int get pendingClosure => status(TicketStatus.pendingClosure);
  int get escalated => count((t) => t.escalated && t.status.isActive);
  int get unassigned => _data.unassignedTickets(tickets).length;

  int sla(SlaState s) => count((t) => t.status.isActive && t.slaState(now) == s);
  int get breached => sla(SlaState.breached);
  int get atRisk => sla(SlaState.atRisk);

  Map<TicketStatus, int> get byStatus => {
        for (final s in TicketStatus.values) s: status(s),
      };
  Map<TicketPriority, int> get byPriority => {
        for (final p in TicketPriority.values) p: count((t) => t.priority == p && t.status.isActive),
      };

  /// Closed tickets resolved inside their SLA, as a 0..1 ratio (null when none closed).
  double? get slaCompliance {
    final done = tickets.where((t) => t.status == TicketStatus.closed).toList();
    if (done.isEmpty) return null;
    return done.where((t) => t.slaState(now) == SlaState.met).length / done.length;
  }
}

class FinanceSummary {
  const FinanceSummary({
    required this.invoicedPaise,
    required this.receivedPaise,
    required this.outstandingPaise,
    required this.overduePaise,
    required this.overdueCount,
    required this.refundedPaise,
    required this.invoiceCount,
  });

  final int invoicedPaise;

  /// Successful payment allocations minus refunds.
  final int receivedPaise;
  final int outstandingPaise;
  final int overduePaise;
  final int overdueCount;
  final int refundedPaise;
  final int invoiceCount;

  /// 0..1 share of invoiced money collected.
  double get collectionRate => invoicedPaise == 0 ? 0 : receivedPaise / invoicedPaise;
}
