/// Every route path in one place. Screens navigate with these helpers
/// (`context.push(Routes.ticket(id))`) - never with string literals - so a
/// path can change without touching screens.
abstract final class Routes {
  // ---- startup & authentication
  static const splash = '/splash';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const demo = '/demo';
  static const changePassword = '/change-password';
  static const denied = '/denied';

  // ---- bottom-navigation tabs (spec section 6)
  static const clientHome = '/client/home';
  static const clientTickets = '/client/tickets';
  static const clientPayments = '/client/payments';
  static const clientChat = '/client/chat';
  static const clientProfile = '/client/profile';

  static const managerOverview = '/manager/overview';
  static const managerClients = '/manager/clients';
  static const managerJobs = '/manager/jobs';
  static const managerTeam = '/manager/team';
  static const managerFinance = '/manager/finance';

  static const adminDashboard = '/admin/dashboard';
  static const adminUsers = '/admin/users';
  static const adminOperations = '/admin/operations';
  static const adminReports = '/admin/reports';
  static const adminSettings = '/admin/settings';

  static const supervisorOverview = '/supervisor/overview';
  static const supervisorQueue = '/supervisor/queue';
  static const supervisorTechnicians = '/supervisor/technicians';
  static const supervisorApprovals = '/supervisor/approvals';
  static const supervisorAlerts = '/supervisor/alerts';

  static const technicianHome = '/technician/home';
  static const technicianJobs = '/technician/jobs';
  static const technicianSchedule = '/technician/schedule';
  static const technicianParts = '/technician/parts';
  static const technicianProfile = '/technician/profile';

  // ---- shared screens (pushed above the tabs)
  static const notifications = '/notifications';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const team = '/team';

  static const newTicket = '/tickets/new';
  static String ticket(String id) => '/ticket/$id';
  static const ticketPattern = '/ticket/:id';
  static String assign(String ticketId) => '/assign/$ticketId';
  static const assignPattern = '/assign/:id';

  static const assets = '/assets';
  static String asset(String id) => '/assets/$id';
  static const assetPattern = '/assets/:id';
  static const serviceHistory = '/service-history';

  static const feedbackList = '/feedback';
  static String feedback(String ticketId) => '/feedback/$ticketId';
  static const feedbackPattern = '/feedback/:id';

  static const calls = '/calls';
  static String requestCall(String ticketId) => '/calls/request/$ticketId';
  static const requestCallPattern = '/calls/request/:id';
  static String call(String id) => '/calls/$id';
  static const callPattern = '/calls/:id';

  static const chats = '/chat';
  static const newChat = '/chat/new';
  static String chat(String id) => '/chat/$id';
  static const chatPattern = '/chat/:id';
  static String chatDetails(String id) => '/chat/$id/details';
  static const chatDetailsPattern = '/chat/:id/details';
  static String chatInvite(String id) => '/chat/$id/invite';
  static const chatInvitePattern = '/chat/:id/invite';
  static String image(String attachmentId) => '/image/$attachmentId';
  static const imagePattern = '/image/:id';

  // ---- finance
  static const estimates = '/estimates';
  static String estimate(String id) => '/estimates/$id';
  static const estimatePattern = '/estimates/:id';
  static String newEstimate(String ticketId) => '/estimates/new/$ticketId';
  static const newEstimatePattern = '/estimates/new/:id';
  static const invoices = '/invoices';
  static String invoice(String id) => '/invoices/$id';
  static const invoicePattern = '/invoices/:id';
  static const payments = '/payments';
  static String payment(String id) => '/payments/$id';
  static const paymentPattern = '/payments/:id';
  static String payInvoice(String invoiceId) => '/pay/$invoiceId';
  static const payInvoicePattern = '/pay/:id';
  static String payAdvance(String ticketId) => '/pay-advance/$ticketId';
  static const payAdvancePattern = '/pay-advance/:id';
  static const outstanding = '/outstanding';
  static String refund(String id) => '/refunds/$id';
  static const refundPattern = '/refunds/:id';

  // ---- technician job flow (the ticket id is the job id)
  static String jobRespond(String ticketId) => '/job/$ticketId/respond';
  static const jobRespondPattern = '/job/:id/respond';
  static String jobSchedule(String ticketId) => '/job/$ticketId/schedule';
  static const jobSchedulePattern = '/job/:id/schedule';
  static String jobProgress(String ticketId) => '/job/$ticketId/progress';
  static const jobProgressPattern = '/job/:id/progress';
  static String jobInspection(String ticketId) => '/job/$ticketId/inspection';
  static const jobInspectionPattern = '/job/:id/inspection';
  static String jobNotes(String ticketId) => '/job/$ticketId/notes';
  static const jobNotesPattern = '/job/:id/notes';
  static String jobImages(String ticketId) => '/job/$ticketId/images';
  static const jobImagesPattern = '/job/:id/images';
  static String jobExpenses(String ticketId) => '/job/$ticketId/expenses';
  static const jobExpensesPattern = '/job/:id/expenses';
  static String jobParts(String ticketId) => '/job/$ticketId/parts';
  static const jobPartsPattern = '/job/:id/parts';
  static String jobAddPart(String ticketId) => '/job/$ticketId/parts/add';
  static const jobAddPartPattern = '/job/:id/parts/add';
  static String jobRma(String ticketId) => '/job/$ticketId/rma';
  static const jobRmaPattern = '/job/:id/rma';
  static String jobClosure(String ticketId) => '/job/$ticketId/closure';
  static const jobClosurePattern = '/job/:id/closure';
  static const workHistory = '/work-history';

  static const rmaList = '/rma';
  static String rma(String id) => '/rma/$id';
  static const rmaPattern = '/rma/:id';

  // ---- reviews & approvals (manager / supervisor)
  static String closureReview(String ticketId) => '/closure/$ticketId';
  static const closureReviewPattern = '/closure/:id';
  static const expenseReview = '/expenses';
  static const escalations = '/escalations';
  static String client(String orgId) => '/clients/$orgId';
  static const clientPattern = '/clients/:id';
  static String technician(String userId) => '/technicians/$userId';
  static const technicianPattern = '/technicians/:id';

  // ---- administration
  static const adminUserNew = '/admin/users/new';
  static String adminUser(String id) => '/admin/users/$id';
  static const adminUserPattern = '/admin/users/:id';
  static const adminRoles = '/admin/roles';
  static const adminOrganizations = '/admin/organizations';
  static const adminOrganizationNew = '/admin/organizations/new';
  static String adminOrganization(String id) => '/admin/organizations/$id';
  static const adminOrganizationPattern = '/admin/organizations/:id';
  static const adminCategories = '/admin/categories';
  static const adminSla = '/admin/sla';
  static const adminInventory = '/admin/inventory';
  static const adminBilling = '/admin/billing';
  static const adminPaymentConfig = '/admin/payment-config';
  static const adminWorkflow = '/admin/workflow';
  static const adminApiConsole = '/admin/api-console';
  static const adminDemo = '/admin/demo';
  static const audit = '/audit';
}
