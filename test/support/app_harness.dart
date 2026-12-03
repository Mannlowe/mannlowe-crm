import 'dart:io';
import 'dart:ui' as ui;

import 'package:fimer_care/app/app.dart';
import 'package:fimer_care/core/network/api_client.dart';
import 'package:fimer_care/core/utils/clock.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/fixtures/local_api/local_backend.dart';
import 'package:fimer_care/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fonts.dart';

/// Email of a seeded demo user per role (all share the demo password).
const demoEmail = {
  UserRole.client: 'ananya.rao@client.example',
  UserRole.manager: 'priya.menon@fimer-care.example',
  UserRole.admin: 'rahul.verma@fimer-care.example',
  UserRole.supervisor: 'neha.gupta@fimer-care.example',
  UserRole.technician: 'amit.desai@fimer-care.example',
};

/// Runs the real app (router, providers, local API serving the JSON seed)
/// inside a widget test: no sockets, no latency, a fixed demo clock.
class AppHarness {
  AppHarness._(this.tester, this.backend, this.api, this._shot);

  final WidgetTester tester;
  final LocalBackend backend;
  final ApiClient api;
  final GlobalKey _shot;

  ProviderContainer get container => ProviderScope.containerOf(tester.element(find.byType(FimerCareApp)));

  /// Boots the app on a phone-sized surface and waits for the splash to finish.
  static Future<AppHarness> launch(WidgetTester tester, {Size size = const Size(390, 844), bool reduceMotion = true}) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    if (reduceMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true, reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(loadTestFonts);
    final backend = (await tester.runAsync(
      () => LocalBackend.start(
        readAsset: (path) => File(path).readAsString(),
        preferLoopback: false,
        latency: Duration.zero,
      ),
    ))!;
    final api = ApiClient(baseUri: backend.baseUri, httpClient: backend.client);
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          apiClientProvider.overrideWithValue(api),
          localBackendProvider.overrideWithValue(backend),
          clockProvider.overrideWithValue(FixedClock(kDemoEpoch)),
        ],
        child: RepaintBoundary(key: key, child: const FimerCareApp()),
      ),
    );
    final harness = AppHarness._(tester, backend, api, key);
    addTearDown(() async => tester.runAsync(backend.close));
    await tester.pump(const Duration(milliseconds: 400));
    await harness.settle();
    return harness;
  }

  /// Pumps until animations and pending microtasks finish.
  Future<void> settle() => tester.pumpAndSettle(const Duration(milliseconds: 50), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10));

  /// Signs in through the provider (same code path as the login form) and settles.
  Future<void> signInAs(UserRole role, {String? email}) async {
    final future = container.read(sessionProvider.notifier).signIn(email ?? demoEmail[role]!, 'Demo@123');
    await settle();
    await future;
    final session = container.read(sessionProvider)!;
    if (session.activeRole != role) container.read(sessionProvider.notifier).switchRole(role);
    await settle();
  }

  /// Saves what is on screen as a PNG (for visual review).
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
