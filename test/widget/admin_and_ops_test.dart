import 'package:fimer_care/core/permissions/permission.dart';
import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/features/audit_logs/presentation/screens/audit_log_screen.dart';
import 'package:fimer_care/features/authentication/presentation/screens/admin_users_screen.dart';
import 'package:fimer_care/features/authentication/presentation/screens/user_editor_screen.dart';
import 'package:fimer_care/features/clients/presentation/screens/organization_editor_screen.dart';
import 'package:fimer_care/features/dashboard/presentation/screens/manager_overview_screen.dart';
import 'package:fimer_care/features/dashboard/presentation/screens/supervisor_alerts_screen.dart';
import 'package:fimer_care/features/inventory/presentation/screens/inventory_admin_screen.dart';
import 'package:fimer_care/features/role_management/presentation/screens/role_permissions_screen.dart';
import 'package:fimer_care/features/settings/presentation/screens/categories_screen.dart';
import 'package:fimer_care/features/settings/presentation/screens/demo_control_screen.dart';
import 'package:fimer_care/features/settings/presentation/screens/local_api_console_screen.dart';
import 'package:fimer_care/features/settings/presentation/screens/sla_settings_screen.dart';
import 'package:fimer_care/features/tickets/presentation/screens/manager_jobs_screen.dart';
import 'package:fimer_care/features/tickets/presentation/screens/supervisor_queue_screen.dart';
import 'package:fimer_care/features/workforce/presentation/screens/supervisor_technicians_screen.dart';
import 'package:fimer_care/shared/enums/ticket_enums.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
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

Future<ScreenHarness> _admin(WidgetTester tester, Widget screen) =>
    ScreenHarness.pump(tester, role: UserRole.admin, screen: _gate(screen), size: const Size(390, 1600));

void main() {
  testWidgets('manager overview numbers are derived from the data', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.manager, screen: _gate(const ManagerOverviewScreen()), size: const Size(390, 2400));
    final d = _data(h);
    final stats = d.statsOf(d.ticketsFor(h.container.read(sessionProvider)!));
    final active = tester.widget<MetricCard>(find.widgetWithText(MetricCard, 'Active jobs'));
    expect(active.value, stats.active);
    expect(tester.widget<MetricCard>(find.widgetWithText(MetricCard, 'Unassigned')).value, stats.unassigned);
  });

  testWidgets('manager jobs filters to escalated tickets of their accounts', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.manager, screen: _gate(const ManagerJobsScreen()));
    final d = _data(h);
    final mine = d.ticketsFor(h.container.read(sessionProvider)!);
    final escalated = mine.where((t) => t.escalated && t.status.isActive).length;
    final chips = find.descendant(of: find.byType(FilterChipRow<int>), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(find.textContaining('Escalated ('), 200, scrollable: chips);
    await _tap(tester, h, find.textContaining('Escalated ('));
    expect(find.byType(TicketCard), findsNWidgets(escalated));
  });

  testWidgets('supervisor queue lists unassigned jobs with a suggestion', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _gate(const SupervisorQueueScreen()), size: const Size(390, 1600));
    final d = _data(h);
    final queue = d.unassignedTickets(d.tickets);
    expect(find.byType(TicketCard), findsNWidgets(queue.length));
    expect(find.textContaining('Suggested:'), findsNWidgets(queue.length));
    await _tap(tester, h, find.widgetWithText(TextButton, 'Assign').first);
    expect(h.lastNav, startsWith('/assign/'));
  });

  testWidgets('technician map and alerts render', (tester) async {
    await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _gate(const SupervisorTechniciansScreen()));
    expect(find.text('Demo positions – not real locations'), findsOneWidget);
    final h = await ScreenHarness.pump(tester, role: UserRole.supervisor, screen: _gate(const SupervisorAlertsScreen()), size: const Size(390, 3000));
    expect(find.textContaining('SLA breached ('), findsOneWidget);
    expect(_data(h).tickets.where((t) => t.slaState(_data(h).now) == SlaState.breached && t.status.isActive), isNotEmpty);
  });

  testWidgets('users: search, validation and creating a user', (tester) async {
    final h = await _admin(tester, const AdminUsersScreen());
    await tester.enterText(find.byType(TextField).first, 'amit');
    await h.settle();
    expect(find.text('Amit Desai'), findsOneWidget);
    expect(find.text('Priya Menon'), findsNothing);

    final editor = await _admin(tester, const UserEditorScreen());
    await _tap(tester, editor, find.widgetWithText(PrimaryButton, 'Create user'));
    expect(find.text('Choose at least one role'), findsOneWidget);
    await tester.enterText(_field('Full name'), 'New Engineer');
    await tester.enterText(_field('Email'), 'amit.desai@fimer-care.example');
    await tester.enterText(_field('Mobile'), '+91 90000 12345');
    await _tap(tester, editor, find.widgetWithText(FilterChip, 'Technician'));
    await _tap(tester, editor, find.widgetWithText(PrimaryButton, 'Create user'));
    expect(find.textContaining('already exists'), findsOneWidget);
    await tester.enterText(_field('Email'), 'new.engineer@fimer-care.example');
    await _tap(tester, editor, find.widgetWithText(PrimaryButton, 'Create user'));
    expect(_data(editor).users.any((u) => u.email == 'new.engineer@fimer-care.example'), isTrue);
  });

  testWidgets('a new organisation is validated and saved', (tester) async {
    final h = await _admin(tester, const OrganizationEditorScreen());
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save organisation'));
    expect(find.textContaining('is required'), findsWidgets);
    await tester.enterText(_field('Name'), 'Sunbeam Farms');
    await tester.enterText(_field('City'), 'Nashik');
    await tester.enterText(_field('Address'), 'Plot 12, MIDC, Nashik');
    await tester.enterText(_field('Contact person'), 'Rhea Dsouza');
    await tester.enterText(_field('Contact mobile'), '+91 98111 22233');
    await tester.enterText(_field('Contact email'), 'rhea@sunbeam.example');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save organisation'));
    expect(_data(h).orgs.any((o) => o.name == 'Sunbeam Farms'), isTrue);
  });

  testWidgets('role permissions change after saving', (tester) async {
    final h = await _admin(tester, const RolePermissionsScreen());
    final toggle = find.widgetWithText(SwitchListTile, Permission.viewReports.label);
    await _tap(tester, h, toggle);
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save changes'));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save'));
    expect(_data(h).permissionsOf(UserRole.manager).contains(Permission.viewReports), isFalse);
  });

  testWidgets('audit log is read-only and filterable', (tester) async {
    final h = await _admin(tester, const AuditLogScreen());
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'zzz-nothing');
    await h.settle();
    expect(find.text('No events'), findsOneWidget);
  });

  testWidgets('categories and SLA targets can be edited with validation', (tester) async {
    final h = await _admin(tester, const CategoriesScreen());
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Add category'));
    await tester.enterText(_field('Name'), 'Inverter fault');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save category'));
    expect(find.textContaining('already exists'), findsOneWidget);
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Add category'));
    await tester.enterText(_field('Name'), 'Remote monitoring audit');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save category'));
    expect(_data(h).categories.any((c) => c.name == 'Remote monitoring audit'), isTrue);

    final sla = await _admin(tester, const SlaSettingsScreen());
    await _tap(tester, sla, find.byIcon(Icons.edit_outlined).first);
    await tester.enterText(_field('Resolve within (hours)'), '0');
    await _tap(tester, sla, find.widgetWithText(PrimaryButton, 'Save targets'));
    expect(find.textContaining('positive number'), findsOneWidget);
  });

  testWidgets('inventory stock can be adjusted', (tester) async {
    final h = await _admin(tester, const InventoryAdminScreen());
    final part = (_data(h).parts.toList()..sort((a, b) => a.name.compareTo(b.name))).first;
    await _tap(tester, h, find.text(part.name));
    await tester.enterText(_field('In stock (${part.unit})'), '99');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save part'));
    expect(_data(h).part(part.id)!.stock, 99);
  });

  testWidgets('demo control shows seed volumes and the console sends requests', (tester) async {
    final h = await _admin(tester, const DemoControlScreen());
    await tester.pump(const Duration(milliseconds: 300));
    await h.settle();
    expect(find.text('tickets'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsNothing, reason: 'every seeded volume meets the suggestion');

    final console = await _admin(tester, const LocalApiConsoleScreen());
    await _tap(tester, console, find.widgetWithText(PrimaryButton, 'Send'));
    expect(find.textContaining('200 OK · 30 records'), findsOneWidget);
  });

  testWidgets('non-administrators are refused', (tester) async {
    await ScreenHarness.pump(tester, role: UserRole.manager, screen: _gate(const AuditLogScreen()));
    expect(find.byType(PermissionDeniedState), findsOneWidget);
  });
}
