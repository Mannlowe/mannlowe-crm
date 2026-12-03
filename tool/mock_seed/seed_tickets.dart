import 'package:fimer_care/core/extensions/formatters.dart';
import 'package:fimer_care/core/utils/clock.dart';
import 'package:fimer_care/features/assignments/domain/entities/assignment.dart';
import 'package:fimer_care/features/closure/domain/entities/closure_report.dart';
import 'package:fimer_care/features/estimates/domain/entities/estimate.dart';
import 'package:fimer_care/features/inventory/domain/entities/part_usage.dart';
import 'package:fimer_care/features/invoices/domain/entities/invoice.dart';
import 'package:fimer_care/features/scheduling/domain/entities/visit.dart';
import 'package:fimer_care/features/service_activity/domain/entities/evidence.dart';
import 'package:fimer_care/features/service_activity/domain/entities/work_log.dart';
import 'package:fimer_care/features/tickets/domain/entities/ticket.dart';
import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:fimer_care/shared/enums/workflow_enums.dart';
import 'package:fimer_care/shared/models/money.dart';

import 'seed_context.dart';
import 'seed_reference.dart';

const _resolutionHours = {
  TicketPriority.critical: 12,
  TicketPriority.high: 48,
  TicketPriority.medium: 72,
  TicketPriority.low: 120,
};

const _chain = [
  TicketStatus.open,
  TicketStatus.assigned,
  TicketStatus.accepted,
  TicketStatus.scheduled,
  TicketStatus.enRoute,
  TicketStatus.onSite,
  TicketStatus.inProgress,
  TicketStatus.repairCompleted,
  TicketStatus.pendingClosure,
  TicketStatus.closed,
];

int _stepsOf(TicketStatus s) => switch (s) {
      TicketStatus.waitingParts => 6, // paused branch of "in progress"
      TicketStatus.inspection => 5, // branch of "on site"
      TicketStatus.testing => 6, // branch of "in progress"
      TicketStatus.cancelled => 0,
      _ => _chain.indexOf(s),
    };

const _rootCauses = {
  'cat-inverter': 'Degraded sensing / control component causing spurious protection trips.',
  'cat-comm': 'Communication path interrupted (logger / network configuration).',
  'cat-battery': 'BMS communication fault between battery module and controller.',
  'cat-ev': 'Worn contactor and firmware session handling fault.',
  'cat-maint': 'Routine wear – dust build-up on cooling path.',
  'cat-install': 'N/A – new installation.',
};

const _diagnosis = {
  'cat-inverter': 'Event log shows repeated protection trips; string voltages within limits, suspect control/sensing hardware.',
  'cat-comm': 'Logger heartbeat missing; router rebooted by site IT, logger firmware outdated.',
  'cat-battery': 'BMS reports intermittent CAN timeouts; cell voltages balanced.',
  'cat-ev': 'Charger fails to close contactor; RFID reader responds normally.',
  'cat-maint': 'Thermal scan shows no hotspots; filters clogged, torque on terminals within spec.',
  'cat-install': 'All strings tested; insulation resistance and Voc readings within commissioning limits.',
};

const _repair = {
  'cat-inverter': 'Replaced faulty component, reseated terminations and cleared fault history.',
  'cat-comm': 'Re-provisioned datalogger, updated firmware and verified portal data flow.',
  'cat-battery': 'Re-seated CAN harness, updated BMS firmware and recalibrated state-of-charge.',
  'cat-ev': 'Replaced contactor, updated charger firmware and ran test sessions.',
  'cat-maint': 'Cleaned filters and cooling path, re-torqued terminals and updated firmware.',
  'cat-install': 'Commissioned inverter, configured monitoring and trained site staff.',
};

// ticket idx -> [(partIdx 1-based, qty)]
const _usage = <int, List<(int, int)>>{
  1: [(1, 2)],
  2: [(18, 2)],
  4: [(12, 1)],
  5: [(19, 1)],
  6: [(3, 1)],
  7: [(14, 1)],
  8: [(5, 1)],
  11: [(12, 1)],
  12: [(18, 4)],
  13: [(7, 1)],
  14: [(13, 1)],
  16: [(4, 1)],
  17: [(8, 1)],
  19: [(13, 1)],
  20: [(3, 2)],
};

/// Closed tickets that were paused while waiting for a part.
const _waitedForParts = {4: 'BMS controller', 11: 'BMS controller unit', 12: 'cabinet air filters'};

/// Estimates: ticket idx -> list of (status, note). Later entries supersede earlier ones.
const _estimatePlan = <int, List<(ApprovalStatus, String?)>>{
  13: [(ApprovalStatus.approved, null)],
  15: [(ApprovalStatus.rejected, 'Parts cost too high – please re-quote.'), (ApprovalStatus.approved, null)],
  16: [(ApprovalStatus.approved, null)],
  17: [(ApprovalStatus.approved, null)],
  18: [(ApprovalStatus.approved, null)],
  19: [(ApprovalStatus.approved, null)],
  20: [(ApprovalStatus.approved, null)],
  21: [(ApprovalStatus.approved, null)],
  22: [(ApprovalStatus.pending, null)],
  23: [(ApprovalStatus.pending, null)],
  24: [(ApprovalStatus.pending, null)],
};

/// Lifecycle of the 30 tickets: tickets, timelines, assignments, visits,
/// service activity, spares, estimates, closures and invoices.
abstract final class SeedTickets {
  static void populate(SeedContext ctx) {
    final db = ctx.db;
    final epoch = kDemoEpoch;
    final billing = db.billing;
    int partPrice(int idx) => SeedReference.partRows[idx - 1].$7;
    String partUnit(int idx) => SeedReference.partRows[idx - 1].$4;

    var asg = 0, vis = 0, logN = 0, evd = 0, use = 0, est = 0;

    for (var i = 0; i < seedRows.length; i++) {
      final idx = i + 1;
      final r = seedRows[i];
      final id = ctx.tid(idx);
      final number = 'FC-${1000 + idx}';
      ctx.numbers[idx] = number;
      final createdAt = epoch.subtract(Duration(hours: r.hoursAgo));
      ctx.createdAt[idx] = createdAt;
      final steps = _stepsOf(r.status);
      final resMin = _resolutionHours[r.prio]! * 60;
      final waiting = r.status == TicketStatus.waitingParts;
      final cancelled = r.status == TicketStatus.cancelled;

      DateTime? closedAt;
      late final DateTime end;
      if (r.status == TicketStatus.closed) {
        closedAt = createdAt.add(Duration(minutes: resMin * (60 + 10 * (idx % 6)) ~/ 100));
        ctx.closedAt[idx] = closedAt;
        end = closedAt;
      } else if (cancelled) {
        end = createdAt.add(const Duration(hours: 4));
      } else {
        end = epoch.subtract(Duration(minutes: 20 + (idx * 13) % 70));
      }
      final spanMin = end.difference(createdAt).inMinutes;
      DateTime timeOf(int k) => steps == 0 ? createdAt : createdAt.add(Duration(minutes: spanMin * k ~/ steps));

      final clientId = ctx.clientOf(r.org);
      final assigner = ctx.assignerOf(idx);
      final tech = r.tech == 0 ? null : ctx.techId(r.tech);
      final techName = tech == null ? '' : ctx.nameOf(tech);

      final escalated = idx == 28;
      final waitingAt = timeOf(6).add(const Duration(minutes: 10));
      ctx.lastEventAt[idx] = waiting ? waitingAt : (cancelled ? end : timeOf(steps));
      // Ticket 27 was declined by its first technician (back in the open queue).
      if (idx == 27) ctx.lastEventAt[idx] = createdAt.add(const Duration(hours: 1, minutes: 25));
      final org = db.orgs.items.firstWhere((o) => o.id == ctx.orgId(r.org));
      final equipment = db.assets.items.firstWhere((a) => a.id == r.asset);
      db.tickets.add(Ticket(
        id: id,
        number: number,
        orgId: ctx.orgId(r.org),
        assetId: r.asset,
        createdBy: clientId,
        title: r.title,
        description: seedDescriptions[r.cat]!,
        categoryId: r.cat,
        priority: r.prio,
        status: r.status,
        createdAt: createdAt,
        updatedAt: ctx.lastEventAt[idx]!,
        slaDueAt: createdAt.add(Duration(minutes: resMin)),
        closedAt: closedAt,
        escalated: escalated,
        escalationReason: escalated ? 'Safety risk reported – possible battery swelling' : null,
        contactName: org.contactName,
        contactPhone: org.contactPhone,
        contactEmail: org.contactEmail,
        siteAddress: equipment.address,
      ));

      // ------------------------------------------------------------ visit
      Visit? visit;
      if (steps >= 3) {
        final DateTime start;
        if (r.status == TicketStatus.scheduled) {
          start = DateTime(epoch.year, epoch.month, epoch.day + 1, 14);
        } else {
          start = timeOf(4);
        }
        visit = Visit(
          id: ctx.idOf('vis', ++vis),
          ticketId: id,
          technicianId: tech!,
          start: start,
          end: start.add(const Duration(hours: 3)),
          status: switch (r.status) {
            TicketStatus.scheduled => VisitStatus.scheduled,
            TicketStatus.enRoute => VisitStatus.enRoute,
            TicketStatus.closed => VisitStatus.completed,
            _ => VisitStatus.arrived,
          },
          travelStartedAt: steps >= 4 ? timeOf(4) : null,
          arrivedAt: steps >= 5 ? timeOf(5) : null,
          completedAt: r.status == TicketStatus.closed ? timeOf(7) : null,
        );
        db.visits.add(visit);
      }

      // --------------------------------------------------------- timeline
      ctx.event(idx, createdAt, ActivityKind.created, clientId, 'Ticket $number created');
      for (var k = 1; k <= steps; k++) {
        final s = _chain[k];
        final at = timeOf(k);
        switch (s) {
          case TicketStatus.assigned:
            ctx.event(idx, at, ActivityKind.assignment, assigner, 'Assigned to $techName');
          case TicketStatus.accepted:
            ctx.event(idx, at, ActivityKind.assignment, tech!, '$techName accepted the assignment');
          case TicketStatus.scheduled:
            ctx.event(idx, at, ActivityKind.scheduling, assigner, 'Visit scheduled for ${visit!.start.dateTimeLabel}');
          case TicketStatus.enRoute:
            ctx.event(idx, at, ActivityKind.statusChange, tech!, '$techName started travel to site');
          case TicketStatus.onSite:
            ctx.event(idx, at, ActivityKind.statusChange, tech!, '$techName arrived on site');
          case TicketStatus.inProgress:
            ctx.event(idx, at.subtract(const Duration(minutes: 5)), ActivityKind.work, tech!, 'Inspection started');
            ctx.event(idx, at, ActivityKind.work, tech, 'Repair started');
          case TicketStatus.repairCompleted:
            ctx.event(idx, at.subtract(const Duration(minutes: 5)), ActivityKind.work, tech!, 'Testing started');
            ctx.event(idx, at, ActivityKind.work, tech, 'Repair completed');
          case TicketStatus.pendingClosure:
            ctx.event(idx, at, ActivityKind.closure, tech!, 'Closure report submitted for approval');
          case TicketStatus.closed:
            ctx.event(idx, at, ActivityKind.closure, assigner, 'Closure approved – ticket closed');
          case _:
            break;
        }
        // Paused-for-parts episode between "in progress" and "repair completed".
        if (s == TicketStatus.repairCompleted && _waitedForParts.containsKey(idx)) {
          final a = timeOf(6), b = timeOf(7);
          final gap = b.difference(a).inMinutes;
          ctx.event(idx, a.add(Duration(minutes: gap * 25 ~/ 100)), ActivityKind.work, tech!, 'Waiting for parts: ${_waitedForParts[idx]}');
          ctx.event(idx, a.add(Duration(minutes: gap * 60 ~/ 100)), ActivityKind.work, tech, 'Work resumed');
        }
      }
      if (waiting) {
        ctx.event(idx, waitingAt, ActivityKind.work, tech!, 'Waiting for parts: BMS controller (RMA requested)');
      }
      if (r.status == TicketStatus.inspection || r.status == TicketStatus.testing) {
        ctx.event(idx, ctx.lastEventAt[idx]!, ActivityKind.work, tech!,
            r.status == TicketStatus.inspection ? 'Inspection started' : 'Testing started');
      }
      if (cancelled) {
        ctx.event(idx, end, ActivityKind.statusChange, clientId, 'Ticket cancelled: issue resolved by site electrician');
      }
      if (escalated) {
        ctx.event(idx, createdAt.add(const Duration(minutes: 45)), ActivityKind.escalation, 'u-s01',
            'Escalated: safety risk reported – possible battery swelling');
      }

      // ---------------------------------------------------- assignments
      if (tech != null) {
        final assignedAt = timeOf(1);
        final acceptedAt = steps >= 2 ? timeOf(2) : null;
        void earlier(String techUser, AssignmentStatus status, String? reason, String actorMessage, ActivityKind kind) {
          final respondedAt = assignedAt.subtract(const Duration(minutes: 20));
          db.assignments.add(Assignment(
            id: ctx.idOf('asg', ++asg),
            ticketId: id,
            technicianId: techUser,
            assignedBy: assigner,
            assignedAt: assignedAt.subtract(const Duration(minutes: 50)),
            status: status,
            respondedAt: respondedAt,
            reason: reason,
          ));
          ctx.event(idx, respondedAt, kind, status == AssignmentStatus.rejected ? techUser : assigner, actorMessage);
        }

        if (idx == 25) {
          earlier('u-t05', AssignmentStatus.rejected, 'Unavailable – committed to another urgent job',
              '${ctx.nameOf('u-t05')} declined the assignment: Unavailable – committed to another urgent job', ActivityKind.assignment);
        }
        if (idx == 12) {
          earlier('u-t02', AssignmentStatus.reassigned, null, 'Reassigned from ${ctx.nameOf('u-t02')} to $techName', ActivityKind.assignment);
        }
        db.assignments.add(Assignment(
          id: ctx.idOf('asg', ++asg),
          ticketId: id,
          technicianId: tech,
          assignedBy: assigner,
          assignedAt: assignedAt,
          status: switch (r.status) {
            TicketStatus.assigned => AssignmentStatus.pending,
            TicketStatus.closed => AssignmentStatus.completed,
            _ => AssignmentStatus.accepted,
          },
          respondedAt: acceptedAt,
        ));
      }
      if (idx == 27) {
        // Declined by the first technician: the ticket is back in the open queue.
        const reason = 'Unavailable – committed to another urgent job';
        final offered = createdAt.add(const Duration(hours: 1));
        final declined = createdAt.add(const Duration(hours: 1, minutes: 25));
        db.assignments.add(Assignment(
          id: ctx.idOf('asg', ++asg),
          ticketId: id,
          technicianId: 'u-t06',
          assignedBy: assigner,
          assignedAt: offered,
          status: AssignmentStatus.rejected,
          respondedAt: declined,
          reason: reason,
        ));
        ctx.event(idx, offered, ActivityKind.assignment, assigner, 'Assigned to ${ctx.nameOf('u-t06')}');
        ctx.event(idx, declined, ActivityKind.assignment, 'u-t06', '${ctx.nameOf('u-t06')} declined the assignment: $reason');
        ctx.event(idx, declined, ActivityKind.statusChange, 'u-t06', 'Status changed to Open');
      }

      // ---------------------------------------- work logs + evidence
      if (visit != null && steps >= 5) {
        final base = visit.arrivedAt!;
        final kinds = switch (r.status) {
          TicketStatus.onSite => [WorkLogKind.inspection, WorkLogKind.note],
          TicketStatus.inProgress => [WorkLogKind.inspection, WorkLogKind.diagnosis, WorkLogKind.note],
          TicketStatus.waitingParts => [WorkLogKind.inspection, WorkLogKind.diagnosis, WorkLogKind.note],
          TicketStatus.inspection => [WorkLogKind.inspection],
          _ => [WorkLogKind.inspection, WorkLogKind.diagnosis, WorkLogKind.repair, WorkLogKind.test],
        };
        for (var k = 0; k < kinds.length; k++) {
          final kind = kinds[k];
          final text = switch (kind) {
            WorkLogKind.inspection => 'Visual inspection of enclosure, DC/AC terminations and cabling – no physical damage.',
            WorkLogKind.diagnosis => _diagnosis[r.cat]!,
            WorkLogKind.repair => _repair[r.cat]!,
            WorkLogKind.test => 'Ran 30-minute stability test under load – no alarms, output normal.',
            WorkLogKind.note => switch (r.status) {
                TicketStatus.waitingParts => 'Replacement part not in van stock – requested from warehouse (RMA raised).',
                TicketStatus.onSite => 'Site contact escorted the team to the plant room; permits checked.',
                _ => 'Customer informed of findings; continuing with the repair.',
              },
          };
          db.workLogs.add(WorkLog(
            id: ctx.idOf('log', ++logN),
            ticketId: id,
            technicianId: tech!,
            kind: kind,
            text: text,
            at: base.add(Duration(minutes: 15 * (k + 1))),
          ));
        }
        void photo(EvidencePhase phase, String caption, int minutes, int seed) => db.evidence.add(Evidence(
              id: ctx.idOf('evd', ++evd),
              ticketId: id,
              phase: phase,
              caption: caption,
              uploadedBy: tech!,
              at: base.add(Duration(minutes: minutes)),
              seed: seed,
            ));
        photo(EvidencePhase.before, 'Equipment on arrival', 5, idx);
        if (steps >= 6) photo(EvidencePhase.during, 'Fault location during diagnosis', 40, idx + 31);
        if (steps >= 7) photo(EvidencePhase.after, 'Restored – normal operation', 75, idx + 67);
      }

      // ------------------------------------------------ spare parts used
      var parts = 0;
      for (final (partIdx, qty) in _usage[idx] ?? const <(int, int)>[]) {
        final price = partPrice(partIdx);
        parts += price * qty;
        db.partUsages.add(PartUsage(
          id: ctx.idOf('use', ++use),
          ticketId: id,
          partId: SeedReference.partId(partIdx),
          quantity: qty,
          unit: partUnit(partIdx),
          unitPricePaise: price,
          addedBy: tech ?? 'u-t01',
          at: (visit?.arrivedAt ?? createdAt).add(const Duration(minutes: 50)),
          remarks: idx.isEven ? 'Replaced faulty unit; old part tagged for return.' : 'Fitted and tested.',
        ));
      }
      ctx.partsTotal[idx] = parts;

      // ---------------------------------------------------- estimates
      final plan = _estimatePlan[idx];
      if (plan != null) {
        for (var k = 0; k < plan.length; k++) {
          final (status, note) = plan[k];
          final hours = 2 + idx % 3 + k;
          final fallback = switch (idx) { 22 => 600000, 23 => 350000, 24 => 900000, _ => 600000 };
          final estimateParts = (parts == 0 ? fallback : parts) + (k == 0 && plan.length > 1 ? 400000 : 0);
          final decided = status != ApprovalStatus.pending;
          db.estimates.add(Estimate(
            id: ctx.idOf('est', ++est),
            number: 'EST-${est.toString().padLeft(4, '0')}',
            ticketId: id,
            orgId: ctx.orgId(r.org),
            charges: ChargeBreakdown.withTax(
              labourPaise: hours * billing.labourRatePerHourPaise,
              visitChargePaise: billing.visitChargePaise,
              partsPaise: estimateParts,
              taxBasisPoints: billing.gstBasisPoints,
            ),
            createdBy: assigner,
            createdAt: createdAt.add(Duration(hours: 1, minutes: 30 + k * 90)),
            status: status,
            decidedAt: decided ? createdAt.add(Duration(hours: 3 + k * 2)) : null,
            note: note,
          ));
          ctx.event(idx, createdAt.add(Duration(hours: 1, minutes: 30 + k * 90)), ActivityKind.estimate, assigner,
              'Estimate EST-${est.toString().padLeft(4, '0')} sent for approval');
          if (decided) {
            ctx.event(idx, createdAt.add(Duration(hours: 3 + k * 2)), ActivityKind.estimate, clientId,
                'Estimate EST-${est.toString().padLeft(4, '0')} ${status.name} by client');
          }
        }
      }

      // ------------------------------------------- closure + invoice
      if (steps >= 8) {
        final hours = 2 + idx % 4;
        ctx.labourHours[idx] = hours;
        final closed = r.status == TicketStatus.closed;
        db.closures.add(ClosureReport(
          ticketId: id,
          summary: 'Resolved: ${r.title}',
          rootCause: _rootCauses[r.cat]!,
          resolution: _repair[r.cat]!,
          workPerformed: 'Inspected the unit and cabling. ${_diagnosis[r.cat]} ${_repair[r.cat]}',
          remarks: 'Customer representative witnessed the test run; equipment handed back in normal operation.',
          labourHours: hours,
          completedAt: timeOf(7),
          submittedBy: tech!,
          submittedAt: timeOf(8),
          status: closed ? ApprovalStatus.approved : ApprovalStatus.pending,
          decidedBy: closed ? assigner : null,
          decidedAt: closed ? closedAt : null,
          verified: closed,
        ));
        if (closed) {
          final charges = ChargeBreakdown.withTax(
            labourPaise: hours * billing.labourRatePerHourPaise,
            visitChargePaise: billing.visitChargePaise,
            partsPaise: parts,
            discountPaise: idx == 9 ? 100000 : 0,
            taxBasisPoints: billing.gstBasisPoints,
          );
          final issued = closedAt!.add(const Duration(hours: 1));
          final invId = ctx.idOf('inv', idx);
          ctx.invoiceIds[idx] = invId;
          ctx.invoiceTotals[idx] = charges.totalPaise;
          final approvedEstimate = db.estimates.items.where((e) => e.ticketId == id && e.status == ApprovalStatus.approved);
          db.invoices.add(Invoice(
            id: invId,
            number: 'INV-2026-${idx.toString().padLeft(4, '0')}',
            ticketId: id,
            orgId: ctx.orgId(r.org),
            charges: charges,
            issuedAt: issued,
            dueAt: issued.add(Duration(days: billing.paymentTermsDays)),
            estimateId: approvedEstimate.isEmpty ? null : approvedEstimate.last.id,
          ));
          ctx.event(idx, issued, ActivityKind.invoice, 'system',
              'Invoice INV-2026-${idx.toString().padLeft(4, '0')} generated for ${charges.totalPaise.inr}');
        }
      }
    }

    _technicianAvailability(ctx);
  }

  /// A technician is "busy" while they hold an accepted job that has left
  /// the schedule (travelling, on site, working, awaiting closure).
  static void _technicianAvailability(SeedContext ctx) {
    final db = ctx.db;
    final busy = <String>{};
    for (final a in db.assignments.items.where((a) => a.status == AssignmentStatus.accepted)) {
      final t = db.tickets.items.firstWhere((t) => t.id == a.ticketId);
      if (t.status.isFieldActive || t.status == TicketStatus.pendingClosure) busy.add(a.technicianId);
    }
    for (var i = 0; i < db.technicians.items.length; i++) {
      final p = db.technicians.items[i];
      if (p.availability == TechnicianAvailability.offDuty) continue;
      db.technicians.items[i] =
          p.copyWith(availability: busy.contains(p.userId) ? TechnicianAvailability.busy : TechnicianAvailability.available);
    }
  }
}
