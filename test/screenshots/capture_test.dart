// Visual review helper: `CAPTURE=<dir> flutter test test/screenshots/capture_test.dart`
// writes a PNG per screen into <dir>. Skipped in normal runs.
import 'dart:io';

import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/providers/app_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  final dir = Platform.environment['CAPTURE'];
  testWidgets('capture auth + role homes', (tester) async {
    final h = await AppHarness.launch(tester);
    await tester.pump(const Duration(seconds: 2));
    await h.settle();
    await h.screenshot('$dir/00_login.png');
    for (final role in UserRole.values) {
      await h.signInAs(role);
      await h.screenshot('$dir/10_home_${role.name}.png');
      await h.container.read(sessionProvider.notifier).signOut();
      await h.settle();
    }
  }, skip: dir == null);
}
