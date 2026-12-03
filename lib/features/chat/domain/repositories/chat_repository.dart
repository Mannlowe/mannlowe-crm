import '../entities/chat_message.dart';
import '../entities/conversation.dart';

abstract interface class ChatRepository {
  Future<List<Conversation>> getConversations();
  Future<Conversation> createConversation(Conversation conversation);
  Future<Conversation> updateConversation(Conversation conversation);

  /// Removes the conversation and all its messages.
  Future<void> deleteConversation(String id);

  Future<List<ChatMessage>> getMessages({String? conversationId});
  Future<ChatMessage> send(ChatMessage message);
  Future<ChatMessage> updateMessage(ChatMessage message);
}
