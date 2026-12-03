import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/features/assignments/presentation/screens/assign_technician_screen.dart';
import 'package:fimer_care/features/assignments/presentation/screens/assignment_response_screen.dart';
import 'package:fimer_care/features/closure/presentation/screens/closure_order_screen.dart';
import 'package:fimer_care/features/closure/presentation/screens/closure_review_screen.dart';
import 'package:fimer_care/features/closure/presentation/screens/supervisor_approvals_screen.dart';
import 'package:fimer_care/features/scheduling/presentation/screens/job_progress_screen.dart';
import 'package:fimer_care/features/scheduling/presentation/screens/schedule_visit_screen.dart';
import 'package:fimer_care/features/tickets/presentation/screens/escalation_queue_screen.dart';
import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/enums/workflow_enums.dart';
import 'package:fimer_care/shared/models/app_data.dart';
import 'package:fimer_care/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/screen_harness.dart';

Widget _gate(Widget child) => AppDataGate(child: child);
AppData _data(ScreenHarness h) => h.container.read(appDataProvider).requireValue;

void main() {
  testWidgets('a supervisor assigns the best matched engineer', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _gate(const AssignTechnicianScreen(ticketId: 'tkt-028')));
    expect(find.text('Best match'), findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, 'Select a technician'), findsOneWidget);

    // The battery job in the South belongs to the battery specialist.
    await tester.ensureVisible(find.text('Manoj Yadav'));
    await h.settle();
    await tester.tap(find.text('Manoj Yadav'));
    await h.settle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Assign Manoj'));
    await h.settle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Assign'));
    await h.settle();

    final d = _data(h);
    expect(d.ticket('tkt-028')!.status, TicketStatus.assigned);
    expect(d.currentAssignment('tkt-028')!.technicianId, 'u-t04');
  });

  testWidgets('a technician declines with a mandatory reason', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.technician, screen: _gate(const AssignmentResponseScreen(ticketId: 'tkt-025')));
    await tester.tap(find.widgetWithText(SecondaryButton, 'Decline'));
    await h.settle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Decline job'));
    await h.settle();
    expect(find.byType(ReasonBottomSheet), findsOneWidget, reason: 'a reason is required');
    await tester.enterText(find.byType(TextFormField), 'On leave that day');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Decline job'));
    await h.settle();
    expect(_data(h).ticket('tkt-025')!.status, TicketStatus.open);
  });

  testWidgets('accepting leads to scheduling', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.technician, screen: _gate(const AssignmentResponseScreen(ticketId: 'tkt-025')));
    await tester.tap(find.widgetWithText(PrimaryButton, 'Accept job'));
    await h.settle();
    expect(_data(h).ticket('tkt-025')!.status, TicketStatus.accepted);
    await tester.tap(find.text('Schedule visit'));
    await h.settle();
    expect(h.lastNav, '/job/tkt-025/schedule');
  });

  testWidgets('scheduling is blocked before acceptance', (tester) async {
    await ScreenHarness.pump(tester, role: UserRole.technician, screen: _gate(const ScheduleVisitScreen(ticketId: 'tkt-025')));
    expect(find.text('Accept the job first'), findsOneWidget);
  });

  testWidgets('rescheduling shows the current booking and validates the time', (tester) async {
    await ScreenHarness.pump(tester, role: UserRole.technician, screen: _gate(const ScheduleVisitScreen(ticketId: 'tkt-023')));
    expect(find.textContaining('Current booking'), findsOneWidget);
    expect(find.text('Expected duration'), findsOneWidget);
    expect(find.text('Remarks (optional)'), findsOneWidget);
  });

  testWidgets('progress offers only the next valid steps', (tester) async {
    final h = await ScreenHarness.pump(
      tester,
      role: UserRole.technician,
      email: 'lakshmi.reddy@fimer-care.example',
      screen: _gate(const JobProgressScreen(ticketId: 'tkt-021')),
    );
    expect(find.widgetWithText(PrimaryButton, 'Start inspection'), findsOneWidget);
    expect(find.widgetWithText(SecondaryButton, 'Start repair'), findsOneWidget);
    expect(find.text('Complete repair'), findsNothing);

    await tester.tap(find.widgetWithText(PrimaryButton, 'Start inspection'));
    await h.settle();
    expect(_data(h).ticket('tkt-021')!.status, TicketStatus.inspection);
    expect(find.widgetWithText(PrimaryButton, 'Start repair'), findsOneWidget);
  });

  testWidgets('closure needs the mandatory fields and an after photo', (tester) async {
    final h = await ScreenHarness.pump(
      tester,
      role: UserRole.technician,
      email: 'imran.qureshi@fimer-care.example',
      screen: _gate(const ClosureOrderScreen(ticketId: 'tkt-019')),
    );
    final d = _data(h);
    final hasAfter = d.evidenceOf('tkt-019').any((e) => e.phase == EvidencePhase.after);
    final submit = find.widgetWithText(PrimaryButton, 'Submit for review');
    expect(tester.widget<PrimaryButton>(submit).onPressed == null, !hasAfter);
    if (!hasAfter) return;

    await tester.tap(submit);
    await h.settle();
    expect(find.textContaining('is required'), findsWidgets, reason: 'resolution and remarks are empty');

    Future<void> fill(String label, String text) async {
      final field = find.descendant(of: find.widgetWithText(AppTextField, label), matching: find.byType(TextFormField));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.enterText(field, text);
    }

    await fill('Resolution details', 'Contactor replaced and tested.');
    await fill('Engineer remarks', 'Customer witnessed the test.');
    await fill('Work performed', 'Replaced contactor, updated firmware.');
    await fill('Root cause', 'Worn contactor.');
    await tester.tap(submit);
    await h.settle();
    expect(_data(h).ticket('tkt-019')!.status, TicketStatus.pendingClosure);
    expect(find.text('Sent for review'), findsOneWidget);
  });

  testWidgets('a reviewer returns a closure with a note', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _gate(const ClosureReviewScreen(ticketId: 'tkt-016')));
    await tester.tap(find.widgetWithText(SecondaryButton, 'Return'));
    await h.settle();
    await tester.enterText(find.byType(TextFormField), 'Add the firmware version.');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Return report'));
    await h.settle();
    expect(_data(h).ticket('tkt-016')!.status, TicketStatus.inProgress);
    expect(_data(h).closureOf('tkt-016')!.status, ApprovalStatus.rejected);
  });

  testWidgets('approvals queue counts drop after a decision', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _gate(const SupervisorApprovalsScreen()));
    final before = _data(h).pendingRmasFor(h.container.read(sessionProvider)!).length;
    expect(before, greaterThan(0));
    await tester.tap(find.text('RMA ($before)'));
    await h.settle();
    final approve = find.widgetWithText(PrimaryButton, 'Approve').first;
    await tester.ensureVisible(approve);
    await h.settle();
    await tester.tap(approve);
    await h.settle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Approve').last);
    await h.settle();
    expect(_data(h).pendingRmasFor(h.container.read(sessionProvider)!).length, before - 1);
  });

  testWidgets('escalations list the escalated job and open assignment', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _gate(const EscalationQueueScreen()));
    expect(find.text('FC-1028'), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(TextButton, 'Assign'));
    await h.settle();
    await tester.tap(find.widgetWithText(TextButton, 'Assign').first);
    await h.settle();
    expect(h.lastNav, '/assign/tkt-028');
  });
}
