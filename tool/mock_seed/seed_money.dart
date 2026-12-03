import 'package:fimer_care/core/extensions/formatters.dart';
import 'package:fimer_care/features/payments/domain/entities/payment_allocation.dart';
import 'package:fimer_care/features/payments/domain/entities/payment_transaction.dart';
import 'package:fimer_care/features/payments/domain/entities/refund.dart';
import 'package:fimer_care/features/service_activity/domain/entities/job_expense.dart';
import 'package:fimer_care/shared/enums/payment_enums.dart';
import 'package:fimer_care/shared/enums/workflow_enums.dart';

import 'seed_context.dart';

const _paid = PaymentStatus.paid;
const _failed = PaymentStatus.failed;
const _pending = PaymentStatus.pending;

/// One planned payment against an invoice.
///   bps    - share of the invoice total in basis points; 0 = settle the remainder
///   fixed  - fixed paise amount (advances)
class _Pay {
  const _Pay(this.kind, this.bps, this.status, {this.fixed});
  final PaymentKind kind;
  final int bps;
  final PaymentStatus status;
  final int? fixed;
}

const _partial = PaymentKind.partial;
const _full = PaymentKind.full;
const _advance = PaymentKind.advance;

/// invoice (== ticket idx) -> payments, in time order.
const _plan = <int, List<_Pay>>{
  1: [_Pay(_partial, 5000, _paid), _Pay(_full, 0, _paid)],
  2: [_Pay(_partial, 6000, _paid), _Pay(_full, 0, _paid)],
  3: [_Pay(_full, 10000, _failed), _Pay(_full, 0, _paid)],
  4: [_Pay(_full, 10000, _failed), _Pay(_full, 0, _paid)],
  5: [_Pay(_full, 0, _paid)],
  6: [_Pay(_full, 0, _paid)],
  7: [_Pay(_partial, 4000, _paid), _Pay(_full, 0, _paid)],
  8: [_Pay(_partial, 7000, _paid), _Pay(_full, 0, _paid)],
  9: [_Pay(_partial, 6000, _paid), _Pay(_partial, 4000, _failed)],
  10: [_Pay(_advance, 0, _paid, fixed: 200000), _Pay(_partial, 3000, _paid)],
  11: [_Pay(_partial, 2500, _paid), _Pay(_partial, 7500, _failed)],
  12: [_Pay(_full, 0, _paid)],
  13: [_Pay(_full, 0, _paid)],
  14: [_Pay(_advance, 0, _paid, fixed: 300000), _Pay(_full, 0, _pending)],
  15: [_Pay(_full, 10000, _failed)],
};

/// Advances taken before an invoice exists: ticket idx -> (rupees, status).
const _advances = <int, (int, PaymentStatus)>{
  18: (10000, _paid),
  19: (3000, _paid),
  20: (5000, _paid),
  21: (2000, _pending),
  22: (1500, _failed),
  23: (4000, _paid),
  30: (2500, _paid), // cancelled ticket - refunded below
};

const _failReasons = ['Card declined (demo)', 'UPI timed out (demo)', 'Insufficient funds (demo)'];

abstract final class SeedMoney {
  static void populate(SeedContext ctx) {
    _invoicePayments(ctx);
    _advancePayments(ctx);
    _refunds(ctx);
    _expenses(ctx);
  }

  static String _ref(int n) => 'DEMO-TXN-${1000 + n}';

  static void _invoicePayments(SeedContext ctx) {
    final db = ctx.db;
    var n = 0;
    var alc = 0;
    var failIdx = 0;
    const methods = PaymentMethod.values;
    for (final e in _plan.entries) {
      final inv = db.invoices.items.firstWhere((i) => i.id == ctx.invoiceIds[e.key]);
      final ticket = db.tickets.items.firstWhere((t) => t.id == inv.ticketId);
      final total = ctx.invoiceTotals[e.key]!;
      var remaining = total;
      for (var k = 0; k < e.value.length; k++) {
        final p = e.value[k];
        var amount = p.fixed ?? (p.bps == 0 ? remaining : total * p.bps ~/ 10000);
        if (amount > remaining && p.status == _paid) amount = remaining;
        n++;
        final isAdvance = p.kind == PaymentKind.advance;
        // Advances were paid before the invoice; the rest after it was issued.
        final at = isAdvance ? inv.issuedAt.subtract(const Duration(days: 2)) : inv.issuedAt.add(Duration(days: 1 + k * 2));
        final id = ctx.idOf('pay', n);
        db.payments.add(PaymentTransaction(
          id: id,
          orgId: inv.orgId,
          ticketId: inv.ticketId,
          invoiceId: inv.id,
          amountPaise: amount,
          method: methods[n % methods.length],
          status: p.status,
          kind: p.kind,
          createdAt: at,
          reference: _ref(n),
          payerId: ticket.createdBy,
          failureReason: p.status == _failed ? _failReasons[failIdx++ % _failReasons.length] : null,
        ));
        if (p.status == _paid) {
          db.allocations.add(PaymentAllocation(
            id: ctx.idOf('alc', ++alc),
            paymentId: id,
            invoiceId: inv.id,
            amountPaise: amount,
            at: isAdvance ? inv.issuedAt : at,
          ));
          remaining -= amount;
          ctx.event(e.key, isAdvance ? inv.issuedAt : at, ActivityKind.payment, ticket.createdBy,
              '${isAdvance ? 'Advance of' : 'Payment of'} ${amount.inr} ${isAdvance ? 'applied' : 'received'} (${_ref(n)})');
        } else if (p.status == _failed) {
          ctx.event(e.key, at, ActivityKind.payment, ticket.createdBy, 'Payment attempt of ${amount.inr} failed (DEMO)');
        }
      }
    }
  }

  static void _advancePayments(SeedContext ctx) {
    final db = ctx.db;
    var n = db.payments.length;
    const methods = PaymentMethod.values;
    var failIdx = 1;
    for (final e in _advances.entries) {
      final ticket = db.tickets.items.firstWhere((t) => t.id == ctx.tid(e.key));
      final (rupees, status) = e.value;
      n++;
      final id = ctx.idOf('pay', n);
      final at = ctx.createdAt[e.key]!.add(const Duration(hours: 5));
      db.payments.add(PaymentTransaction(
        id: id,
        orgId: ticket.orgId,
        ticketId: ticket.id,
        amountPaise: rupees * 100,
        method: methods[n % methods.length],
        status: status,
        kind: PaymentKind.advance,
        createdAt: at,
        reference: _ref(n),
        payerId: ticket.createdBy,
        failureReason: status == _failed ? _failReasons[failIdx++ % _failReasons.length] : null,
      ));
      if (status == _paid) {
        ctx.event(e.key, at, ActivityKind.payment, ticket.createdBy, 'Advance of ${(rupees * 100).inr} received (${_ref(n)})');
      } else if (status == _failed) {
        ctx.event(e.key, at, ActivityKind.payment, ticket.createdBy, 'Advance attempt of ${(rupees * 100).inr} failed (DEMO)');
      }
    }
    // No allocations here: advances are held as credit until an invoice exists.
  }

  static void _refunds(SeedContext ctx) {
    final db = ctx.db;
    var n = 0;
    void refund(PaymentTransaction p, int amount, String reason, String by, {bool full = false}) {
      n++;
      final at = p.createdAt.add(const Duration(days: 2));
      db.refunds.add(Refund(
        id: ctx.idOf('rfd', n),
        paymentId: p.id,
        invoiceId: p.invoiceId,
        amountPaise: amount,
        reason: reason,
        issuedBy: by,
        createdAt: at,
        reference: 'DEMO-RFND-${1000 + n}',
      ));
      if (full) {
        final i = db.payments.items.indexWhere((x) => x.id == p.id);
        db.payments.items[i] = p.copyWith(status: PaymentStatus.refunded);
      }
      final ticketIdx = int.parse(p.ticketId.split('-').last);
      ctx.event(ticketIdx, at, ActivityKind.payment, by, 'Refund of ${amount.inr} issued against ${p.reference} (DEMO)');
    }

    PaymentTransaction payOf(int ticketIdx, {required PaymentKind kind, PaymentStatus status = _paid}) => db.payments.items
        .firstWhere((p) => p.ticketId == ctx.tid(ticketIdx) && p.kind == kind && p.status == status);

    // Invoice 12: part of the payment returned (overcharged call-out).
    final p12 = payOf(12, kind: _full);
    refund(p12, p12.amountPaise * 2000 ~/ 10000, 'Visit charge waived after review (goodwill).', ctx.managerForTicket(12));
    // Invoice 13: whole payment returned (service credited back).
    final p13 = payOf(13, kind: _full);
    refund(p13, p13.amountPaise, 'Service contract cancelled – full refund approved.', ctx.managerForTicket(13), full: true);
    // Cancelled ticket 30: the unspent advance goes back to the client.
    final p30 = payOf(30, kind: PaymentKind.advance);
    refund(p30, p30.amountPaise, 'Ticket cancelled by client – advance returned.', ctx.managerForTicket(30), full: true);
  }

  static void _expenses(SeedContext ctx) {
    final db = ctx.db;
    // ticketIdx, tech, category, rupees, note, status
    const rows = <(int, int, ExpenseCategory, int, String, ApprovalStatus)>[
      (16, 1, ExpenseCategory.travel, 850, 'Fuel – Pune site run', ApprovalStatus.pending),
      (17, 5, ExpenseCategory.travel, 1200, 'Cab to site', ApprovalStatus.pending),
      (18, 4, ExpenseCategory.tools, 2400, 'Hired insulation tester', ApprovalStatus.pending),
      (19, 6, ExpenseCategory.consumables, 650, 'Cable ties and lugs', ApprovalStatus.approved),
      (20, 2, ExpenseCategory.accommodation, 3200, 'Overnight stay near plant', ApprovalStatus.pending),
      (13, 1, ExpenseCategory.travel, 900, 'Fuel and tolls', ApprovalStatus.approved),
      (14, 7, ExpenseCategory.tools, 1800, 'Crimping tool rental', ApprovalStatus.approved),
      (8, 2, ExpenseCategory.travel, 1100, 'Taxi to site', ApprovalStatus.approved),
      (4, 4, ExpenseCategory.consumables, 450, 'Solder and heat-shrink', ApprovalStatus.approved),
      (11, 4, ExpenseCategory.travel, 700, 'Auto-rickshaw fares', ApprovalStatus.rejected),
    ];
    var n = 0;
    for (final r in rows) {
      db.expenses.add(JobExpense(
        id: ctx.idOf('exp', ++n),
        ticketId: ctx.tid(r.$1),
        technicianId: ctx.techId(r.$2),
        category: r.$3,
        amountPaise: r.$4 * 100,
        note: r.$5,
        at: ctx.lastEventAt[r.$1]!.subtract(const Duration(hours: 2)),
        status: r.$6,
        decidedBy: r.$6 == ApprovalStatus.pending ? null : ctx.managerForTicket(r.$1),
      ));
    }
  }
}
