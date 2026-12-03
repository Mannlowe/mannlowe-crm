class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.sentAt,
    this.readBy = const [],
    this.attachmentId,
    this.isSystem = false,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime sentAt;

  /// User ids that have read the message (the sender counts as having read it).
  final List<String> readBy;

  /// Shared image (metadata lives in attachments).
  final String? attachmentId;

  /// e.g. "Video call ended - 03:12".
  final bool isSystem;

  bool isUnreadFor(String userId) => !isSystem && senderId != userId && !readBy.contains(userId);

  ChatMessage copyWith({List<String>? readBy}) => ChatMessage(
        id: id,
        conversationId: conversationId,
        senderId: senderId,
        text: text,
        sentAt: sentAt,
        readBy: readBy ?? this.readBy,
        attachmentId: attachmentId,
        isSystem: isSystem,
      );
}
