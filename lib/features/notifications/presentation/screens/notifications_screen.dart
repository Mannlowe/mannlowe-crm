import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/app_notification.dart';

/// In-app notifications (KT 14): unread state, mark as read, tap to open.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _unreadOnly = false;

  /// Where a notification leads (its navigation target).
  String? _target(AppNotification n) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(n.ticketId);
    final visible = ticket != null && d.ticketsFor(s).any((t) => t.id == ticket.id);
    if (n.type == NotificationType.chat) {
      final conversation = d.conversationsFor(s).where((c) => n.ticketId != null && c.ticketId == n.ticketId).firstOrNull;
      return conversation == null ? Routes.chats : Routes.chat(conversation.id);
    }
    if (n.type == NotificationType.assignment && ticket != null && d.pendingAssignmentFor(ticket.id, s.user.id) != null) {
      return Routes.jobRespond(ticket.id);
    }
    if (n.type == NotificationType.inventory && ticket == null && ref.can(Permission.configureInventory)) return Routes.adminInventory;
    return visible ? Routes.ticket(ticket.id) : null;
  }

  Future<void> _open(AppNotification n) async {
    final target = _target(n);
    if (!n.read) {
      await ref.actions.run(context, (s, a) => s.markNotificationsRead.one(n.id, userId: a.user.id));
    }
    if (!mounted) return;
    if (target != null) {
      context.push(target);
    } else {
      FormSheet.show<void>(context, title: n.title, builder: (_) => Text(n.body, style: AppTypography.body));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final all = d.notifications.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final shown = _unreadOnly ? all.where((n) => !n.read).toList() : all;
    final today = shown.where((n) => DateUtils.isSameDay(n.createdAt, d.now)).toList();
    final earlier = shown.where((n) => !DateUtils.isSameDay(n.createdAt, d.now)).toList();

    Widget tile(AppNotification n, int i) => Padding(
          key: ValueKey(n.id),
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: NotificationTile(notification: n, now: d.now, index: i, onTap: () => _open(n)),
        );

    return AppScaffold.list(
      title: 'Notifications',
      subtitle: '${d.unreadNotifications} unread',
      actions: [
        if (d.unreadNotifications > 0)
          TextButton(
            onPressed: () => ref.actions.run(context, (s, a) => s.markNotificationsRead.all(userId: a.user.id), success: 'All caught up'),
            child: const Text('Mark all read'),
          ),
      ],
      children: [
        FilterChipRow<bool>(
          options: const [false, true],
          selected: _unreadOnly,
          onSelected: (v) => setState(() => _unreadOnly = v),
          labelOf: (v) => v ? 'Unread' : 'All',
          countOf: (v) => v ? d.unreadNotifications : all.length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          EmptyStateWidget(icon: Icons.notifications_none_rounded, title: _unreadOnly ? 'You\'re all caught up' : 'No notifications', compact: true),
        if (today.isNotEmpty) const SectionHeader('Today'),
        for (var i = 0; i < today.length; i++) tile(today[i], i),
        if (earlier.isNotEmpty) const SectionHeader('Earlier'),
        for (var i = 0; i < earlier.length; i++) tile(earlier[i], i + today.length),
      ],
    );
  }
}
