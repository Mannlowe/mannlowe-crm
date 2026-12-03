import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/conversation.dart';

abstract final class ConversationJson {
  static Conversation decode(Json j) => Conversation(
        id: j['id'] as String,
        title: j['title'] as String,
        participantIds: [for (final p in j['participantIds'] as List) p as String],
        createdBy: j['createdBy'] as String,
        ticketId: j['ticketId'] as String?,
      );

  static Json encode(Conversation c) => {
        'id': c.id,
        'title': c.title,
        'participantIds': c.participantIds,
        'createdBy': c.createdBy,
        'ticketId': c.ticketId,
      };
}

abstract final class ChatMessageJson {
  static ChatMessage decode(Json j) => ChatMessage(
        id: j['id'] as String,
        conversationId: j['conversationId'] as String,
        senderId: j['senderId'] as String,
        text: j['text'] as String,
        sentAt: dateOf(j['sentAt']),
        readBy: [for (final r in (j['readBy'] as List? ?? const [])) r as String],
        attachmentId: j['attachmentId'] as String?,
        isSystem: (j['isSystem'] as bool?) ?? false,
      );

  static Json encode(ChatMessage m) => {
        'id': m.id,
        'conversationId': m.conversationId,
        'senderId': m.senderId,
        'text': m.text,
        'sentAt': m.sentAt.toIso8601String(),
        'readBy': m.readBy,
        'attachmentId': m.attachmentId,
        'isSystem': m.isSystem,
      };
}
