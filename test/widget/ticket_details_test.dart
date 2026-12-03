import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/features/tickets/presentation/screens/ticket_details_screen.dart';
import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/screen_harness.dart';

Widget _screen(String id) => AppDataGate(child: TicketDetailsScreen(ticketId: id));

void main() {
  testWidgets('client follows a scheduled request and sees only client actions', (tester) async {
    await ScreenHarness.pump(tester, role: UserRole.client, screen: _screen('tkt-023'));

    expect(find.text('FC-1023'), findsOneWidget);
    expect(find.text('Visit scheduled'), findsWidgets);
    // The pending estimate is what needs the client now; chat sits beside it.
    expect(find.widgetWithText(PrimaryButton, 'Review estimate'), findsOneWidget);
    expect(find.byTooltip('Chat'), findsOneWidget);
    expect(find.text('Assign technician'), findsNothing);
    expect(find.text('Field work'), findsNothing);
    for (final tab in ['Overview', 'Work', 'Billing', 'Timeline']) {
      expect(find.widgetWithText(Tab, tab), findsOneWidget);
    }

    await tester.tap(find.widgetWithText(Tab, 'Timeline'));
    await tester.pumpAndSettle();
    expect(find.byType(TimelineWidget), findsOneWidget);
  });

  testWidgets('another client\'s ticket is refused', (tester) async {
    await ScreenHarness.pump(tester, role: UserRole.client, screen: _screen('tkt-022'));
    expect(find.byType(PermissionDeniedState), findsOneWidget);
    expect(find.text('FC-1022'), findsNothing);
  });

  testWidgets('supervisor can assign an escalated, unassigned ticket', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _screen('tkt-028'));
    expect(find.text('Escalated'), findsWidgets);
    expect(find.text('Escalate'), findsNothing, reason: 'already escalated');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Assign technician'));
    await h.settle();
    expect(h.lastNav, '/assign/tkt-028');
  });

  testWidgets('supervisor reviews a closure that is waiting for approval', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _screen('tkt-016'));
    await tester.tap(find.widgetWithText(PrimaryButton, 'Review closure'));
    await h.settle();
    expect(h.lastNav, '/closure/tkt-016');
  });

  testWidgets('technician with a new offer can respond but not schedule yet', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.technician, screen: _screen('tkt-025'));
    expect(find.text('Schedule visit'), findsNothing);
    expect(find.widgetWithText(Tab, 'Billing'), findsNothing, reason: 'technicians do not see billing');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Respond to job'));
    await h.settle();
    expect(h.lastNav, '/job/tkt-025/respond');
  });

  testWidgets('technician on site gets the field work grid', (tester) async {
    final h = await ScreenHarness.pump(
      tester,
      role: UserRole.technician,
      email: 'lakshmi.reddy@fimer-care.example',
      screen: _screen('tkt-021'),
    );
    expect(find.text('Field work'), findsOneWidget);
    await tester.ensureVisible(find.text('Inspection'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inspection'));
    await h.settle();
    expect(h.lastNav, '/job/tkt-021/inspection');
  });

  testWidgets('cancelling a request needs a reason and updates the timeline', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.client, screen: _screen('tkt-029'));
    await tester.tap(find.byTooltip('More actions'));
    await h.settle();
    await tester.tap(find.text('Cancel request'));
    await h.settle();

    // Submitting without a reason keeps the sheet open.
    await tester.tap(find.widgetWithText(PrimaryButton, 'Cancel ticket'));
    await h.settle();
    expect(find.byType(ReasonBottomSheet), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Fixed it ourselves');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Cancel ticket'));
    await h.settle();

    final data = h.container.read(appDataProvider).requireValue;
    expect(data.ticket('tkt-029')!.status, TicketStatus.cancelled);
    expect(data.timelineOf('tkt-029').last.message, contains('Fixed it ourselves'));
    expect(find.text('This request was cancelled. No further work will happen.'), findsOneWidget);
  });

  testWidgets('closed tickets show the work, billing and rating', (tester) async {
    await ScreenHarness.pump(tester, role: UserRole.client, screen: _screen('tkt-001'));
    await tester.tap(find.widgetWithText(Tab, 'Work'));
    await tester.pumpAndSettle();
    expect(find.text('Closure report'), findsOneWidget);
    expect(find.text('Returns (RMA)'), findsNothing, reason: 'returns are internal');
    await tester.tap(find.widgetWithText(Tab, 'Billing'));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentSummaryCard), findsOneWidget);
  });
}
