// Regenerates assets/mock/*.json deterministically.
//
//   dart run tool/generate_mock_json.dart
//
// The JSON files are the seed "database" served by the in-app local API
// server. Output is stable: no randomness, dates anchored at kDemoEpoch.
import 'dart:convert';
import 'dart:io';

import 'package:fimer_care/core/utils/json_helpers.dart';
import 'package:fimer_care/features/assets/data/models/equipment_asset_json.dart';
import 'package:fimer_care/features/assignments/data/models/assignment_json.dart';
import 'package:fimer_care/features/audit_logs/data/models/audit_event_json.dart';
import 'package:fimer_care/features/authentication/data/models/app_user_json.dart';
import 'package:fimer_care/features/chat/data/models/chat_json.dart';
import 'package:fimer_care/features/clients/data/models/client_org_json.dart';
import 'package:fimer_care/features/closure/data/models/closure_report_json.dart';
import 'package:fimer_care/features/estimates/data/models/estimate_json.dart';
import 'package:fimer_care/features/feedback/data/models/feedback_json.dart';
import 'package:fimer_care/features/inventory/data/models/inventory_json.dart';
import 'package:fimer_care/features/invoices/data/models/invoice_json.dart';
import 'package:fimer_care/features/notifications/data/models/app_notification_json.dart';
import 'package:fimer_care/features/payments/data/models/payment_transaction_json.dart';
import 'package:fimer_care/features/rma/data/models/rma_request_json.dart';
import 'package:fimer_care/features/scheduling/data/models/visit_json.dart';
import 'package:fimer_care/features/service_activity/data/models/service_activity_json.dart';
import 'package:fimer_care/features/settings/data/models/settings_json.dart';
import 'package:fimer_care/features/tickets/data/models/activity_event_json.dart';
import 'package:fimer_care/features/tickets/data/models/attachment_json.dart';
import 'package:fimer_care/features/tickets/data/models/ticket_json.dart';
import 'package:fimer_care/features/video_support/data/models/call_request_json.dart';
import 'package:fimer_care/features/workforce/data/models/technician_profile_json.dart';
import 'package:fimer_care/shared/fixtures/mock_collections.dart';

import 'mock_seed/seed_context.dart';
import 'mock_seed/seed_engagement.dart';
import 'mock_seed/seed_money.dart';
import 'mock_seed/seed_reference.dart';
import 'mock_seed/seed_tickets.dart';
import 'mock_seed/staging_db.dart';

const _encoder = JsonEncoder.withIndent('  ');

/// Builds the whole staging database (shared with the seed-integrity test).
StagingDb buildSeed() {
  final db = StagingDb();
  SeedReference.populate(db);
  final ctx = SeedContext(db);
  SeedTickets.populate(ctx);
  SeedMoney.populate(ctx);
  SeedEngagement.populate(ctx);
  return db;
}

/// Collection name -> encoded rows.
Map<String, List<Json>> encodeSeed(StagingDb db) => {
      'users': [for (final e in db.users.items) AppUserJson.encode(e)],
      'organizations': [for (final e in db.orgs.items) ClientOrgJson.encode(e)],
      'equipment': [for (final e in db.assets.items) EquipmentAssetJson.encode(e)],
      'tickets': [for (final e in db.tickets.items) TicketJson.encode(e)],
      'activity': [for (final e in db.activity.items) ActivityEventJson.encode(e)],
      'attachments': [for (final e in db.attachments.items) AttachmentJson.encode(e)],
      'assignments': [for (final e in db.assignments.items) AssignmentJson.encode(e)],
      'technicians': [for (final e in db.technicians.items) TechnicianProfileJson.encode(e)],
      'visits': [for (final e in db.visits.items) VisitJson.encode(e)],
      'work-logs': [for (final e in db.workLogs.items) WorkLogJson.encode(e)],
      'evidence': [for (final e in db.evidence.items) EvidenceJson.encode(e)],
      'expenses': [for (final e in db.expenses.items) JobExpenseJson.encode(e)],
      'estimates': [for (final e in db.estimates.items) EstimateJson.encode(e)],
      'invoices': [for (final e in db.invoices.items) InvoiceJson.encode(e)],
      'payments': [for (final e in db.payments.items) PaymentTransactionJson.encode(e)],
      'payment-allocations': [for (final e in db.allocations.items) PaymentAllocationJson.encode(e)],
      'refunds': [for (final e in db.refunds.items) RefundJson.encode(e)],
      'parts': [for (final e in db.parts.items) SparePartJson.encode(e)],
      'part-usages': [for (final e in db.partUsages.items) PartUsageJson.encode(e)],
      'rma': [for (final e in db.rmas.items) RmaRequestJson.encode(e)],
      'closures': [for (final e in db.closures.items) ClosureReportJson.encode(e)],
      'feedback': [for (final e in db.feedback.items) FeedbackJson.encode(e)],
      'call-requests': [for (final e in db.callRequests.items) CallRequestJson.encode(e)],
      'conversations': [for (final e in db.conversations.items) ConversationJson.encode(e)],
      'messages': [for (final e in db.messages.items) ChatMessageJson.encode(e)],
      'notifications': [for (final e in db.notifications.items) AppNotificationJson.encode(e)],
      'audit-logs': [for (final e in db.audit.items) AuditEventJson.encode(e)],
      'categories': [for (final e in db.categories.items) ServiceCategoryJson.encode(e)],
      'sla-policies': [for (final e in db.slaPolicies.items) SlaPolicyJson.encode(e)],
    };

Json encodeSettings(StagingDb db) => {
      'billing': BillingSettingsJson.encode(db.billing),
      'role-permissions': RolePermissionsJson.encode(db.rolePermissions),
      'workflow': WorkflowSettingsJson.encode(db.workflow),
    };

void main() {
  final db = buildSeed();
  final data = encodeSeed(db);

  // Every registered collection must have data, and vice versa.
  final registered = {for (final c in mockCollections) c.name};
  final missing = registered.difference(data.keys.toSet());
  final extra = data.keys.toSet().difference(registered);
  if (missing.isNotEmpty || extra.isNotEmpty) {
    stderr.writeln('Seed/registry mismatch. missing=$missing extra=$extra');
    exit(1);
  }
  final settings = encodeSettings(db);
  if (!settingsDocuments.every(settings.containsKey)) {
    stderr.writeln('settings.json is missing a registered settings document');
    exit(1);
  }

  Directory('assets/mock').createSync(recursive: true);
  for (final e in data.entries) {
    File('assets/mock/${e.key}.json').writeAsStringSync('${_encoder.convert(e.value)}\n');
  }
  File('assets/mock/settings.json').writeAsStringSync('${_encoder.convert(settings)}\n');
  File('assets/mock/credentials.json').writeAsStringSync('${_encoder.convert({
        'defaultPassword': StagingDb.demoPassword,
        'note': 'DEMO ONLY. Every seeded account shares this password until it is changed in the app.',
      })}\n');

  stdout.writeln('Wrote ${data.length} collections + settings + credentials to assets/mock/');
  for (final e in data.entries) {
    stdout.writeln('  ${e.key.padRight(20)} ${e.value.length}');
  }
}
