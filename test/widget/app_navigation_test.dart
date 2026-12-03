import 'package:fimer_care/app/router/app_router.dart';
import 'package:fimer_care/app/router/role_routes.dart';
import 'package:fimer_care/app/router/routes.dart';
import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _go(AppHarness h, String location) async {
  h.container.read(appRouterProvider).go(location);
  await h.settle();
}

String _location(AppHarness h) => h.container.read(appRouterProvider).routerDelegate.currentConfiguration.uri.path;

void main() {
  // Every role: its own home, every bottom tab opens without errors.
  for (final role in UserRole.values) {
    testWidgets('${role.label}: all five tabs open', (tester) async {
      final h = await AppHarness.launch(tester);
      await h.signInAs(role);
      expect(_location(h), RoleRoutes.homeOf(role));
      final nav = find.byType(NavigationBar);
      expect(nav, findsOneWidget);

      for (final tab in RoleRoutes.tabsOf(role)) {
        await tester.tap(find.descendant(of: nav, matching: find.text(tab.label)));
        await h.settle();
        expect(_location(h), tab.path, reason: tab.label);
        expect(tester.takeException(), isNull, reason: '${role.label} ${tab.label}');
      }
    });
  }

  // Pushed screens each role can reach from its tabs.
  final pushed = <UserRole, List<String>>{
    UserRole.client: [
      Routes.newTicket, Routes.assets, Routes.serviceHistory, Routes.notifications, Routes.invoices, Routes.estimates,
      Routes.payments, Routes.feedbackList, Routes.calls, Routes.chats, Routes.editProfile, Routes.ticket('tkt-023'),
    ],
    UserRole.technician: [
      Routes.workHistory, Routes.team, Routes.notifications, Routes.calls, Routes.profile, Routes.jobProgress('tkt-022'),
      Routes.jobSchedule('tkt-023'), Routes.ticket('tkt-025'),
    ],
    UserRole.manager: [
      Routes.expenseReview, Routes.outstanding, Routes.estimates, Routes.invoices, Routes.payments, Routes.feedbackList,
      Routes.notifications, Routes.team, Routes.client('org-01'), Routes.technician('u-t01'),
    ],
    UserRole.admin: [
      Routes.adminUserNew, Routes.adminUser('u-t01'), Routes.adminRoles, Routes.adminOrganizations, Routes.adminOrganization('org-01'),
      Routes.adminCategories, Routes.adminSla, Routes.adminInventory, Routes.adminBilling, Routes.adminPaymentConfig,
      Routes.adminWorkflow, Routes.adminApiConsole, Routes.adminDemo, Routes.audit, Routes.rmaList, Routes.escalations,
      Routes.outstanding, Routes.notifications, Routes.team,
    ],
    UserRole.supervisor: [
      Routes.escalations, Routes.rmaList, Routes.rma('rma-001'), Routes.assign('tkt-028'), Routes.closureReview('tkt-016'),
      Routes.expenseReview, Routes.notifications, Routes.team,
    ],
  };
  for (final entry in pushed.entries) {
    testWidgets('${entry.key.label}: pushed screens render', (tester) async {
      final h = await AppHarness.launch(tester);
      await h.signInAs(entry.key);
      for (final route in entry.value) {
        h.container.read(appRouterProvider).push(route);
        await h.settle();
        expect(tester.takeException(), isNull, reason: route);
        expect(find.byType(PermissionDeniedState), findsNothing, reason: route);
        h.container.read(appRouterProvider).pop();
        await h.settle();
      }
    });
  }

  testWidgets('role guards: a client cannot open technician or admin areas', (tester) async {
    final h = await AppHarness.launch(tester);
    await h.signInAs(UserRole.client);
    for (final route in [Routes.jobRespond('tkt-025'), Routes.adminUsers, Routes.managerFinance, Routes.audit, Routes.assign('tkt-028')]) {
      await _go(h, route);
      expect(_location(h), Routes.denied, reason: route);
    }
  });

  testWidgets('a multi-role user switches role and navigation follows', (tester) async {
    final h = await AppHarness.launch(tester);
    await h.signInAs(UserRole.manager, email: 'karan.malhotra@fimer-care.example');
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Finance')), findsOneWidget);
    h.container.read(sessionProvider.notifier).switchRole(UserRole.supervisor);
    await h.settle();
    expect(_location(h), Routes.supervisorOverview);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Approvals')), findsOneWidget);
    expect(find.descendant(of: find.byType(NavigationBar), matching: find.text('Finance')), findsNothing);
  });

  testWidgets('signing in through the form reaches the home screen', (tester) async {
    final h = await AppHarness.launch(tester);
    expect(_location(h), Routes.login);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '+91 98200 20000');
    await tester.enterText(fields.at(1), 'wrong-password1');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in'));
    await h.settle();
    expect(find.textContaining('Incorrect email or password'), findsOneWidget);
    await tester.enterText(fields.at(1), 'Demo@123');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in'));
    await h.settle();
    expect(_location(h), Routes.clientHome);
    expect(find.textContaining('Hello, Ananya'), findsOneWidget);
  });

  testWidgets('an expired session returns to sign-in with a notice', (tester) async {
    final h = await AppHarness.launch(tester);
    await h.signInAs(UserRole.admin);
    final services = h.container.read(servicesProvider);
    await services.demo.expireSessions();
    await h.settle();
    expect(_location(h), Routes.login);
    expect(find.textContaining('session has expired'), findsOneWidget);
  });

  testWidgets('demo reset restores data and keeps the user signed in', (tester) async {
    final h = await AppHarness.launch(tester);
    await h.signInAs(UserRole.admin);
    final services = h.container.read(servicesProvider);
    final admin = h.container.read(sessionProvider)!;
    await services.manageUsers.create(actor: admin, name: 'Temp User', email: 'temp@fimer-care.example', phone: '+91 90000 00000', roles: [UserRole.technician]);
    await h.settle();
    expect((await services.users.getAll()).length, 21);
    await services.demo.resetDemoData();
    await h.settle();
    expect(h.container.read(sessionProvider), isNotNull);
    expect(h.container.read(appDataProvider).requireValue.users.length, 20);
    expect(_location(h), Routes.adminDashboard);
  });

  testWidgets('a simulated server error shows a message and retrying works', (tester) async {
    final h = await AppHarness.launch(tester);
    await h.signInAs(UserRole.admin);
    await h.container.read(servicesProvider).demo.failNextSave();
    await _go(h, Routes.adminSettings);
    h.container.read(appRouterProvider).push(Routes.adminWorkflow);
    await h.settle();
    final toggle = find.byType(SwitchListTile).first;
    await tester.tap(toggle);
    await h.settle();
    expect(find.textContaining('simulated'), findsOneWidget);
    await tester.tap(toggle);
    await h.settle();
    expect(h.container.read(appDataProvider).requireValue.workflow.blockDuplicateTickets, isFalse);
  });
}
