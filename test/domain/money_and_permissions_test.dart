import 'package:fimer_care/core/extensions/formatters.dart';
import 'package:fimer_care/core/permissions/permission.dart';
import 'package:fimer_care/core/utils/validators.dart';
import 'package:fimer_care/features/invoices/domain/entities/invoice.dart';
import 'package:fimer_care/features/payments/domain/entities/payment_allocation.dart';
import 'package:fimer_care/features/payments/domain/entities/payment_transaction.dart';
import 'package:fimer_care/features/payments/domain/entities/refund.dart';
import 'package:fimer_care/features/payments/domain/usecases/payment_calculator.dart';
import 'package:fimer_care/shared/enums/payment_enums.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/models/money.dart';
import 'package:flutter_test/flutter_test.dart';

final _t0 = DateTime(2026, 12, 1);

Invoice _invoice(int total) => Invoice(
  id: 'inv',
  number: 'INV-1',
  ticketId: 't',
  orgId: 'o',
  charges: ChargeBreakdown(labourPaise: total),
  issuedAt: _t0,
  dueAt: _t0,
);

PaymentTransaction _pay(
  String id,
  int amount,
  PaymentStatus status, {
  PaymentKind kind = PaymentKind.partial,
  String? invoiceId = 'inv',
}) => PaymentTransaction(
  id: id,
  orgId: 'o',
  ticketId: 't',
  invoiceId: invoiceId,
  amountPaise: amount,
  method: PaymentMethod.upi,
  status: status,
  kind: kind,
  createdAt: _t0,
  reference: 'DEMO-TXN-$id',
  payerId: 'u',
);

PaymentAllocation _alloc(String payment, int amount) => PaymentAllocation(
  id: 'a-$payment',
  paymentId: payment,
  invoiceId: 'inv',
  amountPaise: amount,
  at: _t0,
);

Refund _refund(String payment, int amount, {String? invoiceId = 'inv'}) =>
    Refund(
      id: 'r-$payment',
      paymentId: payment,
      invoiceId: invoiceId,
      amountPaise: amount,
      reason: 'x',
      issuedBy: 'u',
      createdAt: _t0,
      reference: 'DEMO-RFND-$payment',
    );

void main() {
  group('ChargeBreakdown', () {
    test(
      'total = labour + visit + parts + tax - discount (paise, 18% GST)',
      () {
        final c = ChargeBreakdown.withTax(
          labourPaise: 450000,
          visitChargePaise: 50000,
          partsPaise: 200000,
          discountPaise: 100000,
          taxBasisPoints: 1800,
        );
        expect(c.subtotalPaise, 700000);
        expect(c.taxPaise, 108000); // 18% of (700000 - 100000)
        expect(c.totalPaise, 700000 + 108000 - 100000);
      },
    );

    test('tax rounds half up in whole paise and is never negative', () {
      expect(applyBasisPoints(1, 1800), 0);
      expect(applyBasisPoints(3, 1800), 1);
      expect(
        ChargeBreakdown.withTax(
          labourPaise: 100,
          visitChargePaise: 0,
          partsPaise: 0,
          discountPaise: 500,
          taxBasisPoints: 1800,
        ).taxPaise,
        0,
      );
    });

    test('formatting uses Indian grouping and two decimals', () {
      expect(123456789.inr, '₹12,34,567.89');
      expect(50000.inrCompact, '₹500');
      expect(parseRupeesToPaise('1,250.5'), 125050);
      expect(parseRupeesToPaise('12.345'), isNull);
    });
  });

  group('PaymentLedger: Outstanding = Invoice Total - successful allocations', () {
    test('nothing paid -> full outstanding, status pending', () {
      const ledger = PaymentLedger();
      expect(ledger.outstanding(_invoice(100000)), 100000);
      expect(ledger.statusOf(_invoice(100000)), PaymentStatus.pending);
    });

    test('partial payment lowers outstanding; status partial', () {
      final ledger = PaymentLedger(
        payments: [_pay('1', 40000, PaymentStatus.paid)],
        allocations: [_alloc('1', 40000)],
      );
      expect(ledger.outstanding(_invoice(100000)), 60000);
      expect(ledger.statusOf(_invoice(100000)), PaymentStatus.partial);
    });

    test(
      'failed and pending payments never increase the paid amount, even if allocated by mistake',
      () {
        final ledger = PaymentLedger(
          payments: [
            _pay('1', 40000, PaymentStatus.failed),
            _pay('2', 30000, PaymentStatus.pending),
          ],
          allocations: [_alloc('1', 40000), _alloc('2', 30000)],
        );
        expect(ledger.netPaid('inv'), 0);
        expect(ledger.outstanding(_invoice(100000)), 100000);
      },
    );

    test(
      'settling the balance marks the invoice paid and outstanding never goes negative',
      () {
        final ledger = PaymentLedger(
          payments: [
            _pay('1', 60000, PaymentStatus.paid),
            _pay('2', 40000, PaymentStatus.paid),
          ],
          allocations: [_alloc('1', 60000), _alloc('2', 40000)],
        );
        expect(ledger.outstanding(_invoice(100000)), 0);
        expect(ledger.statusOf(_invoice(100000)), PaymentStatus.paid);
        expect(ledger.outstanding(_invoice(90000)), 0);
      },
    );

    test(
      'refunds restore the outstanding balance and are capped by the payment',
      () {
        final payment = _pay('1', 100000, PaymentStatus.paid);
        final ledger = PaymentLedger(
          payments: [payment],
          allocations: [_alloc('1', 100000)],
          refunds: [_refund('1', 20000)],
        );
        expect(ledger.netPaid('inv'), 80000);
        expect(ledger.outstanding(_invoice(100000)), 20000);
        expect(ledger.refundable(payment), 80000);

        final full = PaymentLedger(
          payments: [_pay('1', 100000, PaymentStatus.refunded)],
          allocations: [_alloc('1', 100000)],
          refunds: [_refund('1', 100000)],
        );
        expect(full.outstanding(_invoice(100000)), 100000);
        expect(full.statusOf(_invoice(100000)), PaymentStatus.refunded);
        expect(full.refundable(_pay('1', 100000, PaymentStatus.refunded)), 0);
      },
    );

    test(
      'an advance is credit until allocated; allocating it counts toward the invoice',
      () {
        final advance = _pay(
          '1',
          300000,
          PaymentStatus.paid,
          kind: PaymentKind.advance,
          invoiceId: null,
        );
        var ledger = PaymentLedger(payments: [advance]);
        expect(ledger.advanceCredit('t'), 300000);
        ledger = PaymentLedger(
          payments: [advance],
          allocations: [_alloc('1', 200000)],
        );
        expect(ledger.unallocated(advance), 100000);
        expect(ledger.outstanding(_invoice(500000)), 300000);
        expect(ledger.totalReceived, 300000);
      },
    );

    test('payments for an invoice include advances allocated to it', () {
      final ledger = PaymentLedger(
        payments: [
          _pay(
            '1',
            1000,
            PaymentStatus.paid,
            kind: PaymentKind.advance,
            invoiceId: null,
          ),
          _pay('2', 5000, PaymentStatus.paid),
        ],
        allocations: [_alloc('1', 1000), _alloc('2', 5000)],
      );
      expect(
        ledger.paymentsFor(_invoice(6000)).map((p) => p.id),
        containsAll(['1', '2']),
      );
    });
  });

  group('role permissions', () {
    final perms = DefaultRolePermissions.build();

    test('every role has a distinct, non-empty capability set', () {
      for (final r in UserRole.values) {
        expect(perms[r], isNotEmpty, reason: r.label);
      }
      expect(perms[UserRole.client], {
        Permission.createTicket,
        Permission.approveEstimate,
        Permission.payInvoice,
      });
    });

    test(
      'only clients create tickets and pay; only technicians log service',
      () {
        for (final r in UserRole.values.where((r) => r != UserRole.client)) {
          expect(
            perms[r]!.contains(Permission.payInvoice),
            isFalse,
            reason: r.label,
          );
          expect(
            perms[r]!.contains(Permission.createTicket),
            isFalse,
            reason: r.label,
          );
        }
        for (final r in UserRole.values.where(
          (r) => r != UserRole.technician,
        )) {
          expect(
            perms[r]!.contains(Permission.logService),
            isFalse,
            reason: r.label,
          );
          expect(
            perms[r]!.contains(Permission.respondAssignment),
            isFalse,
            reason: r.label,
          );
        }
      },
    );

    test('admin configures the system; managers and supervisors cannot', () {
      expect(
        perms[UserRole.admin]!,
        containsAll([
          Permission.manageUsers,
          Permission.manageRoles,
          Permission.configureSettings,
          Permission.viewAuditLogs,
        ]),
      );
      for (final r in [
        UserRole.manager,
        UserRole.supervisor,
        UserRole.technician,
        UserRole.client,
      ]) {
        expect(perms[r]!.contains(Permission.manageUsers), isFalse);
        expect(perms[r]!.contains(Permission.configureSettings), isFalse);
      }
    });

    test(
      'approvals: RMA by supervisor/admin, closure by manager/supervisor, never by the technician',
      () {
        expect(
          perms[UserRole.supervisor]!.contains(Permission.approveRma),
          isTrue,
        );
        expect(perms[UserRole.admin]!.contains(Permission.approveRma), isTrue);
        expect(
          perms[UserRole.manager]!.contains(Permission.approveClosure),
          isTrue,
        );
        expect(
          perms[UserRole.technician]!.contains(Permission.approveClosure),
          isFalse,
        );
      },
    );
  });
}
