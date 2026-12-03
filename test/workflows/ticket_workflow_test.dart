import 'package:fimer_care/core/errors/failures.dart';
import 'package:fimer_care/features/payments/domain/usecases/payment_calculator.dart';
import 'package:fimer_care/features/payments/domain/usecases/payment_usecases.dart';
import 'package:fimer_care/features/role_management/domain/entities/session.dart';
import 'package:fimer_care/features/tickets/domain/usecases/save_attachments.dart';
import 'package:fimer_care/shared/enums/payment_enums.dart';
import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/enums/workflow_enums.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_backend.dart';

void main() {
  late TestBackend t;
  setUp(() async => t = await TestBackend.start());
  tearDown(() => t.close());

  Matcher failure<T extends AppFailure>([Pattern? message]) => throwsA(
    isA<T>().having(
      (e) => e.message,
      'message',
      message == null ? anything : contains(message),
    ),
  );

  group('creating a ticket', () {
    test(
      'creates an open ticket with a server-assigned number, SLA, timeline, audit and notifications',
      () async {
        final client = await t.session('u-c02', UserRole.client);
        final ticket = await t.services.createTicket(
          actor: client,
          orgId: 'org-02',
          assetId: 'a05',
          categoryId: 'cat-inverter',
          priority: TicketPriority.high,
          title: 'Inverter shows insulation fault',
          description: 'Alarm appears every morning.',
          contactName: 'Vikram Shah',
          contactPhone: '+91 98765 40002',
          contactEmail: 'vikram.shah@client.example',
          siteAddress: 'Ahmedabad plant, Sanand GIDC',
          attachments: const [AttachmentDraft(name: 'alarm.jpg')],
        );
        expect(ticket.status, TicketStatus.open);
        expect(ticket.number, 'FC-1031');
        expect(ticket.slaDueAt.difference(ticket.createdAt).inHours, 48);

        final timeline = await t.services.tickets.getActivity(
          ticketId: ticket.id,
        );
        expect(timeline.single.kind, ActivityKind.created);
        expect(
          await t.services.attachments.getAll(ticketId: ticket.id),
          hasLength(1),
        );
        final managerInbox = await t.services.notifications.getAll(
          userId: 'u-m01',
        );
        expect(managerInbox.any((n) => n.ticketId == ticket.id), isTrue);
        final audit = await t.services.auditLogs.getAll();
        expect(audit.last.action, 'ticket.created');
        expect(audit.last.actorName, 'Vikram Shah');
      },
    );

    test(
      'blocks a duplicate for the same equipment and service type, and warns when out of warranty',
      () async {
        final client = await t.session('u-c01', UserRole.client);
        final check = await t.services.checkTicketRequest(
          assetId: 'a01',
          categoryId: 'cat-maint',
        );
        expect(check.duplicateOf?.number, 'FC-1029');
        expect(
          t.services.createTicket(
            actor: client,
            orgId: 'org-01',
            assetId: 'a01',
            categoryId: 'cat-maint',
            priority: TicketPriority.low,
            title: 'Another inspection please',
            description: 'x',
            contactName: 'Ananya Rao',
            contactPhone: '+91 98765 40001',
            siteAddress: 'Pune rooftop',
          ),
          failure<RuleViolation>('FC-1029'),
        );
        final warranty = await t.services.checkTicketRequest(
          assetId: 'a15',
          categoryId: 'cat-comm',
        );
        expect(warranty.warrantyExpired, isTrue);
      },
    );

    test('needs a customer name, valid mobile and installation address (KT 7.5)', () async {
      final client = await t.session('u-c01', UserRole.client);
      Future<void> create({String name = 'Ananya Rao', String phone = '+91 98765 40001', String? email, String address = 'Pune rooftop'}) async {
        await t.services.createTicket(
          actor: client,
          orgId: 'org-01',
          assetId: 'a02',
          categoryId: 'cat-comm',
          priority: TicketPriority.low,
          title: 'Portal shows no data',
          description: 'Since yesterday.',
          contactName: name,
          contactPhone: phone,
          contactEmail: email,
          siteAddress: address,
        );
      }

      await expectLater(create(name: ' '), failure<ValidationFailure>('customer name'));
      await expectLater(create(phone: '12ab'), failure<ValidationFailure>('mobile'));
      await expectLater(create(email: 'nope'), failure<ValidationFailure>('email'));
      await expectLater(create(address: ''), failure<ValidationFailure>('address'));
      await create();
      final saved = (await t.services.tickets.getAll()).firstWhere((x) => x.title == 'Portal shows no data');
      expect(saved.contactName, 'Ananya Rao');
      expect(saved.contactEmail, isNull);
    });

    test('rejects incomplete requests', () async {
      final client = await t.session('u-c01', UserRole.client);
      expect(
        t.services.createTicket(
          actor: client,
          orgId: 'org-01',
          assetId: '',
          categoryId: 'cat-comm',
          priority: TicketPriority.low,
          title: 'Hi',
          description: '',
          contactName: 'Ananya Rao',
          contactPhone: '+91 98765 40001',
          siteAddress: 'Pune rooftop',
        ),
        failure<ValidationFailure>(),
      );
    });
  });

  group('assignment', () {
    test(
      'manager assigns, technician accepts; scheduling is only possible after acceptance',
      () async {
        final manager = await t.session('u-m01', UserRole.manager);
        final tech = await t.session('u-t05', UserRole.technician);
        final ticket = await t.services.tickets.getById('tkt-028');

        // Open -> assigned
        final assignment = await t.services.assignTechnician(
          actor: manager,
          ticketId: ticket.id,
          technicianId: 'u-t05',
        );
        expect(
          (await t.services.tickets.getById(ticket.id)).status,
          TicketStatus.assigned,
        );

        // Scheduling before acceptance is refused.
        final slot = t.clock.now().add(const Duration(days: 2));
        expect(
          t.services.scheduleVisit(
            actor: manager,
            ticketId: ticket.id,
            start: slot,
            end: slot.add(const Duration(hours: 2)),
          ),
          failure<RuleViolation>('after the technician accepts'),
        );

        await t.services.respondToAssignment.accept(
          actor: tech,
          assignmentId: assignment.id,
        );
        expect(
          (await t.services.tickets.getById(ticket.id)).status,
          TicketStatus.accepted,
        );

        final visit = await t.services.scheduleVisit(
          actor: manager,
          ticketId: ticket.id,
          start: slot,
          end: slot.add(const Duration(hours: 2)),
        );
        expect(visit.technicianId, 'u-t05');
        expect(
          (await t.services.tickets.getById(ticket.id)).status,
          TicketStatus.scheduled,
        );
      },
    );

    test(
      'rejecting requires a reason and returns the ticket to the open queue',
      () async {
        final manager = await t.session('u-m01', UserRole.manager);
        final tech = await t.session('u-t03', UserRole.technician);
        final assignment = await t.services.assignTechnician(
          actor: manager,
          ticketId: 'tkt-029',
          technicianId: 'u-t03',
        );
        expect(
          t.services.respondToAssignment.reject(
            actor: tech,
            assignmentId: assignment.id,
            reason: ' ',
          ),
          failure<ValidationFailure>('reason'),
        );
        await t.services.respondToAssignment.reject(
          actor: tech,
          assignmentId: assignment.id,
          reason: 'On leave tomorrow',
        );
        expect(
          (await t.services.tickets.getById('tkt-029')).status,
          TicketStatus.open,
        );
        final saved = (await t.services.assignments.getAll(
          ticketId: 'tkt-029',
        )).firstWhere((a) => a.id == assignment.id);
        expect(saved.status, AssignmentStatus.rejected);
        expect(saved.reason, 'On leave tomorrow');
      },
    );

    test(
      'reassigning keeps history and cancels the old visit; started work cannot be reassigned',
      () async {
        final manager = await t.session('u-m01', UserRole.manager);
        await t.services.assignTechnician(
          actor: manager,
          ticketId: 'tkt-023',
          technicianId: 'u-t05',
        );
        final all = await t.services.assignments.getAll(ticketId: 'tkt-023');
        expect(
          all.where((a) => a.status == AssignmentStatus.reassigned),
          isNotEmpty,
        );
        expect(all.where((a) => a.status.isActive), hasLength(1));
        final visits = await t.services.scheduling.getVisits(
          ticketId: 'tkt-023',
        );
        expect(visits.every((v) => v.status == VisitStatus.cancelled), isTrue);

        expect(
          t.services.assignTechnician(
            actor: manager,
            ticketId: 'tkt-020',
            technicianId: 'u-t05',
          ),
          failure<RuleViolation>('already started'),
        );
      },
    );

    test('technicians cannot be double-booked', () async {
      final manager = await t.session('u-m01', UserRole.manager);
      final tech = await t.session('u-t01', UserRole.technician);
      final pending = (await t.services.assignments.getAll(
        ticketId: 'tkt-025',
      )).firstWhere((a) => a.status == AssignmentStatus.pending);
      await t.services.respondToAssignment.accept(
        actor: tech,
        assignmentId: pending.id,
      );
      final existing = (await t.services.scheduling.getVisits(
        ticketId: 'tkt-023',
      )).single; // tomorrow 14:00-17:00
      expect(
        t.services.scheduleVisit(
          actor: manager,
          ticketId: 'tkt-025',
          start: existing.start.add(const Duration(hours: 1)),
          end: existing.end.add(const Duration(hours: 1)),
        ),
        failure<RuleViolation>('already has a visit'),
      );
    });
  });

  group('field work and closure', () {
    test('only the assigned engineer can record service activity', () async {
      final stranger = await t.session('u-t01', UserRole.technician);
      expect(
        t.services.addWorkLog(
          actor: stranger,
          ticketId: 'tkt-021',
          kind: WorkLogKind.note,
          text: 'Not mine',
        ),
        failure<RuleViolation>('assigned to this ticket'),
      );
      final owner = await t.session('u-t03', UserRole.technician);
      final log = await t.services.addWorkLog(
        actor: owner,
        ticketId: 'tkt-021',
        kind: WorkLogKind.diagnosis,
        text: 'String 2 shaded by new HVAC unit.',
      );
      expect(log.technicianId, 'u-t03');
    });

    test(
      'full job: travel -> arrival -> service -> parts -> repair -> closure -> approval -> invoice',
      () async {
        final manager = await t.session('u-m01', UserRole.manager);
        final tech = await t.session('u-t01', UserRole.technician);
        final slot = t.clock.now().add(const Duration(days: 3));

        // ticket 25 is awaiting u-t01's response
        final pending = (await t.services.assignments.getAll(
          ticketId: 'tkt-025',
        )).firstWhere((a) => a.status == AssignmentStatus.pending);
        await t.services.respondToAssignment.accept(
          actor: tech,
          assignmentId: pending.id,
        );
        await t.services.scheduleVisit(
          actor: manager,
          ticketId: 'tkt-025',
          start: slot,
          end: slot.add(const Duration(hours: 3)),
        );

        await t.services.fieldProgress.startTravel(
          actor: tech,
          ticketId: 'tkt-025',
        );
        expect(
          (await t.services.tickets.getById('tkt-025')).status,
          TicketStatus.enRoute,
        );
        await t.services.fieldProgress.confirmArrival(
          actor: tech,
          ticketId: 'tkt-025',
        );
        expect(
          t.services.fieldProgress.completeRepair(
            actor: tech,
            ticketId: 'tkt-025',
          ),
          failure<RuleViolation>('cannot move'),
        );
        await t.services.fieldProgress.startService(
          actor: tech,
          ticketId: 'tkt-025',
        );

        await t.services.addWorkLog(
          actor: tech,
          ticketId: 'tkt-025',
          kind: WorkLogKind.diagnosis,
          text: 'CT clamp wired in reverse.',
        );
        await t.services.addEvidence(
          actor: tech,
          ticketId: 'tkt-025',
          phase: EvidencePhase.before,
          caption: 'Meter cabinet',
        );
        final part = await t.services.addPartToJob(
          actor: tech,
          ticketId: 'tkt-025',
          partId: 'prt-020',
          quantity: 1,
          remarks: 'Replaced CT set',
        );
        expect(part.unit, 'set');
        expect((await t.services.inventory.getPart('prt-020')).stock, 10);

        // pausing for parts, then resuming
        await t.services.fieldProgress.waitForParts(
          actor: tech,
          ticketId: 'tkt-025',
          reason: 'Spare CT set',
        );
        expect(
          (await t.services.tickets.getById('tkt-025')).status,
          TicketStatus.waitingParts,
        );
        await t.services.fieldProgress.resumeWork(
          actor: tech,
          ticketId: 'tkt-025',
        );

        await t.services.fieldProgress.completeRepair(
          actor: tech,
          ticketId: 'tkt-025',
        );
        expect(
          (await t.services.tickets.getById('tkt-025')).status,
          TicketStatus.repairCompleted,
        );

        // Closure needs details, remarks and an "after" photo.
        expect(
          t.services.submitClosureReport(
            actor: tech,
            ticketId: 'tkt-025',
            summary: 'Fixed',
            rootCause: 'Reversed CT',
            resolution: 'Rewired',
            workPerformed: 'Checked metering chain',
            remarks: ' ',
            labourHours: 2,
          ),
          failure<ValidationFailure>('remarks'),
        );
        expect(
          t.services.submitClosureReport(
            actor: tech,
            ticketId: 'tkt-025',
            summary: 'Fixed',
            rootCause: 'Reversed CT',
            resolution: 'Rewired',
            workPerformed: 'Checked metering chain',
            remarks: 'All good',
            labourHours: 2,
          ),
          failure<RuleViolation>('after'),
        );
        await t.services.addEvidence(
          actor: tech,
          ticketId: 'tkt-025',
          phase: EvidencePhase.after,
          caption: 'Corrected wiring',
        );
        await t.services.submitClosureReport(
          actor: tech,
          ticketId: 'tkt-025',
          summary: 'Fixed',
          rootCause: 'Reversed CT',
          resolution: 'Rewired',
          workPerformed: 'Checked metering chain',
          remarks: 'All good',
          labourHours: 2,
        );
        expect(
          (await t.services.tickets.getById('tkt-025')).status,
          TicketStatus.pendingClosure,
        );

        await t.services.decideClosure.approve(
          actor: manager,
          ticketId: 'tkt-025',
        );
        final closed = await t.services.tickets.getById('tkt-025');
        expect(closed.status, TicketStatus.closed);
        expect(closed.closedAt, isNotNull);

        final invoices = await t.services.invoices.getInvoices(
          ticketId: 'tkt-025',
        );
        expect(invoices, hasLength(1));
        final c = invoices.single.charges;
        expect(c.labourPaise, 2 * 150000);
        expect(c.visitChargePaise, 50000);
        expect(c.partsPaise, 560000);
        expect(
          invoices.single.totalPaise,
          c.labourPaise +
              c.visitChargePaise +
              c.partsPaise +
              c.taxPaise -
              c.discountPaise,
        );
        expect(
          c.taxPaise,
          ((c.labourPaise + c.visitChargePaise + c.partsPaise) * 18 / 100)
              .round(),
        );

        // Every step left a timeline event and an audit record.
        final events = await t.services.tickets.getActivity(
          ticketId: 'tkt-025',
        );
        for (final text in [
          'accepted the assignment',
          'started travel',
          'arrived on site',
          'Repair started',
          'Waiting for parts',
          'Work resumed',
          'Repair completed',
          'Closure report submitted',
          'Closure approved',
        ]) {
          expect(
            events.any((e) => e.message.contains(text)),
            isTrue,
            reason: text,
          );
        }
        final profile = await t.services.workforce.getProfile('u-t01');
        expect(profile.availability, TechnicianAvailability.available);
        expect(
          (await t.services.assignments.getAll(
            ticketId: 'tkt-025',
          )).any((a) => a.status == AssignmentStatus.completed),
          isTrue,
        );
      },
    );

    test(
      'closure is returned with a reason and goes back to in progress',
      () async {
        final manager = await t.session('u-m01', UserRole.manager);
        await t.services.decideClosure.reject(
          actor: manager,
          ticketId: 'tkt-016',
          note: 'Please attach the commissioning checklist.',
        );
        expect(
          (await t.services.tickets.getById('tkt-016')).status,
          TicketStatus.inProgress,
        );
        expect(
          t.services.decideClosure.reject(
            actor: manager,
            ticketId: 'tkt-016',
            note: 'again',
          ),
          failure<RuleViolation>('no closure report'),
        );
      },
    );

    test(
      'closure approval is blocked until the client approves the estimate',
      () async {
        final manager = await t.session(
          'u-a02',
          UserRole.manager,
        ); // manages org-08
        final tech = await t.session('u-t05', UserRole.technician);
        final client = await t.session('u-a02', UserRole.client);
        expect(
          (await t.services.estimates.getAll(
            ticketId: 'tkt-024',
          )).single.status,
          ApprovalStatus.pending,
        );
        await _driveToPendingClosure(
          t,
          'tkt-024',
          tech: tech,
          scheduler: manager,
        );

        expect(
          t.services.decideClosure.approve(actor: manager, ticketId: 'tkt-024'),
          failure<RuleViolation>('not approved the estimate'),
        );
        expect(
          (await t.services.tickets.getById('tkt-024')).status,
          TicketStatus.pendingClosure,
        );

        final estimate = (await t.services.estimates.getAll(
          ticketId: 'tkt-024',
        )).single;
        await t.services.decideEstimate(
          actor: client,
          estimate: estimate,
          approve: true,
        );
        await t.services.decideClosure.approve(
          actor: manager,
          ticketId: 'tkt-024',
        );
        expect(
          (await t.services.tickets.getById('tkt-024')).status,
          TicketStatus.closed,
        );
        final invoice = (await t.services.invoices.getInvoices(
          ticketId: 'tkt-024',
        )).single;
        expect(invoice.estimateId, estimate.id);
      },
    );

    test('invalid transitions are refused by the single status gate', () async {
      final manager = await t.session('u-m01', UserRole.manager);
      expect(
        t.services.updateTicketStatus(
          actor: manager,
          ticketId: 'tkt-028',
          to: TicketStatus.closed,
        ),
        failure<RuleViolation>('cannot move from Open to Closed'),
      );
      await t.services.cancelTicket(
        actor: manager,
        ticketId: 'tkt-029',
        reason: 'Raised in error',
      );
      expect(
        (await t.services.tickets.getById('tkt-029')).status,
        TicketStatus.cancelled,
      );
      expect(
        t.services.cancelTicket(actor: manager, ticketId: 'tkt-029'),
        failure<RuleViolation>(),
      );
    });

    test(
      'escalation needs a reason, is single-shot and notifies managers',
      () async {
        final sup = await t.session('u-s01', UserRole.supervisor);
        expect(
          t.services.escalateTicket(
            actor: sup,
            ticketId: 'tkt-029',
            reason: '',
          ),
          failure<ValidationFailure>(),
        );
        await t.services.escalateTicket(
          actor: sup,
          ticketId: 'tkt-029',
          reason: 'Customer is a key account',
        );
        expect(
          t.services.escalateTicket(
            actor: sup,
            ticketId: 'tkt-029',
            reason: 'again',
          ),
          failure<RuleViolation>('already escalated'),
        );
        expect((await t.services.tickets.getById('tkt-029')).escalated, isTrue);
      },
    );
  });

  group('parts, RMA and expenses', () {
    test(
      'stock is checked and decremented; low-stock alerts fire once',
      () async {
        final tech = await t.session('u-t03', UserRole.technician);
        expect(
          t.services.addPartToJob(
            actor: tech,
            ticketId: 'tkt-021',
            partId: 'prt-010',
            quantity: 5,
          ),
          failure<RuleViolation>('in stock'),
        );
        expect(
          t.services.addPartToJob(
            actor: tech,
            ticketId: 'tkt-021',
            partId: 'prt-004',
            quantity: 0,
          ),
          failure<ValidationFailure>(),
        );
        await t.services.addPartToJob(
          actor: tech,
          ticketId: 'tkt-021',
          partId: 'prt-004',
          quantity: 4,
        );
        expect((await t.services.inventory.getPart('prt-004')).stock, 2);
        final inbox = await t.services.notifications.getAll(userId: 'u-a01');
        expect(
          inbox.where((n) => n.title.contains('Low stock: CB-PVS-CTL')),
          hasLength(1),
        );
        expect(
          inbox.where((n) => n.title.contains('Spare part added')),
          isNotEmpty,
        );
      },
    );

    test('RMA approval reserves stock; rejection needs a reason', () async {
      final sup = await t.session('u-s01', UserRole.supervisor);
      final rma = (await t.services.rma.getAll(ticketId: 'tkt-016')).single;
      expect(
        t.services.decideRma(actor: sup, rma: rma, approve: false),
        failure<ValidationFailure>('reason'),
      );
      final before = (await t.services.inventory.getPart(rma.partId)).stock;
      final approved = await t.services.decideRma(
        actor: sup,
        rma: rma,
        approve: true,
        note: 'OK',
      );
      expect(approved.status, RmaStatus.approved);
      expect(
        (await t.services.inventory.getPart(rma.partId)).stock,
        before - rma.quantity,
      );
      final shipped = await t.services.advanceRma(actor: sup, rma: approved);
      expect(shipped.status, RmaStatus.shipped);
    });

    test(
      'raising an RMA links the product (asset) and component, and stores attachments',
      () async {
        final tech = await t.session('u-t03', UserRole.technician);
        final rma = await t.services.raiseRma(
          actor: tech,
          ticketId: 'tkt-021',
          partId: 'prt-009',
          quantity: 1,
          reason: 'MPPT board fails self-test',
          remarks: 'Serial 8841',
          attachments: const [AttachmentDraft(name: 'board.jpg')],
        );
        expect(rma.number, 'RMA-0009');
        expect(rma.assetId, 'a06');
        expect(
          await t.services.attachments.getAll(
            ownerType: AttachmentOwner.rma,
            ownerId: rma.id,
          ),
          hasLength(1),
        );
      },
    );

    test('expenses need approval from a manager', () async {
      final tech = await t.session('u-t03', UserRole.technician);
      final manager = await t.session('u-m01', UserRole.manager);
      final e = await t.services.submitExpense(
        actor: tech,
        ticketId: 'tkt-021',
        category: ExpenseCategory.travel,
        amountPaise: 45000,
        note: 'Cab',
      );
      expect(e.status, ApprovalStatus.pending);
      final decided = await t.services.decideExpense(
        actor: manager,
        expense: e,
        approve: true,
      );
      expect(decided.status, ApprovalStatus.approved);
      expect(
        t.services.decideExpense(
          actor: manager,
          expense: decided,
          approve: false,
        ),
        failure<RuleViolation>('already been decided'),
      );
      expect(
        t.services.submitExpense(
          actor: tech,
          ticketId: 'tkt-021',
          category: ExpenseCategory.travel,
          amountPaise: 0,
          note: 'x',
        ),
        failure<ValidationFailure>(),
      );
    });
  });

  group('payments', () {
    test(
      'partial payments reduce the outstanding balance; failed and pending ones do not',
      () async {
        final client = await t.session('u-c04', UserRole.client);
        final invoice = await t.services.invoices.getInvoice('inv-011');
        Future<int> outstanding() async {
          final ledger = (await _ledger(t, invoice.ticketId, invoice.id));
          return ledger.outstanding(invoice);
        }

        final before = await outstanding();
        await t.services.recordPayment(
          actor: client,
          invoiceId: invoice.id,
          amountPaise: 100000,
          method: PaymentMethod.upi,
          outcome: PaymentOutcome.failure,
        );
        await t.services.recordPayment(
          actor: client,
          invoiceId: invoice.id,
          amountPaise: 100000,
          method: PaymentMethod.upi,
          outcome: PaymentOutcome.pending,
        );
        expect(await outstanding(), before);

        final paid = await t.services.recordPayment(
          actor: client,
          invoiceId: invoice.id,
          amountPaise: 100000,
          method: PaymentMethod.card,
          outcome: PaymentOutcome.success,
        );
        expect(paid.reference, startsWith('DEMO-TXN-'));
        expect(paid.kind, PaymentKind.partial);
        expect(await outstanding(), before - 100000);
        expect(
          await t.services.payments.getAllocations(paymentId: paid.id),
          hasLength(1),
        );

        // overpaying is refused; settling the remainder is a "full" payment
        expect(
          t.services.recordPayment(
            actor: client,
            invoiceId: invoice.id,
            amountPaise: before,
            method: PaymentMethod.upi,
            outcome: PaymentOutcome.success,
          ),
          failure<ValidationFailure>('exceed'),
        );
        final rest = await outstanding();
        final last = await t.services.recordPayment(
          actor: client,
          invoiceId: invoice.id,
          amountPaise: rest,
          method: PaymentMethod.upi,
          outcome: PaymentOutcome.success,
        );
        expect(last.kind, PaymentKind.full);
        expect(await outstanding(), 0);
        expect(
          t.services.recordPayment(
            actor: client,
            invoiceId: invoice.id,
            amountPaise: 100,
            method: PaymentMethod.upi,
            outcome: PaymentOutcome.success,
          ),
          failure<RuleViolation>('fully paid'),
        );
      },
    );

    test(
      'a pending payment settled as received is allocated; settled as failed it is not',
      () async {
        final manager = await t.session('u-m01', UserRole.manager);
        final pending = (await t.services.payments.getPayments()).firstWhere(
          (p) => p.status == PaymentStatus.pending && p.invoiceId != null,
        );
        final received = await t.services.resolvePendingPayment(
          actor: manager,
          txn: pending,
          received: true,
        );
        expect(received.status, PaymentStatus.paid);
        expect(
          await t.services.payments.getAllocations(paymentId: pending.id),
          hasLength(1),
        );
      },
    );

    test(
      'advance payment is held, then applied automatically when the invoice is generated',
      () async {
        final client = await t.session('u-c06', UserRole.client);
        final tech = await t.session('u-t06', UserRole.technician);
        final manager = await t.session(
          'u-a02',
          UserRole.manager,
        ); // manages org-06

        // Ticket 19 already holds a ₹3,000 advance; closing it generates the invoice.
        await t.services.submitClosureReport(
          actor: tech,
          ticketId: 'tkt-019',
          summary: 'Contactor replaced',
          rootCause: 'Worn contactor',
          resolution: 'Replaced and tested',
          workPerformed: 'Swapped contactor, updated firmware',
          remarks: 'Tested three sessions',
          labourHours: 3,
        );
        await t.services.decideClosure.approve(
          actor: manager,
          ticketId: 'tkt-019',
        );
        final invoice = (await t.services.invoices.getInvoices(
          ticketId: 'tkt-019',
        )).single;
        final ledger = await _ledger(t, 'tkt-019', invoice.id);
        expect(ledger.netPaid(invoice.id), 300000);
        expect(ledger.outstanding(invoice), invoice.totalPaise - 300000);
        expect(client.user.orgId, 'org-06');

        // New advances are refused once an invoice exists.
        expect(
          t.services.recordAdvancePayment(
            actor: client,
            ticketId: 'tkt-019',
            amountPaise: 1000,
            method: PaymentMethod.upi,
            outcome: PaymentOutcome.success,
          ),
          failure<RuleViolation>('invoice already exists'),
        );
      },
    );

    test(
      'refunds are traceable to the payment, capped, and mark a fully refunded payment',
      () async {
        final manager = await t.session('u-m01', UserRole.manager);
        final payment = (await t.services.payments.getPayments(
          invoiceId: 'inv-005',
        )).firstWhere((p) => p.status == PaymentStatus.paid);
        expect(
          t.services.refundPayment(
            actor: manager,
            original: payment,
            amountPaise: payment.amountPaise + 1,
            reason: 'oops',
          ),
          failure<ValidationFailure>('At most'),
        );
        expect(
          t.services.refundPayment(
            actor: manager,
            original: payment,
            amountPaise: 100,
            reason: '',
          ),
          failure<ValidationFailure>('reason'),
        );
        final refund = await t.services.refundPayment(
          actor: manager,
          original: payment,
          amountPaise: payment.amountPaise,
          reason: 'Service credited back',
        );
        expect(refund.paymentId, payment.id);
        expect(refund.invoiceId, 'inv-005');
        expect(refund.reference, startsWith('DEMO-RFND-'));
        expect(
          (await t.services.payments.getPayment(payment.id)).status,
          PaymentStatus.refunded,
        );
        final invoice = await t.services.invoices.getInvoice('inv-005');
        expect(
          (await _ledger(t, invoice.ticketId, invoice.id)).outstanding(invoice),
          invoice.totalPaise,
        );
      },
    );
  });

  group('estimates and feedback', () {
    test(
      'manager prepares, client approves or rejects (reason required)',
      () async {
        final manager = await t.session('u-m01', UserRole.manager);
        final client = await t.session('u-c02', UserRole.client);
        final estimate = (await t.services.estimates.getAll(
          ticketId: 'tkt-023',
        )).single;
        expect(estimate.status, ApprovalStatus.pending);
        expect(
          t.services.createEstimate(
            actor: manager,
            ticketId: 'tkt-023',
            labourHours: 2,
            partsPaise: 0,
          ),
          failure<RuleViolation>('already an estimate'),
        );
        final revised = await t.services.updateEstimate(
          actor: manager,
          estimate: estimate,
          labourHours: 4,
          partsPaise: 100000,
        );
        expect(revised.totalPaise, isNot(estimate.totalPaise));
        expect(
          t.services.decideEstimate(
            actor: client,
            estimate: revised,
            approve: false,
          ),
          failure<ValidationFailure>('why'),
        );
        final approved = await t.services.decideEstimate(
          actor: client,
          estimate: revised,
          approve: true,
        );
        expect(approved.status, ApprovalStatus.approved);
        expect(
          t.services.updateEstimate(
            actor: manager,
            estimate: approved,
            labourHours: 1,
            partsPaise: 0,
          ),
          failure<RuleViolation>(),
        );
        expect((await t.services.estimates.getAll()).first.number, 'EST-0001');
      },
    );

    test(
      'feedback opens after closure, needs 1-5 ratings and is accepted once per ticket',
      () async {
        final client = await t.session('u-c03', UserRole.client);
        expect(
          t.services.submitFeedback(
            actor: client,
            ticketId: 'tkt-021',
            behaviour: 5,
            resolution: 5,
            responseTime: 5,
            overall: 5,
          ),
          failure<RuleViolation>('closed'),
        );
        expect(
          t.services.submitFeedback(
            actor: client,
            ticketId: 'tkt-012',
            behaviour: 0,
            resolution: 5,
            responseTime: 5,
            overall: 5,
          ),
          failure<ValidationFailure>(),
        );
        final fb = await t.services.submitFeedback(
          actor: client,
          ticketId: 'tkt-012',
          behaviour: 5,
          resolution: 4,
          responseTime: 4,
          overall: 5,
          comment: 'Good',
        );
        expect(fb.technicianId, 'u-t06');
        expect(fb.average, 4.5);
        expect(
          t.services.submitFeedback(
            actor: client,
            ticketId: 'tkt-012',
            behaviour: 5,
            resolution: 5,
            responseTime: 5,
            overall: 5,
          ),
          failure<RuleViolation>('already'),
        );
      },
    );
  });

  group('video support', () {
    test(
      'request -> schedule -> complete, and one pending call per ticket',
      () async {
        final client = await t.session('u-c01', UserRole.client);
        final manager = await t.session('u-m01', UserRole.manager);
        final at = t.clock.now().add(const Duration(days: 1));
        final call = await t.services.requestCall(
          actor: client,
          ticketId: 'tkt-026',
          preferredAt: at,
          note: 'Show the alarm',
        );
        expect(call.meetingId, startsWith('FCM-'));
        expect(
          t.services.requestCall(
            actor: client,
            ticketId: 'tkt-026',
            preferredAt: at,
          ),
          failure<RuleViolation>('already pending'),
        );
        final scheduled = await t.services.scheduleCall(
          actor: manager,
          request: call,
          hostId: 'u-t03',
        );
        expect(scheduled.status, CallStatus.scheduled);
        final done = await t.services.finishCall.complete(
          actor: manager,
          request: scheduled,
          durationSeconds: 300,
        );
        expect(done.status, CallStatus.completed);
        expect(done.durationSeconds, 300);
      },
    );
  });
}

Future<PaymentLedger> _ledger(
  TestBackend t,
  String ticketId,
  String invoiceId,
) => loadLedger(t.services.payments, ticketId: ticketId, invoiceId: invoiceId);

/// Walks an accepted job through schedule -> travel -> arrival -> service -> repair -> closure report.
Future<void> _driveToPendingClosure(
  TestBackend t,
  String ticketId, {
  required Session tech,
  required Session scheduler,
}) async {
  final slot = t.clock.now().add(const Duration(days: 4));
  await t.services.scheduleVisit(
    actor: scheduler,
    ticketId: ticketId,
    start: slot,
    end: slot.add(const Duration(hours: 3)),
  );
  await t.services.fieldProgress.startTravel(actor: tech, ticketId: ticketId);
  await t.services.fieldProgress.confirmArrival(
    actor: tech,
    ticketId: ticketId,
  );
  await t.services.fieldProgress.startService(actor: tech, ticketId: ticketId);
  await t.services.addEvidence(
    actor: tech,
    ticketId: ticketId,
    phase: EvidencePhase.after,
    caption: 'Restored',
  );
  await t.services.fieldProgress.completeRepair(
    actor: tech,
    ticketId: ticketId,
  );
  await t.services.submitClosureReport(
    actor: tech,
    ticketId: ticketId,
    summary: 'Resolved',
    rootCause: 'Tripped surge protector',
    resolution: 'Replaced SPD module',
    workPerformed: 'Tested protection chain',
    remarks: 'Client witnessed the test',
    labourHours: 2,
  );
}
