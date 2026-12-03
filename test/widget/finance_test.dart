import 'package:fimer_care/core/extensions/formatters.dart';
import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/features/estimates/presentation/screens/create_estimate_screen.dart';
import 'package:fimer_care/features/estimates/presentation/screens/estimate_details_screen.dart';
import 'package:fimer_care/features/invoices/presentation/screens/invoice_details_screen.dart';
import 'package:fimer_care/features/invoices/presentation/screens/invoice_list_screen.dart';
import 'package:fimer_care/features/payments/presentation/screens/client_payments_screen.dart';
import 'package:fimer_care/features/payments/presentation/screens/manager_finance_screen.dart';
import 'package:fimer_care/features/payments/presentation/screens/outstanding_balances_screen.dart';
import 'package:fimer_care/features/payments/presentation/screens/pay_invoice_screen.dart';
import 'package:fimer_care/features/payments/presentation/screens/payment_history_screen.dart';
import 'package:fimer_care/features/payments/presentation/screens/payment_receipt_screen.dart';
import 'package:fimer_care/features/payments/domain/usecases/payment_usecases.dart';
import 'package:fimer_care/shared/enums/payment_enums.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/enums/workflow_enums.dart';
import 'package:fimer_care/shared/models/app_data.dart';
import 'package:fimer_care/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/screen_harness.dart';

Widget _gate(Widget child) => AppDataGate(child: child);
AppData _data(ScreenHarness h) => h.container.read(appDataProvider).requireValue;

Finder _field(String label) => find.descendant(of: find.widgetWithText(AppTextField, label), matching: find.byType(TextFormField));

Future<void> _tap(WidgetTester tester, ScreenHarness h, Finder f) async {
  await tester.ensureVisible(f);
  await h.settle();
  await tester.tap(f);
  await h.settle();
}

/// An invoice of the demo client (org-01) that still has money outstanding.
Future<String> _openInvoice(WidgetTester tester) async {
  final probe = await ScreenHarness.pump(tester, role: UserRole.client, screen: _gate(const ClientPaymentsScreen()));
  final d = _data(probe);
  return d.invoicesFor(probe.container.read(sessionProvider)!).firstWhere((i) => d.outstanding(i) > 0).id;
}

void main() {
  testWidgets('a failed or pending demo payment never increases the paid amount', (tester) async {
    final id = await _openInvoice(tester);
    final h = await ScreenHarness.pump(tester, role: UserRole.client, screen: _gate(PayInvoiceScreen(invoiceId: id)), size: const Size(390, 1400));
    final before = _data(h).outstanding(_data(h).invoice(id)!);

    await _tap(tester, h, find.descendant(of: find.byType(SegmentedButton<PaymentOutcome>), matching: find.text('Failed')));
    await _tap(tester, h, find.textContaining('(DEMO)').last);
    expect(find.text('Payment failed'), findsOneWidget);
    expect(_data(h).outstanding(_data(h).invoice(id)!), before);

    await _tap(tester, h, find.text('Try again'));
    await _tap(tester, h, find.descendant(of: find.byType(SegmentedButton<PaymentOutcome>), matching: find.text('Pending')));
    await _tap(tester, h, find.textContaining('(DEMO)').last);
    expect(find.text('Payment pending'), findsOneWidget);
    expect(_data(h).outstanding(_data(h).invoice(id)!), before);
  });

  testWidgets('part payments reduce the outstanding amount and validate the maximum', (tester) async {
    final id = await _openInvoice(tester);
    final h = await ScreenHarness.pump(tester, role: UserRole.client, screen: _gate(PayInvoiceScreen(invoiceId: id)), size: const Size(390, 1400));
    final before = _data(h).outstanding(_data(h).invoice(id)!);

    await _tap(tester, h, find.text('Part payment'));
    await tester.enterText(_field('Amount (₹)'), '${before ~/ 100 + 10}');
    await _tap(tester, h, find.text('Pay amount (DEMO)'));
    expect(find.textContaining('Cannot exceed'), findsOneWidget);

    await tester.enterText(_field('Amount (₹)'), '1000');
    await _tap(tester, h, find.text('Pay amount (DEMO)'));
    expect(find.text('Payment successful'), findsOneWidget);
    expect(_data(h).outstanding(_data(h).invoice(id)!), before - 100000);
  });

  testWidgets('a manager records a refund against the original payment', (tester) async {
    final probe = await ScreenHarness.pump(tester, role: UserRole.manager, screen: _gate(const PaymentHistoryScreen()));
    final d = _data(probe);
    final session = probe.container.read(sessionProvider)!;
    final paid = d.paymentsFor(session).firstWhere((p) => d.ledger.refundable(p) > 100000);

    final h = await ScreenHarness.pump(tester, role: UserRole.manager, screen: _gate(PaymentReceiptScreen(paymentId: paid.id)), size: const Size(390, 1400));
    final refundsBefore = _data(h).refundsOfPayment(paid.id).length;
    await _tap(tester, h, find.text('Refund this payment'));
    await _tap(tester, h, find.text('Record refund (DEMO)'));
    expect(find.textContaining('Reason is required'), findsOneWidget);
    await tester.enterText(_field('Amount (₹)'), '500');
    await tester.enterText(_field('Reason'), 'Goodwill');
    await _tap(tester, h, find.text('Record refund (DEMO)'));
    final refunds = _data(h).refundsOfPayment(paid.id);
    expect(refunds.length, refundsBefore + 1);
    expect(refunds.first.paymentId, paid.id);
    expect(find.text('Refunds'), findsOneWidget);
  });

  testWidgets('history filters by status and marks a pending payment received', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.manager, screen: _gate(const PaymentHistoryScreen()), size: const Size(390, 1800));
    final session = h.container.read(sessionProvider)!;
    final pending = _data(h).paymentsFor(session).where((p) => p.status == PaymentStatus.pending).length;
    if (pending == 0) return;
    await _tap(tester, h, find.textContaining('Pending ('));
    await _tap(tester, h, find.widgetWithText(TextButton, 'Mark received').first);
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Mark received'));
    expect(_data(h).paymentsFor(session).where((p) => p.status == PaymentStatus.pending).length, pending - 1);
  });

  testWidgets('invoice totals on the list and details come from the ledger', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.manager, screen: _gate(const InvoiceListScreen()), size: const Size(390, 1400));
    final d = _data(h);
    final summary = d.financeSummary(d.invoicesFor(h.container.read(sessionProvider)!));
    expect(find.text(summary.outstandingPaise.inr), findsOneWidget);

    final invoice = d.invoicesFor(h.container.read(sessionProvider)!).first;
    await ScreenHarness.pump(tester, role: UserRole.manager, screen: _gate(InvoiceDetailsScreen(invoiceId: invoice.id)), size: const Size(390, 1600));
    expect(find.text(invoice.totalPaise.inr), findsWidgets);
    expect(find.text('Document preview'), findsOneWidget);
  });

  testWidgets('the client rejects an estimate only with a reason', (tester) async {
    final probe = await ScreenHarness.pump(tester, role: UserRole.client, screen: _gate(const ClientPaymentsScreen()));
    final d = _data(probe);
    final estimate = d.pendingEstimatesFor(probe.container.read(sessionProvider)!).first;

    final h = await ScreenHarness.pump(tester, role: UserRole.client, screen: _gate(EstimateDetailsScreen(estimateId: estimate.id)));
    await _tap(tester, h, find.widgetWithText(SecondaryButton, 'Reject'));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Reject estimate'));
    expect(find.byType(ReasonBottomSheet), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Please re-check the parts price');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Reject estimate'));
    expect(_data(h).estimates.firstWhere((e) => e.id == estimate.id).status, ApprovalStatus.rejected);
  });

  testWidgets('creating an estimate shows a live total and saves it', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _gate(const CreateEstimateScreen(ticketId: 'tkt-028')), size: const Size(390, 1600));
    await tester.enterText(_field('Labour hours'), '3');
    await tester.enterText(_field('Spare parts (₹)'), '2500');
    await h.settle();
    final button = find.textContaining('Send ₹');
    expect(button, findsOneWidget);
    await _tap(tester, h, button);
    final saved = _data(h).estimatesOf('tkt-028').last;
    expect(saved.status, ApprovalStatus.pending);
    expect(saved.charges.partsPaise, 250000);
    expect(h.lastNav, '/estimates/${saved.id}');
  });

  testWidgets('finance and outstanding screens agree with the ledger', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.manager, screen: _gate(const ManagerFinanceScreen()), size: const Size(390, 1800));
    final d = _data(h);
    final summary = d.financeSummary(d.invoicesFor(h.container.read(sessionProvider)!));
    expect(find.text(summary.outstandingPaise.inrCompact), findsOneWidget);

    await ScreenHarness.pump(tester, role: UserRole.manager, screen: _gate(const OutstandingBalancesScreen()));
    expect(find.text(summary.outstandingPaise.inr), findsWidgets);
  });
}
