import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../features/chat/domain/entities/chat_message.dart';
import '../../features/chat/domain/entities/conversation.dart';
import '../../features/notifications/domain/entities/app_notification.dart';
import '../../features/tickets/domain/entities/attachment.dart';
import '../../shared/models/app_data.dart';
import '../extensions/formatters.dart';
import 'app_card.dart';
import 'attachment_widgets.dart';
import 'category_icons.dart';
import 'motion.dart';
import 'user_avatar.dart';

/// One message in a thread. System messages render as a centred note.
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.senderName,
    this.attachment,
    this.showSender = true,
    this.onImageTap,
  });

  final ChatMessage message;
  final bool isMine;
  final String senderName;
  final Attachment? attachment;
  final bool showSender;
  final VoidCallback? onImageTap;

  @override
  Widget build(BuildContext context) {
    if (message.isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: AppColors.neutralSoft, borderRadius: AppRadius.pillBorder),
            child: Text(message.text, style: AppTypography.caption.copyWith(fontSize: 12), textAlign: TextAlign.center),
          ),
        ),
      );
    }
    final bubbleColor = isMine ? AppColors.primary : AppColors.surface;
    final textColor = isMine ? Colors.white : AppColors.textMain;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMine) ...[UserAvatar(name: senderName, size: 28), const SizedBox(width: 8)],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.74),
              child: Column(
                crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  if (!isMine && showSender)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 2),
                      child: Text(senderName, style: AppTypography.label.copyWith(fontSize: 11.5)),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: bubbleColor,
                      border: isMine ? null : Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isMine ? 16 : 4),
                        bottomRight: Radius.circular(isMine ? 4 : 16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (attachment != null)
                          Padding(
                            padding: EdgeInsets.only(bottom: message.text.isEmpty ? 0 : 8),
                            child: GestureDetector(
                              onTap: onImageTap,
                              child: SizedBox(width: 200, child: Hero(tag: 'att-${attachment!.id}', child: MockImage(seed: attachment!.seed, aspectRatio: 4 / 3))),
                            ),
                          ),
                        if (message.text.isNotEmpty) Text(message.text, style: AppTypography.body.copyWith(color: textColor)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                    child: Text(message.sentAt.timeLabel, style: AppTypography.caption.copyWith(fontSize: 10.5)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Conversation row: avatar, title, last message preview, time and unread count.
class ConversationTile extends StatelessWidget {
  const ConversationTile({super.key, required this.conversation, required this.data, required this.viewerId, this.onTap, this.index = 0});

  final Conversation conversation;
  final AppData data;
  final String viewerId;
  final VoidCallback? onTap;
  final int index;

  @override
  Widget build(BuildContext context) {
    final last = data.lastMessage(conversation.id);
    final unread = data.unreadCount(conversation.id, viewerId);
    final preview = last == null
        ? 'No messages yet'
        : '${last.senderId == viewerId ? 'You' : data.userName(last.senderId).split(' ').first}: ${last.text.isEmpty ? 'Photo' : last.text}';
    return FadeSlideIn(
      index: index,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.md + 2),
        child: Row(
          children: [
            UserAvatar(name: conversation.title, size: 44),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(conversation.title, style: unread > 0 ? AppTypography.heading : AppTypography.bodyStrong, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    preview,
                    style: AppTypography.caption.copyWith(fontSize: 13, color: unread > 0 ? AppColors.textMain : AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (last != null) Text(last.sentAt.relativeTo(data.now), style: AppTypography.caption.copyWith(fontSize: 11.5)),
                const SizedBox(height: 4),
                if (unread > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: AppRadius.pillBorder),
                    child: Text('$unread', style: AppTypography.label.copyWith(color: Colors.white, fontSize: 11)),
                  )
                else
                  const SizedBox(height: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Notification row with a type icon and an unread dot.
class NotificationTile extends StatelessWidget {
  const NotificationTile({super.key, required this.notification, required this.now, this.onTap, this.index = 0});

  final AppNotification notification;
  final DateTime now;
  final VoidCallback? onTap;
  final int index;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return FadeSlideIn(
      index: index,
      child: AppCard(
        onTap: onTap,
        color: n.read ? AppColors.surface : AppColors.primarySoft.withValues(alpha: 0.55),
        padding: const EdgeInsets.all(AppSpacing.md + 2),
        semanticLabel: '${n.read ? '' : 'Unread. '}${n.title}',
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconWell(notificationIcon(n.type)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(n.title, style: n.read ? AppTypography.bodyStrong : AppTypography.heading.copyWith(fontSize: 14.5), maxLines: 2, overflow: TextOverflow.ellipsis)),
                      if (!n.read) Container(width: 9, height: 9, margin: const EdgeInsets.only(left: 8), decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(n.body, style: AppTypography.caption.copyWith(fontSize: 13), maxLines: 3, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(n.createdAt.relativeTo(now), style: AppTypography.caption.copyWith(fontSize: 11.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
