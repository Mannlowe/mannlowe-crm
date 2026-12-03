import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/conversation.dart';

/// Participants, linked ticket, shared images, invite and delete.
class ChatDetailsScreen extends ConsumerWidget {
  const ChatDetailsScreen({super.key, required this.conversationId});
  final String conversationId;

  Future<void> _delete(BuildContext context, WidgetRef ref, Conversation c) async {
    final ok = await ConfirmationBottomSheet.show(
      context,
      title: 'Delete this conversation?',
      message: 'Messages are removed for everyone.',
      confirmLabel: 'Delete chat',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok || !context.mounted) return;
    final home = ref.session.activeRole == UserRole.client ? Routes.clientChat : Routes.chats;
    final done = await ref.actions.run(context, (s, a) => s.deleteConversation(actor: a, conversation: c), success: 'Conversation deleted');
    if (done && context.mounted) context.go(home);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final c = d.conversationsFor(s).where((x) => x.id == conversationId).firstOrNull;
    if (c == null) {
      return const AppScaffold(title: 'Chat details', body: EmptyStateWidget(title: 'Conversation not found'));
    }
    final ticket = d.ticket(c.ticketId);
    final media = d.messagesOf(c.id).map((m) => d.attachment(m.attachmentId)).nonNulls.toList();
    final canDelete = c.createdBy == s.user.id || s.activeRole == UserRole.admin;

    return AppScaffold.list(
      title: 'Chat details',
      subtitle: c.title,
      bottomBar: canDelete ? SecondaryButton(label: 'Delete conversation', destructive: true, icon: Icons.delete_outline_rounded, onPressed: () => _delete(context, ref, c)) : null,
      children: [
        SectionHeader('Participants (${c.participantIds.length})', actionLabel: 'Invite', onAction: () => context.push(Routes.chatInvite(c.id))),
        for (final id in c.participantIds)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: UserAvatar(name: d.userName(id), seed: d.user(id)?.photoSeed),
            title: Text(d.userName(id), style: AppTypography.bodyStrong),
            subtitle: Text(d.user(id)?.roles.map((r) => r.label).join(', ') ?? '', style: AppTypography.caption),
            trailing: id == c.createdBy ? const StatusBadge('Started chat', tone: BadgeTone.neutral, dense: true) : null,
          ),
        if (ticket != null) ...[
          const SectionHeader('Linked ticket'),
          ActionTile(
            icon: Icons.confirmation_number_outlined,
            title: '${ticket.number} · ${ticket.title}',
            subtitle: ticket.status.label,
            onTap: () => context.push(Routes.ticket(ticket.id)),
          ),
        ],
        const SectionHeader('Shared images'),
        if (media.isEmpty)
          const Text('No images shared yet.', style: AppTypography.caption)
        else
          AttachmentGrid(items: [for (final a in media) AttachmentView.fromAttachment(a)], onTap: (v) => context.push(Routes.image(v.id!))),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
