import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/features/inventory/presentation/screens/add_spare_part_screen.dart';
import 'package:fimer_care/features/inventory/presentation/screens/technician_parts_screen.dart';
import 'package:fimer_care/features/rma/presentation/screens/rma_details_screen.dart';
import 'package:fimer_care/features/rma/presentation/screens/rma_request_screen.dart';
import 'package:fimer_care/features/service_activity/presentation/screens/expense_review_screen.dart';
import 'package:fimer_care/features/service_activity/presentation/screens/inspection_screen.dart';
import 'package:fimer_care/features/service_activity/presentation/screens/job_expenses_screen.dart';
import 'package:fimer_care/features/service_activity/presentation/screens/service_images_screen.dart';
import 'package:fimer_care/features/service_activity/presentation/screens/service_notes_screen.dart';
import 'package:fimer_care/features/tickets/presentation/screens/technician_jobs_screen.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/enums/workflow_enums.dart';
import 'package:fimer_care/shared/models/app_data.dart';
import 'package:fimer_care/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/screen_harness.dart';

/// Lakshmi is on site on tkt-021.
const _onSite = 'lakshmi.reddy@fimer-care.example';

Widget _gate(Widget child) => AppDataGate(child: child);
AppData _data(ScreenHarness h) => h.container.read(appDataProvider).requireValue;

Future<ScreenHarness> _open(WidgetTester tester, Widget screen, {String email = _onSite}) =>
    ScreenHarness.pump(tester, role: UserRole.technician, email: email, screen: _gate(screen), size: const Size(390, 1500));

Finder _field(String label) => find.descendant(of: find.widgetWithText(AppTextField, label), matching: find.byType(TextFormField));

Future<void> _tap(WidgetTester tester, ScreenHarness h, Finder f) async {
  await tester.ensureVisible(f);
  await h.settle();
  await tester.tap(f);
  await h.settle();
}

void main() {
  testWidgets('inspection findings need a fault and root cause, then appear in history', (tester) async {
    final h = await _open(tester, const InspectionScreen(ticketId: 'tkt-021'));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save findings'));
    expect(find.textContaining('is required'), findsNWidgets(2));

    await tester.enterText(_field('Fault description'), 'String 2 reads 40 V low');
    await tester.enterText(_field('Root cause'), 'Damaged MC4 connector');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save findings'));

    final log = _data(h).workLogsOf('tkt-021').last;
    expect(log.kind, WorkLogKind.diagnosis);
    expect(log.text, contains('Root cause: Damaged MC4 connector'));
  });

  testWidgets('a service note is added to the activity history', (tester) async {
    final h = await _open(tester, const ServiceNotesScreen(ticketId: 'tkt-021'));
    await tester.enterText(_field('Note'), 'Isolator labelled and locked.');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Add note'));
    expect(find.text('Isolator labelled and locked.'), findsOneWidget);
  });

  testWidgets('photos can fail to upload and be retried', (tester) async {
    final h = await _open(tester, const ServiceImagesScreen(ticketId: 'tkt-021'));
    final before = _data(h).evidenceOf('tkt-021').length;
    await _tap(tester, h, find.text('Add after'));
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.text('Take photo'));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.textContaining('Upload failed'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump(const Duration(milliseconds: 800));
    await h.settle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Attach to job'));
    await h.settle();
    expect(_data(h).evidenceOf('tkt-021').length, before + 1);
    expect(_data(h).evidenceOf('tkt-021').last.phase, EvidencePhase.after);
  });

  testWidgets('spare parts: quantity and stock are checked, stock goes down', (tester) async {
    final h = await _open(tester, const AddSparePartScreen(ticketId: 'tkt-021'));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save to job'));
    expect(find.text('Select a spare part'), findsOneWidget);

    final part = _data(h).parts.firstWhere((p) => p.stock > 2);
    await tester.enterText(find.byType(TextField).first, part.sku);
    await h.settle();
    await _tap(tester, h, find.text(part.name));
    await tester.enterText(_field('Quantity'), '0');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save to job'));
    expect(find.text('Quantity must be greater than zero'), findsOneWidget);

    await tester.enterText(_field('Quantity'), '${part.stock + 1}');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save to job'));
    expect(find.textContaining('in stock'), findsWidgets);

    await tester.enterText(_field('Quantity'), '2');
    final remarks = _data(h).workflow.requirePartRemarks ? 'Remarks' : 'Remarks (optional)';
    await tester.enterText(_field(remarks), 'Replaced');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save to job'));
    expect(_data(h).part(part.id)!.stock, part.stock - 2);
    expect(_data(h).usagesOf('tkt-021').where((u) => u.partId == part.id).single.quantity, 2);
  });

  testWidgets('RMA needs a component and a fault description', (tester) async {
    final h = await _open(tester, const RmaRequestScreen(ticketId: 'tkt-021'));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Submit for approval'));
    expect(find.text('Select the component'), findsWidgets);
    expect(find.textContaining('Fault description'), findsWidgets);

    await _tap(tester, h, find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.text(_data(h).parts.map((p) => p.name).reduce((a, b) => a.compareTo(b) <= 0 ? a : b)).last);
    await h.settle();
    await tester.enterText(_field('Fault description'), 'Connector melted under load');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Submit for approval'));
    expect(find.textContaining('awaiting approval'), findsOneWidget);
    expect(_data(h).rmasOf('tkt-021'), isNotEmpty);
  });

  testWidgets('an expense is submitted and waits for approval', (tester) async {
    final h = await _open(tester, const JobExpensesScreen(ticketId: 'tkt-021'));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Add expense'));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Submit for approval'));
    expect(find.textContaining('is required'), findsWidgets);
    await tester.enterText(_field('Amount (₹)'), '450.50');
    await tester.enterText(_field('What was it for?'), 'Toll and parking');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Submit for approval'));
    final claim = _data(h).expensesOf('tkt-021').last;
    expect(claim.amountPaise, 45050);
    expect(claim.status, ApprovalStatus.pending);
  });

  testWidgets('a manager approves a claim in the review list', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _gate(const ExpenseReviewScreen()), size: const Size(390, 1500));
    final session = h.container.read(sessionProvider)!;
    final before = _data(h).pendingExpensesFor(session).length;
    expect(before, greaterThan(0));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Approve').first);
    expect(_data(h).pendingExpensesFor(session).length, before - 1);
  });

  testWidgets('an approver rejects an RMA only with a reason', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _gate(const RmaDetailsScreen(rmaId: 'rma-001')));
    final rma = _data(h).rmas.firstWhere((r) => r.id == 'rma-001');
    if (rma.status != RmaStatus.requested) return;
    await tester.tap(find.widgetWithText(SecondaryButton, 'Reject'));
    await h.settle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Reject RMA'));
    await h.settle();
    expect(find.byType(ReasonBottomSheet), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Warranty replacement from OEM instead');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Reject RMA'));
    await h.settle();
    expect(_data(h).rmas.firstWhere((r) => r.id == 'rma-001').status, RmaStatus.rejected);
  });

  testWidgets('technician jobs filter by KT category', (tester) async {
    final h = await _open(tester, const TechnicianJobsScreen(), email: 'amit.desai@fimer-care.example');
    await _tap(tester, h, find.textContaining('New assignment ('));
    expect(find.text('FC-1025'), findsOneWidget);
    expect(find.text('FC-1023'), findsNothing);
    await _tap(tester, h, find.text('Respond'));
    expect(h.lastNav, '/job/tkt-025/respond');
  });

  testWidgets('the parts catalogue searches and offers on-site jobs', (tester) async {
    final h = await _open(tester, const TechnicianPartsScreen());
    final part = _data(h).parts.first;
    await tester.enterText(find.byType(TextField).first, part.sku);
    await h.settle();
    await _tap(tester, h, find.text(part.name));
    await _tap(tester, h, find.textContaining('FC-1021 ·'));
    expect(h.lastNav, '/job/tkt-021/parts/add');
  });
}
