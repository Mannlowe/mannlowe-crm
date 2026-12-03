import 'package:fimer_care/features/tickets/domain/entities/activity_event.dart';
import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:fimer_care/shared/enums/workflow_enums.dart';
import 'staging_db.dart';

/// One seeded ticket. `tech` is the 1-based technician number (0 = unassigned).
class TicketRow {
  const TicketRow(this.org, this.asset, this.title, this.cat, this.prio, this.status, this.hoursAgo, this.tech);
  final int org;
  final String asset;
  final String title;
  final String cat;
  final TicketPriority prio;
  final TicketStatus status;
  final int hoursAgo;
  final int tech;
}

const _h = TicketPriority.high;
const _m = TicketPriority.medium;
const _l = TicketPriority.low;
const _c = TicketPriority.critical;
const _closed = TicketStatus.closed;

/// The 30 demo tickets, covering every lifecycle status:
///
///   1-15 closed (invoiced)   16 pending closure   17 testing   18 waiting for parts
///   19 repair completed      20 in progress          21 on site
///   22 en route              23 scheduled            24 accepted
///   25 assigned  26 inspection  27-29 open              30 cancelled
const seedRows = <TicketRow>[
  TicketRow(1, 'a01', 'Inverter tripping on DC overvoltage', 'cat-inverter', _h, _closed, 700, 1),
  TicketRow(2, 'a04', 'Quarterly preventive maintenance', 'cat-maint', _l, _closed, 680, 2),
  TicketRow(3, 'a06', 'Datalogger offline since Monday', 'cat-comm', _m, _closed, 650, 3),
  TicketRow(4, 'a08', 'Battery not discharging after 6 PM', 'cat-battery', _h, _closed, 620, 4),
  TicketRow(5, 'a10', 'Annual inspection & thermal scan', 'cat-maint', _m, _closed, 590, 5),
  TicketRow(1, 'a02', 'Fan failure alarm on unit 2', 'cat-inverter', _m, _closed, 560, 1),
  TicketRow(6, 'a12', 'EV charger shows RFID error', 'cat-ev', _l, _closed, 530, 6),
  TicketRow(7, 'a13', 'Ground fault alarm on string 3', 'cat-inverter', _c, _closed, 500, 2),
  TicketRow(8, 'a15', 'Unexpected derating at noon', 'cat-inverter', _m, _closed, 470, 3),
  TicketRow(2, 'a05', 'Energy meter mismatch on portal', 'cat-comm', _l, _closed, 440, 5),
  TicketRow(4, 'a09', 'BMS communication lost', 'cat-battery', _h, _closed, 410, 4),
  TicketRow(3, 'a07', 'Filter cleaning & firmware update', 'cat-maint', _l, _closed, 380, 6),
  TicketRow(5, 'a11', 'Error E012 – grid undervoltage', 'cat-inverter', _h, _closed, 350, 1),
  TicketRow(7, 'a14', 'Cable overheating warning', 'cat-ev', _c, _closed, 320, 7),
  TicketRow(1, 'a03', 'Commissioning of new array extension', 'cat-install', _m, _closed, 290, 2),
  TicketRow(1, 'a01', 'Inverter not starting after sunrise', 'cat-inverter', _h, TicketStatus.pendingClosure, 40, 1),
  TicketRow(5, 'a10', 'No data on monitoring portal', 'cat-comm', _m, TicketStatus.testing, 50, 5),
  TicketRow(4, 'a08', 'State-of-charge stuck at 100%', 'cat-battery', _h, TicketStatus.waitingParts, 52, 4),
  TicketRow(6, 'a12', 'Charger contactor clicks, no charge', 'cat-ev', _h, TicketStatus.repairCompleted, 40, 6),
  TicketRow(7, 'a13', 'Thermal derating in cold-room plant', 'cat-inverter', _c, TicketStatus.inProgress, 30, 2),
  TicketRow(3, 'a06', 'String 2 below expected yield', 'cat-inverter', _m, TicketStatus.onSite, 26, 3),
  TicketRow(2, 'a04', 'Display module blank', 'cat-inverter', _m, TicketStatus.enRoute, 18, 1),
  TicketRow(1, 'a02', 'Quarterly preventive maintenance', 'cat-maint', _l, TicketStatus.scheduled, 30, 1),
  TicketRow(8, 'a15', 'AC surge protector tripped', 'cat-inverter', _h, TicketStatus.accepted, 20, 5),
  TicketRow(1, 'a03', 'Monitoring app shows wrong power', 'cat-comm', _l, TicketStatus.assigned, 12, 1),
  TicketRow(5, 'a11', 'Inverter fan noise', 'cat-inverter', _m, TicketStatus.inspection, 10, 7),
  TicketRow(6, 'a12', 'Charger offline after power cut', 'cat-ev', _h, TicketStatus.open, 9, 0),
  TicketRow(4, 'a09', 'Battery module swelling suspected', 'cat-battery', _c, TicketStatus.open, 10, 0),
  TicketRow(1, 'a01', 'Request: annual inspection', 'cat-maint', _l, TicketStatus.open, 3, 0),
  TicketRow(2, 'a05', 'Insulation resistance warning', 'cat-inverter', _h, TicketStatus.cancelled, 14, 0),
];

const seedDescriptions = {
  'cat-inverter': 'Unit is raising alarms and output is reduced or stopped. Please investigate and restore normal operation.',
  'cat-comm': 'Monitoring data is missing or incorrect on the portal / app. Please check the communication path.',
  'cat-battery': 'Battery storage is not behaving as expected. Needs diagnosis of the battery and BMS.',
  'cat-ev': 'EV charger is not completing charging sessions. Needs on-site inspection.',
  'cat-maint': 'Scheduled preventive maintenance and inspection of the installed equipment.',
  'cat-install': 'New equipment to be commissioned and handed over with documentation.',
};

/// Shared lookups while the ticket-centred seeds are being assembled.
class SeedContext {
  SeedContext(this.db);
  final StagingDb db;

  static const rowCount = 30;

  final numbers = <int, String>{};
  final createdAt = <int, DateTime>{};
  final closedAt = <int, DateTime>{};
  final lastEventAt = <int, DateTime>{};
  final partsTotal = <int, int>{};
  final labourHours = <int, int>{};
  final invoiceTotals = <int, int>{};
  final invoiceIds = <int, String>{};

  TicketRow row(int idx) => seedRows[idx - 1];

  String two(int n) => n.toString().padLeft(2, '0');
  String idOf(String prefix, int n) => '$prefix-${n.toString().padLeft(3, '0')}';
  String tid(int idx) => idOf('tkt', idx);
  String orgId(int org) => 'org-${two(org)}';

  /// Client user for an org (org-08 has no client login: its tickets are raised by its manager).
  String clientOf(int org) => org <= 7 ? 'u-c${two(org)}' : managerOfOrg(org);

  /// Operations manager responsible for an org (data scope for the manager role).
  String managerOfOrg(int org) => db.orgs.items.firstWhere((o) => o.id == orgId(org)).managerId!;

  /// Manager responsible for the org that raised ticket [idx].
  String managerForTicket(int idx) => managerOfOrg(row(idx).org);
  String techId(int n) => 'u-t${two(n)}';
  String assignerOf(int idx) => idx % 3 == 0 ? 'u-s01' : managerForTicket(idx);

  String nameOf(String id) => id == 'system' ? 'System' : db.users.items.firstWhere((u) => u.id == id).name;

  void event(int idx, DateTime at, ActivityKind kind, String actor, String message) {
    db.activity.add(ActivityEvent(
      id: db.nextId('act'),
      ticketId: tid(idx),
      actorId: actor,
      kind: kind,
      message: message,
      at: at,
    ));
  }
}
