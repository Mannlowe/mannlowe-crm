import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/conversation.dart';
import '../models/chat_json.dart';

class ChatRemoteDataSource {
  ChatRemoteDataSource(ApiClient api)
      : conversations = RemoteCollection(api, 'conversations', decode: ConversationJson.decode, encode: ConversationJson.encode),
        messages = RemoteCollection(api, 'messages', decode: ChatMessageJson.decode, encode: ChatMessageJson.encode);
  final RemoteCollection<Conversation> conversations;
  final RemoteCollection<ChatMessage> messages;
}
