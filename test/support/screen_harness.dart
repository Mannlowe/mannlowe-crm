import 'dart:io';
import 'dart:ui' as ui;

import 'package:fimer_care/app/theme/app_theme.dart';
import 'package:fimer_care/core/network/api_client.dart';
import 'package:fimer_care/core/utils/clock.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/fixtures/local_api/local_backend.dart';
import 'package:fimer_care/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'app_harness.dart' show demoEmail;
import 'fonts.dart';

/// Renders ONE screen against the real local API + JSON seed, signed in as a
/// demo user - without the app router, so a screen can be built and tested
/// before (or independently of) every other screen.
///
/// Navigation: any `context.push/go` to a path other than the screen itself
/// lands on a placeholder showing `NAV:<location>` - assert on that text.
///
/// ```dart
/// testWidgets('shows my tickets', (tester) async {
///   final h = await ScreenHarness.pump(tester, role: UserRole.client, screen: const AppDataGate(child: ClientTicketsScreen()));
///   expect(find.text('FC-1001'), findsWidgets);
///   await h.screenshot('/tmp/x.png');
/// });
/// ```
class ScreenHarness {
  ScreenHarness._(this.tester, this.container, this.backend, this._shot, this.router);

  final WidgetTester tester;
  final ProviderContainer container;
  final LocalBackend backend;
  final GlobalKey _shot;
  final GoRouter router;

  /// Last location pushed that the harness does not know (what the screen navigated to).
  String? get lastNav {
    final f = find.textContaining('NAV:');
    if (f.evaluate().isEmpty) return null;
    return (tester.widget<Text>(f.first).data ?? '').substring(4);
  }

  static Future<ScreenHarness> pump(
    WidgetTester tester, {
    required UserRole role,
    required Widget screen,
    String? email,
    Size size = const Size(390, 844),
    bool reduceMotion = true,
  }) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    if (reduceMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true, reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    await tester.runAsync(loadTestFonts);
    final backend = (await tester.runAsync(
      () => LocalBackend.start(readAsset: (p) => File(p).readAsString(), preferLoopback: false, latency: Duration.zero),
    ))!;
    addTearDown(() async => tester.runAsync(backend.close));
    final api = ApiClient(baseUri: backend.baseUri, httpClient: backend.client);
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        localBackendProvider.overrideWithValue(backend),
        clockProvider.overrideWithValue(FixedClock(kDemoEpoch)),
      ],
    );
    addTearDown(container.dispose);

    await tester.runAsync(() => container.read(sessionProvider.notifier).signIn(email ?? demoEmail[role]!, 'Demo@123'));
    if (container.read(sessionProvider)!.activeRole != role) container.read(sessionProvider.notifier).switchRole(role);

    final router = GoRouter(
      initialLocation: '/__screen',
      routes: [GoRoute(path: '/__screen', builder: (_, _) => screen)],
      errorBuilder: (_, state) => Scaffold(appBar: AppBar(), body: Center(child: Text('NAV:${state.uri}'))),
    );
    addTearDown(router.dispose);
    final key = GlobalKey();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(key: key, child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router, debugShowCheckedModeBanner: false)),
      ),
    );
    final h = ScreenHarness._(tester, container, backend, key, router);
    await h.settle();
    return h;
  }

  Future<void> settle() => tester.pumpAndSettle(const Duration(milliseconds: 50), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10));

  /// Saves what is on screen as a PNG for visual review.
  Future<void> screenshot(String path) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shot));
    final bytes = await tester.runAsync(() async {
      final ui.Image image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
  }
}
