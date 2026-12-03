import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/conversation.dart';

enum _Filter {
  all('All'),
  unread('Unread'),
  tickets('Ticket chats');

  const _Filter(this.label);
  final String label;
}

/// Conversations, newest first (KT 7.10 / 8.13).
class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key, this.asTab = false});

  /// True when shown as a bottom-navigation tab (with the app header), false when pushed.
  final bool asTab;

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  String _query = '';
  _Filter _filter = _Filter.all;

  Future<void> _delete(Conversation c) async {
    final ok = await ConfirmationBottomSheet.show(
      context,
      title: 'Delete this conversation?',
      message: '"${c.title}" and its messages are removed for everyone.',
      confirmLabel: 'Delete chat',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (ok && mounted) {
      await ref.actions.run(context, (s, a) => s.deleteConversation(actor: a, conversation: c), success: 'Conversation deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final all = d.conversationsFor(s);
    final q = _query.trim().toLowerCase();
    final shown = all.where((c) {
      if (_filter == _Filter.unread && d.unreadCount(c.id, s.user.id) == 0) return false;
      if (_filter == _Filter.tickets && c.ticketId == null) return false;
      if (q.isEmpty) return true;
      final names = c.participantIds.map(d.userName).join(' ');
      return '${c.title} $names ${d.lastMessage(c.id)?.text ?? ''}'.toLowerCase().contains(q);
    }).toList();

    final children = <Widget>[
      SearchField(hint: 'Search chats', onChanged: (v) => setState(() => _query = v)),
      const SizedBox(height: AppSpacing.md),
      FilterChipRow<_Filter>(options: _Filter.values, selected: _filter, onSelected: (f) => setState(() => _filter = f), labelOf: (f) => f.label),
      const SizedBox(height: AppSpacing.md),
      if (shown.isEmpty)
        EmptyStateWidget(
          icon: Icons.forum_outlined,
          title: all.isEmpty ? 'No conversations yet' : 'Nothing here',
          message: all.isEmpty ? 'Chat with your service team from any ticket.' : null,
          actionLabel: all.isEmpty ? 'Start a chat' : null,
          onAction: all.isEmpty ? () => context.push(Routes.newChat) : null,
        )
      else
        for (var i = 0; i < shown.length; i++)
          Padding(
            key: ValueKey(shown[i].id),
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: GestureDetector(
              onLongPress: shown[i].createdBy == s.user.id ? () => _delete(shown[i]) : null,
              child: ConversationTile(
                conversation: shown[i],
                data: d,
                viewerId: s.user.id,
                index: i,
                onTap: () => context.push(Routes.chat(shown[i].id)),
              ),
            ),
          ),
      const SizedBox(height: 72),
    ];
    final fab = FloatingActionButton.extended(
      onPressed: () => context.push(Routes.newChat),
      icon: const Icon(Icons.add_comment_outlined),
      label: const Text('New chat'),
    );
    return widget.asTab
        ? TabPage(title: 'Chat', subtitle: '${d.totalUnreadChat(s)} unread', floatingActionButton: fab, children: children)
        : AppScaffold.list(title: 'Chat', floatingActionButton: fab, children: children);
  }
}
