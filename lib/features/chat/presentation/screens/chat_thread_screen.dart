import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../../tickets/domain/usecases/save_attachments.dart';
import '../../domain/entities/conversation.dart';

/// Messages of one conversation with a text + image composer.
class ChatThreadScreen extends ConsumerStatefulWidget {
  const ChatThreadScreen({super.key, required this.conversationId});
  final String conversationId;

  @override
  ConsumerState<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends ConsumerState<ChatThreadScreen> {
  final _text = TextEditingController();
  AttachmentDraft? _attachment;
  bool _sending = false;
  bool _marking = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Conversation? get _conversation =>
      ref.data.conversationsFor(ref.session).where((c) => c.id == widget.conversationId).firstOrNull;

  /// Marks everything read when the thread is shown (and when new messages land).
  void _markRead() {
    final userId = ref.session.user.id;
    if (_marking || ref.data.unreadCount(widget.conversationId, userId) == 0) return;
    _marking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await ref.services.markConversationRead(conversationId: widget.conversationId, userId: userId);
      } catch (_) {
        // Not critical: the badge stays until the next successful read.
      } finally {
        _marking = false;
      }
    });
  }

  Future<void> _send() async {
    final conversation = _conversation;
    if (conversation == null || _sending) return;
    if (_text.text.trim().isEmpty && _attachment == null) return;
    setState(() => _sending = true);
    final ok = await ref.actions.run(
      context,
      (s, a) => s.sendMessage(actor: a, conversation: conversation, text: _text.text, attachment: _attachment),
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (ok) {
        _text.clear();
        _attachment = null;
      }
    });
  }

  Future<void> _attach() async {
    final picked = await AttachmentPickerSheet.show(context, title: 'Share an image');
    if (picked != null && picked.isNotEmpty && mounted) setState(() => _attachment = picked.first);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final conversation = _conversation;
    if (conversation == null) {
      return const AppScaffold(title: 'Chat', body: EmptyStateWidget(icon: Icons.forum_outlined, title: 'Conversation not found'));
    }
    _markRead();
    final messages = d.messagesOf(conversation.id).reversed.toList();
    final ticket = d.ticket(conversation.ticketId);
    final others = conversation.participantIds.where((id) => id != s.user.id).map(d.userName).join(', ');

    return AppScaffold(
      title: conversation.title,
      subtitle: others,
      actions: [IconButton(tooltip: 'Chat details', icon: const Icon(Icons.info_outline_rounded), onPressed: () => context.push(Routes.chatDetails(conversation.id)))],
      body: Column(
        children: [
          if (ticket != null)
            Material(
              color: AppColors.primarySoft,
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.confirmation_number_outlined, color: AppColors.primary),
                title: Text('${ticket.number} · ${ticket.status.label}', style: AppTypography.bodyStrong),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(Routes.ticket(ticket.id)),
              ),
            ),
          Expanded(
            child: messages.isEmpty
                ? const EmptyStateWidget(icon: Icons.chat_bubble_outline_rounded, title: 'Say hello', message: 'No messages yet.')
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: messages.length,
                    itemBuilder: (context, i) {
                      final m = messages[i];
                      final older = i + 1 < messages.length ? messages[i + 1] : null;
                      final newDay = older == null || !DateUtils.isSameDay(older.sentAt, m.sentAt);
                      final attachment = d.attachment(m.attachmentId);
                      return Column(
                        children: [
                          if (newDay)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                              child: Text(m.sentAt.dateLabel, style: AppTypography.caption),
                            ),
                          ChatMessageBubble(
                            message: m,
                            isMine: m.senderId == s.user.id,
                            senderName: d.userName(m.senderId),
                            attachment: attachment,
                            showSender: conversation.participantIds.length > 2 && (older == null || older.senderId != m.senderId),
                            onImageTap: attachment == null ? null : () => context.push(Routes.image(attachment.id)),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_attachment != null)
            Row(
              children: [
                const Icon(Icons.image_outlined, size: 18, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(_attachment!.name, style: AppTypography.caption, overflow: TextOverflow.ellipsis)),
                IconButton(tooltip: 'Remove image', icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => setState(() => _attachment = null)),
              ],
            ),
          Row(
            children: [
              AppIconButton(icon: Icons.attach_file_rounded, tooltip: 'Attach image', onPressed: _attach),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(hintText: 'Type a message', isDense: true),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.filled(
                tooltip: 'Send',
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
