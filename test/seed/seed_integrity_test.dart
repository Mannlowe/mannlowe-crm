import 'dart:convert';
import 'dart:io';

import 'package:fimer_care/features/payments/domain/usecases/payment_calculator.dart';
import 'package:fimer_care/shared/enums/payment_enums.dart';
import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:fimer_care/shared/fixtures/mock_collections.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/generate_mock_json.dart' as gen;
import '../support/test_backend.dart';

typedef Rows = List<Map<String, dynamic>>;

Rows _load(String name) => [
  for (final r
      in jsonDecode(File('assets/mock/$name.json').readAsStringSync()) as List)
    Map<String, dynamic>.from(r as Map),
];

void main() {
  late Map<String, Rows> db;
  setUpAll(() => db = {for (final c in mockCollections) c.name: _load(c.name)});

  Set<String> ids(String collection, {String field = 'id'}) => {
    for (final r in db[collection]!) r[field] as String,
  };

  group('seed volumes (spec §mock data)', () {
    test('meets or exceeds the required record counts', () {
      const minimums = {
        'users': 20,
        'organizations': 8,
        'equipment': 15,
        'tickets': 30,
        'assignments': 20,
        'visits': 15,
        'work-logs': 60,
        'invoices': 15,
        'payments': 25,
        'parts': 20,
        'rma': 8,
        'conversations': 12,
        'notifications': 40,
      };
      minimums.forEach(
        (name, min) =>
            expect(db[name]!.length, greaterThanOrEqualTo(min), reason: name),
      );
    });

    test('covers every ticket status, role and payment status', () {
      final statuses = {for (final t in db['tickets']!) t['status']};
      expect(statuses, containsAll(TicketStatus.values.map((s) => s.name)));
      final payments = {for (final p in db['payments']!) p['status']};
      expect(payments, containsAll(['paid', 'pending', 'failed', 'refunded']));
      final roles = {for (final u in db['users']!) ...(u['roles'] as List)};
      expect(
        roles,
        containsAll(['client', 'manager', 'admin', 'supervisor', 'technician']),
      );
    });
  });

  group('referential integrity', () {
    void expectRefs(
      String collection,
      String field,
      String target, {
      String targetField = 'id',
      bool nullable = false,
    }) {
      final valid = ids(target, field: targetField);
      for (final r in db[collection]!) {
        final v = r[field];
        if (v == null && nullable) continue;
        expect(
          valid,
          contains(v),
          reason: '$collection.$field -> $target ($v)',
        );
      }
    }

    test('every foreign key resolves', () {
      expectRefs('tickets', 'orgId', 'organizations');
      expectRefs('tickets', 'assetId', 'equipment');
      expectRefs('tickets', 'createdBy', 'users');
      expectRefs('tickets', 'categoryId', 'categories');
      expectRefs('equipment', 'orgId', 'organizations');
      expectRefs('organizations', 'managerId', 'users', nullable: true);
      expectRefs('users', 'orgId', 'organizations', nullable: true);
      expectRefs('technicians', 'userId', 'users');
      expectRefs('technicians', 'reportsTo', 'users');
      for (final c in [
        'activity',
        'assignments',
        'visits',
        'work-logs',
        'evidence',
        'expenses',
        'estimates',
        'invoices',
        'payments',
        'part-usages',
        'rma',
        'closures',
        'feedback',
        'call-requests',
      ]) {
        expectRefs(c, 'ticketId', 'tickets');
      }
      expectRefs('attachments', 'ticketId', 'tickets', nullable: true);
      expectRefs('assignments', 'technicianId', 'users');
      expectRefs('assignments', 'assignedBy', 'users');
      expectRefs('visits', 'technicianId', 'users');
      expectRefs('part-usages', 'partId', 'parts');
      expectRefs('rma', 'partId', 'parts');
      expectRefs('rma', 'assetId', 'equipment');
      expectRefs('invoices', 'orgId', 'organizations');
      expectRefs('payments', 'invoiceId', 'invoices', nullable: true);
      expectRefs('payment-allocations', 'paymentId', 'payments');
      expectRefs('payment-allocations', 'invoiceId', 'invoices');
      expectRefs('refunds', 'paymentId', 'payments');
      expectRefs('refunds', 'invoiceId', 'invoices', nullable: true);
      expectRefs('messages', 'conversationId', 'conversations');
      expectRefs('notifications', 'userId', 'users');
      for (final c in db['conversations']!) {
        for (final p in c['participantIds'] as List) {
          expect(ids('users'), contains(p));
        }
      }
      for (final a in db['activity']!) {
        if (a['actorId'] != 'system') {
          expect(ids('users'), contains(a['actorId']));
        }
      }
    });

    test('ids are unique in every collection', () {
      for (final c in mockCollections) {
        final all = [for (final r in db[c.name]!) r[c.idField]];
        expect(all.toSet().length, all.length, reason: c.name);
      }
    });

    test(
      'human numbers are unique (tickets, invoices, RMA, estimates, DEMO refs)',
      () {
        for (final (c, f) in [
          ('tickets', 'number'),
          ('invoices', 'number'),
          ('rma', 'number'),
          ('estimates', 'number'),
          ('payments', 'reference'),
          ('refunds', 'reference'),
          ('call-requests', 'meetingId'),
        ]) {
          final all = [for (final r in db[c]!) r[f]];
          expect(all.toSet().length, all.length, reason: '$c.$f');
        }
      },
    );
  });

  group('financial integrity (integer paise)', () {
    test(
      'invoice total = labour + visit + parts + tax - discount, in whole paise',
      () {
        for (final inv in db['invoices']!) {
          final c = inv['charges'] as Map;
          final sum =
              (c['labourPaise'] as int) +
              (c['visitChargePaise'] as int) +
              (c['partsPaise'] as int) +
              (c['additionalPaise'] as int? ?? 0) +
              (c['taxPaise'] as int) -
              (c['discountPaise'] as int);
          expect(sum, greaterThan(0));
          for (final v in c.values) {
            expect(
              v,
              isA<int>(),
              reason: 'money must be integer paise (${inv['number']})',
            );
          }
        }
      },
    );

    test(
      'allocations never exceed an invoice or a payment; refunds never exceed a payment',
      () {
        final invoices = {for (final i in db['invoices']!) i['id']: i};
        final payments = {for (final p in db['payments']!) p['id']: p};
        final allocatedToInvoice = <Object?, int>{};
        final allocatedFromPayment = <Object?, int>{};
        for (final a in db['payment-allocations']!) {
          final pay = payments[a['paymentId']]!;
          expect(
            ['paid', 'refunded'],
            contains(pay['status']),
            reason: 'only successful payments are allocated',
          );
          allocatedToInvoice[a['invoiceId']] =
              (allocatedToInvoice[a['invoiceId']] ?? 0) +
              (a['amountPaise'] as int);
          allocatedFromPayment[a['paymentId']] =
              (allocatedFromPayment[a['paymentId']] ?? 0) +
              (a['amountPaise'] as int);
        }
        allocatedToInvoice.forEach((id, sum) {
          final c = invoices[id]!['charges'] as Map;
          final total =
              (c['labourPaise'] as int) +
              (c['visitChargePaise'] as int) +
              (c['partsPaise'] as int) +
              (c['taxPaise'] as int) -
              (c['discountPaise'] as int);
          expect(sum, lessThanOrEqualTo(total), reason: 'over-allocated $id');
        });
        allocatedFromPayment.forEach(
          (id, sum) => expect(
            sum,
            lessThanOrEqualTo(payments[id]!['amountPaise'] as int),
            reason: 'over-allocated $id',
          ),
        );
        final refunded = <Object?, int>{};
        for (final r in db['refunds']!) {
          refunded[r['paymentId']] =
              (refunded[r['paymentId']] ?? 0) + (r['amountPaise'] as int);
        }
        refunded.forEach(
          (id, sum) => expect(
            sum,
            lessThanOrEqualTo(payments[id]!['amountPaise'] as int),
          ),
        );
      },
    );

    test('failed and pending payments never carry an allocation', () {
      final payments = {for (final p in db['payments']!) p['id']: p};
      for (final a in db['payment-allocations']!) {
        expect(
          payments[a['paymentId']]!['status'],
          isNot(anyOf('failed', 'pending')),
        );
      }
    });

    test('a fully refunded payment is marked refunded', () {
      for (final p in db['payments']!.where((p) => p['status'] == 'refunded')) {
        final back = db['refunds']!
            .where((r) => r['paymentId'] == p['id'])
            .fold<int>(0, (s, r) => s + (r['amountPaise'] as int));
        expect(back, p['amountPaise']);
      }
    });
  });

  group('lifecycle consistency', () {
    test(
      'closed tickets have an approved closure, a completed assignment and an invoice',
      () {
        for (final t in db['tickets']!.where((t) => t['status'] == 'closed')) {
          expect(
            db['closures']!.any(
              (c) => c['ticketId'] == t['id'] && c['status'] == 'approved',
            ),
            isTrue,
            reason: '${t['number']} closure',
          );
          expect(
            db['assignments']!.any(
              (a) => a['ticketId'] == t['id'] && a['status'] == 'completed',
            ),
            isTrue,
            reason: '${t['number']} assignment',
          );
          expect(
            db['invoices']!.any((i) => i['ticketId'] == t['id']),
            isTrue,
            reason: '${t['number']} invoice',
          );
          expect(t['closedAt'], isNotNull);
        }
      },
    );

    test(
      'tickets are only scheduled / worked after an assignment was accepted',
      () {
        for (final t in db['tickets']!) {
          final status = TicketStatus.values.byName(t['status'] as String);
          if (status.index >= TicketStatus.accepted.index &&
              status.index <= TicketStatus.closed.index) {
            expect(
              db['assignments']!.any(
                (a) =>
                    a['ticketId'] == t['id'] &&
                    ['accepted', 'completed'].contains(a['status']),
              ),
              isTrue,
              reason: t['number'] as String,
            );
          }
          if (status == TicketStatus.open) {
            expect(
              db['assignments']!.any(
                (a) =>
                    a['ticketId'] == t['id'] &&
                    ['pending', 'accepted'].contains(a['status']),
              ),
              isFalse,
              reason: '${t['number']} open but assigned',
            );
          }
        }
      },
    );

    test('every rejected assignment carries a reason', () {
      for (final a in db['assignments']!.where(
        (a) => a['status'] == 'rejected',
      )) {
        expect((a['reason'] as String?)?.trim(), isNotEmpty);
      }
    });

    test(
      'every ticket has a creation event and timelines are chronological per ticket',
      () {
        for (final t in db['tickets']!) {
          final events = db['activity']!
              .where((a) => a['ticketId'] == t['id'])
              .toList();
          expect(
            events.any((e) => e['kind'] == 'created'),
            isTrue,
            reason: t['number'] as String,
          );
          final created = DateTime.parse(t['createdAt'] as String);
          for (final e in events) {
            expect(
              DateTime.parse(e['at'] as String).isBefore(created),
              isFalse,
              reason: 'event before creation on ${t['number']}',
            );
          }
        }
      },
    );

    test('ticket updatedAt matches the latest timeline event', () {
      for (final t in db['tickets']!) {
        final latest = db['activity']!
            .where(
              (a) =>
                  a['ticketId'] == t['id'] &&
                  [
                    'statusChange',
                    'assignment',
                    'scheduling',
                    'work',
                    'closure',
                    'created',
                  ].contains(a['kind']),
            )
            .map((a) => DateTime.parse(a['at'] as String))
            .reduce((a, b) => a.isAfter(b) ? a : b);
        expect(
          DateTime.parse(
            t['updatedAt'] as String,
          ).isBefore(latest.subtract(const Duration(minutes: 1))),
          isFalse,
          reason: t['number'] as String,
        );
      }
    });

    test('a technician is never on two field-active jobs at once', () {
      final active = <String, int>{};
      for (final a in db['assignments']!.where(
        (a) => a['status'] == 'accepted',
      )) {
        final t = db['tickets']!.firstWhere((t) => t['id'] == a['ticketId']);
        if (TicketStatus.values.byName(t['status'] as String).isFieldActive) {
          active[a['technicianId'] as String] =
              (active[a['technicianId']] ?? 0) + 1;
        }
      }
      active.forEach((tech, n) => expect(n, 1, reason: tech));
    });

    test(
      'payment ledger reproduces outstanding = total - successful allocations',
      () async {
        final t = await TestBackend.start();
        addTearDown(t.close);
        final invoices = await t.services.invoices.getInvoices();
        final payments = await t.services.payments.getPayments();
        final allocations = await t.services.payments.getAllocations();
        final refunds = await t.services.payments.getRefunds();
        final ledger = PaymentLedger(
          payments: payments,
          allocations: allocations,
          refunds: refunds,
        );
        var outstanding = 0;
        for (final inv in invoices) {
          final out = ledger.outstanding(inv);
          expect(out, inv.totalPaise - ledger.netPaid(inv.id));
          expect(out, inInclusiveRange(0, inv.totalPaise));
          outstanding += out;
        }
        expect(
          outstanding,
          greaterThan(0),
          reason: 'demo data should include unpaid balances',
        );
        // A fully refunded payment contributes nothing to net paid.
        final refunded = payments.firstWhere(
          (p) => p.status == PaymentStatus.refunded && p.invoiceId != null,
        );
        expect(ledger.refundable(refunded), 0);
      },
    );
  });

  group('generator', () {
    test('is deterministic: regenerating yields identical JSON', () {
      final a = gen.encodeSeed(gen.buildSeed());
      final b = gen.encodeSeed(gen.buildSeed());
      expect(jsonEncode(a), jsonEncode(b));
    });

    test('committed assets are up to date with the generator', () {
      final fresh = gen.encodeSeed(gen.buildSeed());
      fresh.forEach((name, rows) {
        expect(
          jsonDecode(File('assets/mock/$name.json').readAsStringSync()),
          jsonDecode(jsonEncode(rows)),
          reason: 'run: dart run tool/generate_mock_json.dart ($name)',
        );
      });
    });
  });
}
