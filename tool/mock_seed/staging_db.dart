import 'package:fimer_care/core/permissions/permission.dart';
import 'package:fimer_care/core/utils/clock.dart';
import 'package:fimer_care/features/assets/domain/entities/equipment_asset.dart';
import 'package:fimer_care/features/assignments/domain/entities/assignment.dart';
import 'package:fimer_care/features/audit_logs/domain/entities/audit_event.dart';
import 'package:fimer_care/features/authentication/domain/entities/app_user.dart';
import 'package:fimer_care/features/chat/domain/entities/chat_message.dart';
import 'package:fimer_care/features/chat/domain/entities/conversation.dart';
import 'package:fimer_care/features/clients/domain/entities/client_org.dart';
import 'package:fimer_care/features/closure/domain/entities/closure_report.dart';
import 'package:fimer_care/features/inventory/domain/entities/part_usage.dart';
import 'package:fimer_care/features/inventory/domain/entities/spare_part.dart';
import 'package:fimer_care/features/estimates/domain/entities/estimate.dart';
import 'package:fimer_care/features/feedback/domain/entities/feedback.dart';
import 'package:fimer_care/features/invoices/domain/entities/invoice.dart';
import 'package:fimer_care/features/notifications/domain/entities/app_notification.dart';
import 'package:fimer_care/features/payments/domain/entities/payment_allocation.dart';
import 'package:fimer_care/features/payments/domain/entities/payment_transaction.dart';
import 'package:fimer_care/features/payments/domain/entities/refund.dart';
import 'package:fimer_care/features/rma/domain/entities/rma_request.dart';
import 'package:fimer_care/features/scheduling/domain/entities/visit.dart';
import 'package:fimer_care/features/service_activity/domain/entities/evidence.dart';
import 'package:fimer_care/features/service_activity/domain/entities/job_expense.dart';
import 'package:fimer_care/features/service_activity/domain/entities/work_log.dart';
import 'package:fimer_care/features/settings/domain/entities/billing_settings.dart';
import 'package:fimer_care/features/settings/domain/entities/service_category.dart';
import 'package:fimer_care/features/settings/domain/entities/sla_policy.dart';
import 'package:fimer_care/features/settings/domain/entities/workflow_settings.dart';
import 'package:fimer_care/features/tickets/domain/entities/activity_event.dart';
import 'package:fimer_care/features/tickets/domain/entities/attachment.dart';
import 'package:fimer_care/features/tickets/domain/entities/ticket.dart';
import 'package:fimer_care/features/video_support/domain/entities/call_request.dart';
import 'package:fimer_care/features/workforce/domain/entities/technician_profile.dart';
import 'package:fimer_care/shared/enums/user_role.dart';

/// Typed staging table used only by the seed generator.
class StagingTable<T> {
  final List<T> items = [];
  void seed(Iterable<T> more) => items.addAll(more);
  void add(T item) => items.add(item);
  int get length => items.length;
}

/// Entities are assembled here, then dumped to `assets/mock/*.json` by
/// `tool/generate_mock_json.dart`. The app never sees this class: at runtime
/// the data is served by the local API server from those JSON files.
class StagingDb {
  /// Seed data is anchored at [kDemoEpoch] so output is byte-for-byte stable.
  DateTime now() => kDemoEpoch;

  final users = StagingTable<AppUser>();
  final orgs = StagingTable<ClientOrg>();
  final assets = StagingTable<EquipmentAsset>();
  final tickets = StagingTable<Ticket>();
  final activity = StagingTable<ActivityEvent>();
  final attachments = StagingTable<Attachment>();
  final assignments = StagingTable<Assignment>();
  final technicians = StagingTable<TechnicianProfile>();
  final visits = StagingTable<Visit>();
  final workLogs = StagingTable<WorkLog>();
  final evidence = StagingTable<Evidence>();
  final expenses = StagingTable<JobExpense>();
  final estimates = StagingTable<Estimate>();
  final invoices = StagingTable<Invoice>();
  final payments = StagingTable<PaymentTransaction>();
  final allocations = StagingTable<PaymentAllocation>();
  final refunds = StagingTable<Refund>();
  final parts = StagingTable<SparePart>();
  final partUsages = StagingTable<PartUsage>();
  final rmas = StagingTable<RmaRequest>();
  final feedback = StagingTable<Feedback>();
  final callRequests = StagingTable<CallRequest>();
  final closures = StagingTable<ClosureReport>();
  final conversations = StagingTable<Conversation>();
  final messages = StagingTable<ChatMessage>();
  final notifications = StagingTable<AppNotification>();
  final audit = StagingTable<AuditEvent>();
  final categories = StagingTable<ServiceCategory>();
  final slaPolicies = StagingTable<SlaPolicy>();

  BillingSettings billing = const BillingSettings();
  WorkflowSettings workflow = const WorkflowSettings();

  /// Demo-only password shared by every seeded account (see credentials.json).
  static const demoPassword = 'Demo@123';
  Map<UserRole, Set<Permission>> rolePermissions = DefaultRolePermissions.build();

  final Map<String, int> _counters = {};

  /// Deterministic ids: `tkt-031`, `act-212`, ...
  String nextId(String prefix) {
    final n = (_counters[prefix] ?? 0) + 1;
    _counters[prefix] = n;
    return '$prefix-${n.toString().padLeft(3, '0')}';
  }

  void primeCounter(String prefix, int value) => _counters[prefix] = value;
}
