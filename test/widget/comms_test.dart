import 'package:fimer_care/core/widgets/widgets.dart';
import 'package:fimer_care/features/chat/presentation/screens/chat_details_screen.dart';
import 'package:fimer_care/features/chat/presentation/screens/chat_list_screen.dart';
import 'package:fimer_care/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:fimer_care/features/chat/presentation/screens/image_viewer_screen.dart';
import 'package:fimer_care/features/chat/presentation/screens/invite_users_screen.dart';
import 'package:fimer_care/features/chat/presentation/screens/new_chat_screen.dart';
import 'package:fimer_care/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:fimer_care/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:fimer_care/features/profile/presentation/screens/profile_screen.dart';
import 'package:fimer_care/features/team/presentation/screens/my_team_screen.dart';
import 'package:fimer_care/features/video_support/presentation/screens/request_call_screen.dart';
import 'package:fimer_care/features/video_support/presentation/screens/video_call_screen.dart';
import 'package:fimer_care/shared/enums/user_role.dart';
import 'package:fimer_care/shared/enums/workflow_enums.dart';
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

Future<ScreenHarness> _client(WidgetTester tester, Widget screen) =>
    ScreenHarness.pump(tester, role: UserRole.client, screen: _gate(screen), size: const Size(390, 1600));

void main() {
  testWidgets('opening a thread marks it read and a sent message updates the list preview', (tester) async {
    final list = await _client(tester, const ChatListScreen());
    final session = list.container.read(sessionProvider)!;
    final conversations = _data(list).conversationsFor(session);
    expect(conversations, isNotEmpty);
    final target = conversations.firstWhere((c) => _data(list).unreadCount(c.id, session.user.id) > 0, orElse: () => conversations.first);
    expect(find.text(target.title), findsOneWidget);

    final h = await _client(tester, ChatThreadScreen(conversationId: target.id));
    await tester.pump(const Duration(milliseconds: 100));
    await h.settle();
    expect(_data(h).unreadCount(target.id, session.user.id), 0);

    await tester.enterText(find.byType(TextField), 'On my way to the plant room');
    await _tap(tester, h, find.byTooltip('Send'));
    expect(find.text('On my way to the plant room'), findsOneWidget);
    expect(_data(h).lastMessage(target.id)!.text, 'On my way to the plant room');
  });

  testWidgets('starting a chat needs a participant', (tester) async {
    final h = await _client(tester, const NewChatScreen());
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Start chat'));
    expect(find.text('Choose at least one person'), findsOneWidget);
    await _tap(tester, h, find.text('Neha Gupta'));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Start chat'));
    expect(h.lastNav, startsWith('/chat/'));
  });

  testWidgets('invite people into a chat; delete is offered only to its starter', (tester) async {
    final probe = await _client(tester, const ChatListScreen());
    final session = probe.container.read(sessionProvider)!;
    final mine = _data(probe).conversationsFor(session).first;

    final h = await _client(tester, InviteUsersScreen(conversationId: mine.id));
    final box = find.byType(CheckboxListTile).first;
    await _tap(tester, h, box);
    final before = _data(h).conversationsFor(session).firstWhere((c) => c.id == mine.id).participantIds.length;
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Invite 1'));
    expect(_data(h).conversationsFor(session).firstWhere((c) => c.id == mine.id).participantIds.length, before + 1);

    final details = await _client(tester, ChatDetailsScreen(conversationId: mine.id));
    final canDelete = mine.createdBy == session.user.id;
    expect(find.widgetWithText(SecondaryButton, 'Delete conversation'), canDelete ? findsOneWidget : findsNothing);
    expect(find.text('Shared images'), findsOneWidget);
    expect(details.lastNav, isNull);
  });

  testWidgets('an attachment opens in the image viewer', (tester) async {
    final probe = await _client(tester, const ChatListScreen());
    final attachment = _data(probe).attachments.first;
    await _client(tester, ImageViewerScreen(attachmentId: attachment.id));
    expect(find.text(attachment.name), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('notifications deep-link and can all be marked read', (tester) async {
    final h = await _client(tester, const NotificationsScreen());
    expect(_data(h).unreadNotifications, greaterThan(0));
    final withTicket = (_data(h).notifications.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
        .firstWhere((n) => n.ticketId != null && n.type != NotificationType.chat);
    await _tap(tester, h, find.byWidgetPredicate((w) => w is NotificationTile && w.notification.id == withTicket.id));
    expect(h.lastNav, '/ticket/${withTicket.ticketId}');

    final again = await _client(tester, const NotificationsScreen());
    await _tap(tester, again, find.widgetWithText(TextButton, 'Mark all read'));
    expect(_data(again).unreadNotifications, 0);
    await _tap(tester, again, find.textContaining('Unread ('));
    expect(find.text('You\'re all caught up'), findsOneWidget);
  });

  testWidgets('profile lists role-appropriate actions and edits are saved', (tester) async {
    await _client(tester, const ProfileScreen());
    expect(find.text('Service history'), findsOneWidget);
    expect(find.text('My team'), findsOneWidget);
    expect(find.text('Switch role'), findsNothing);

    final h = await _client(tester, const EditProfileScreen());
    await tester.enterText(_field('Full name'), 'A');
    await tester.enterText(_field('Phone'), '12');
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save changes'));
    expect(find.textContaining('valid mobile'), findsOneWidget);
    await tester.enterText(_field('Full name'), 'Ananya R. Rao');
    await tester.enterText(_field('Phone'), '+91 98200 20000');
    await _tap(tester, h, find.text('Change photo'));
    await _tap(tester, h, find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Photo 4'));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Save changes'));
    final me = _data(h).user('u-c01')!;
    expect(me.name, 'Ananya R. Rao');
    expect(me.photoSeed, 3);
  });

  testWidgets('my team shows the lead and teammates for a technician', (tester) async {
    final h = await ScreenHarness.pump(tester, role: UserRole.technician, screen: _gate(const MyTeamScreen()), size: const Size(390, 1600));
    expect(find.textContaining('Team lead'), findsOneWidget);
    await _tap(tester, h, find.byType(AppCard).first);
    expect(find.widgetWithText(PrimaryButton, 'Chat'), findsOneWidget);
  });

  testWidgets('a video call is requested, and a scheduled one can be joined and ended', (tester) async {
    final h = await _client(tester, const RequestCallScreen(ticketId: 'tkt-029'));
    await _tap(tester, h, find.widgetWithText(PrimaryButton, 'Send request'));
    expect(find.text('Pick a time in the future'), findsOneWidget);

    final probe = await _client(tester, const ChatListScreen());
    final scheduled = _data(probe).calls.where((c) => c.status == CallStatus.scheduled).toList();
    if (scheduled.isEmpty) return;
    final owner = _data(probe).user(scheduled.first.requestedBy)!;
    final call = await ScreenHarness.pump(tester, role: owner.primaryRole, email: owner.email, screen: _gate(VideoCallScreen(callId: scheduled.first.id)));
    await _tap(tester, call, find.widgetWithText(PrimaryButton, 'Join call'));
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('Connected'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.call_end_rounded));
    await call.settle();
    expect(_data(call).calls.firstWhere((c) => c.id == scheduled.first.id).status, CallStatus.completed);
  });
}
