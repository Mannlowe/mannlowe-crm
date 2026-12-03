// Visual review of the remaining screens:
//   CAPTURE=<dir> flutter test test/screenshots/batch2_capture_test.dart
import 'dart:io';

import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/features/authentication/presentation/screens/admin_users_screen.dart';
import 'package:fimer_care/features/chat/presentation/screens/chat_list_screen.dart';
import 'package:fimer_care/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:fimer_care/features/clients/presentation/screens/manager_clients_screen.dart';
import 'package:fimer_care/features/dashboard/presentation/screens/admin_dashboard_screen.dart';
import 'package:fimer_care/features/dashboard/presentation/screens/manager_overview_screen.dart';
import 'package:fimer_care/features/dashboard/presentation/screens/supervisor_overview_screen.dart';
import 'package:fimer_care/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:fimer_care/features/profile/presentation/screens/profile_screen.dart';
import 'package:fimer_care/features/reports/presentation/screens/admin_reports_screen.dart';
import 'package:fimer_care/features/settings/presentation/screens/admin_settings_screen.dart';
import 'package:fimer_care/features/settings/presentation/screens/demo_control_screen.dart';
import 'package:fimer_care/features/tickets/presentation/screens/manager_jobs_screen.dart';
import 'package:fimer_care/features/tickets/presentation/screens/supervisor_queue_screen.dart';
import 'package:fimer_care/features/workforce/presentation/screens/supervisor_technicians_screen.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/screen_harness.dart';

typedef _Shot = (String name, UserRole role, Widget screen, double height);

final _shots = <_Shot>[
  ('mgr_overview', UserRole.manager, const ManagerOverviewScreen(), 2200),
  ('mgr_clients', UserRole.manager, const ManagerClientsScreen(), 844),
  ('mgr_jobs', UserRole.manager, const ManagerJobsScreen(), 844),
  ('sup_overview', UserRole.supervisor, const SupervisorOverviewScreen(), 1800),
  ('sup_queue', UserRole.supervisor, const SupervisorQueueScreen(), 844),
  ('sup_techs', UserRole.supervisor, const SupervisorTechniciansScreen(), 844),
  ('adm_dashboard', UserRole.admin, const AdminDashboardScreen(), 1800),
  ('adm_users', UserRole.admin, const AdminUsersScreen(), 844),
  ('adm_reports', UserRole.admin, const AdminReportsScreen(), 2200),
  ('adm_settings', UserRole.admin, const AdminSettingsScreen(), 1400),
  ('adm_demo', UserRole.admin, const DemoControlScreen(), 1100),
  ('chat_list', UserRole.client, const ChatListScreen(asTab: true), 844),
  ('chat_thread', UserRole.client, const ChatThreadScreen(conversationId: 'cnv-001'), 844),
  ('notifications', UserRole.client, const NotificationsScreen(), 844),
  ('profile', UserRole.client, const ProfileScreen(asTab: true), 1200),
];

void main() {
  final dir = Platform.environment['CAPTURE'];
  for (final (name, role, screen, height) in _shots) {
    testWidgets('capture $name', (tester) async {
      final h = await ScreenHarness.pump(tester, role: role, screen: AppDataGate(child: screen), size: Size(390, height));
      await tester.pump(const Duration(milliseconds: 300));
      await h.settle();
      await h.screenshot('$dir/$name.png');
    }, skip: dir == null);
  }
}
