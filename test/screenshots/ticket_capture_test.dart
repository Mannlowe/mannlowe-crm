// Visual review: CAPTURE=<dir> flutter test test/screenshots/ticket_capture_test.dart
import 'dart:io';

import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/features/tickets/presentation/screens/ticket_details_screen.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/screen_harness.dart';

void main() {
  final dir = Platform.environment['CAPTURE'];

  testWidgets('ticket details', (tester) async {
    Widget screen(String id) => AppDataGate(child: TicketDetailsScreen(ticketId: id));
    var h = await ScreenHarness.pump(tester, role: UserRole.client, screen: screen('tkt-023'), size: const Size(390, 1400));
    await h.screenshot('$dir/ticket_client.png');
    h = await ScreenHarness.pump(tester, role: UserRole.technician, email: 'lakshmi.reddy@fimer-care.example', screen: screen('tkt-021'), size: const Size(390, 1400));
    await h.screenshot('$dir/ticket_tech.png');
    h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: screen('tkt-028'), size: const Size(320, 640));
    await h.screenshot('$dir/ticket_supervisor_small.png');
    h = await ScreenHarness.pump(tester, role: UserRole.client, screen: screen('tkt-001'));
    await tester.tap(find.widgetWithText(Tab, 'Billing'));
    await h.settle();
    await h.screenshot('$dir/ticket_billing.png');
    await tester.tap(find.widgetWithText(Tab, 'Timeline'));
    await h.settle();
    await h.screenshot('$dir/ticket_timeline.png');
  }, skip: dir == null);
}
