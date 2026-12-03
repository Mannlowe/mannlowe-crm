// Visual review helper for individual screens:
//   CAPTURE=<dir> flutter test test/screenshots/screen_capture_test.dart
import 'dart:io';

import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/features/dashboard/presentation/screens/client_home_screen.dart';
import 'package:fimer_care/features/tickets/presentation/screens/client_tickets_screen.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/screen_harness.dart';

void main() {
  final dir = Platform.environment['CAPTURE'];

  testWidgets('client home + tickets', (tester) async {
    var h = await ScreenHarness.pump(tester, role: UserRole.client, screen: const AppDataGate(child: ClientHomeScreen()));
    await h.screenshot('$dir/20_client_home.png');
    h = await ScreenHarness.pump(tester, role: UserRole.client, screen: const AppDataGate(child: ClientTicketsScreen()));
    await h.screenshot('$dir/21_client_tickets.png');
  }, skip: dir == null);
}
