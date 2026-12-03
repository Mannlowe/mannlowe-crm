import '../../domain/entities/chat_message.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_remote_datasource.dart';

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl(this._ds);
  final ChatRemoteDataSource _ds;

  @override
  Future<List<Conversation>> getConversations() => _ds.conversations.list();
  @override
  Future<Conversation> createConversation(Conversation c) => _ds.conversations.create(c);
  @override
  Future<Conversation> updateConversation(Conversation c) => _ds.conversations.update(c.id, c);

  @override
  Future<void> deleteConversation(String id) async {
    for (final m in await _ds.messages.list(where: {'conversationId': id})) {
      await _ds.messages.remove(m.id);
    }
    await _ds.conversations.remove(id);
  }

  @override
  Future<List<ChatMessage>> getMessages({String? conversationId}) =>
      _ds.messages.list(where: {'conversationId': ?conversationId});
  @override
  Future<ChatMessage> send(ChatMessage m) => _ds.messages.create(m);
  @override
  Future<ChatMessage> updateMessage(ChatMessage m) => _ds.messages.update(m.id, m);
}
