import '../../../../core/errors/failures.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../tickets/domain/usecases/save_attachments.dart';
import '../entities/chat_message.dart';
import '../entities/conversation.dart';
import '../repositories/chat_repository.dart';

/// Sends a text and/or image message, marks it read for the sender and
/// notifies the other participants.
class SendMessage {
  SendMessage(this._repo, this._saveAttachments, this._notify, this._clock, this._uow);
  final ChatRepository _repo;
  final SaveAttachments _saveAttachments;
  final NotifyUsers _notify;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<ChatMessage> call({
    required Session actor,
    required Conversation conversation,
    String text = '',
    AttachmentDraft? attachment,
  }) async {
    if (text.trim().isEmpty && attachment == null) throw const ValidationFailure('Type a message first.');
    if (!conversation.participantIds.contains(actor.user.id)) {
      throw const RuleViolation('You are not part of this conversation.');
    }
    return _uow.run(() async {
      String? attachmentId;
      final now = _clock.now();
      final message = await _repo.send(ChatMessage(
        id: '',
        conversationId: conversation.id,
        senderId: actor.user.id,
        text: text.trim(),
        sentAt: now,
        readBy: [actor.user.id],
      ));
      if (attachment != null) {
        final saved = await _saveAttachments(
          uploadedBy: actor.user.id,
          ownerType: AttachmentOwner.message,
          ownerId: message.id,
          ticketId: conversation.ticketId,
          drafts: [attachment],
        );
        attachmentId = saved.first.id;
        await _repo.updateMessage(ChatMessage(
          id: message.id,
          conversationId: message.conversationId,
          senderId: message.senderId,
          text: message.text,
          sentAt: message.sentAt,
          readBy: message.readBy,
          attachmentId: attachmentId,
        ));
      }
      await _notify(
        userIds: conversation.participantIds.where((id) => id != actor.user.id),
        type: NotificationType.chat,
        title: '${actor.user.name} in ${conversation.title}',
        body: text.trim().isEmpty ? 'Sent an image' : text.trim(),
        ticketId: conversation.ticketId,
      );
      return message;
    });
  }
}

class MarkConversationRead {
  MarkConversationRead(this._repo, this._uow);
  final ChatRepository _repo;
  final UnitOfWork _uow;

  Future<void> call({required String conversationId, required String userId}) => _uow.run(() async {
        for (final m in await _repo.getMessages(conversationId: conversationId)) {
          if (m.isUnreadFor(userId)) {
            await _repo.updateMessage(m.copyWith(readBy: [...m.readBy, userId]));
          }
        }
      });
}

/// Starts a conversation (optionally tied to a ticket). Re-uses the ticket's
/// existing conversation instead of creating duplicates.
class StartConversation {
  StartConversation(this._repo, this._notify, this._uow);
  final ChatRepository _repo;
  final NotifyUsers _notify;
  final UnitOfWork _uow;

  Future<Conversation> call({
    required Session actor,
    required String title,
    required List<String> participantIds,
    String? ticketId,
  }) async {
    if (title.trim().length < 2) throw const ValidationFailure('Give the conversation a name.');
    final members = {actor.user.id, ...participantIds}.toList();
    if (members.length < 2) throw const ValidationFailure('Add at least one other participant.');
    if (ticketId != null) {
      for (final c in await _repo.getConversations()) {
        if (c.ticketId == ticketId) {
          if (c.participantIds.contains(actor.user.id)) return c;
        }
      }
    }
    return _uow.run(() async {
      final created = await _repo.createConversation(Conversation(
        id: '',
        title: title.trim(),
        participantIds: members,
        createdBy: actor.user.id,
        ticketId: ticketId,
      ));
      await _notify(
        userIds: members.where((id) => id != actor.user.id),
        type: NotificationType.chat,
        title: 'Added to ${created.title}',
        body: '${actor.user.name} started a conversation.',
        ticketId: ticketId,
      );
      return created;
    });
  }
}

class InviteToConversation {
  InviteToConversation(this._repo, this._notify, this._uow);
  final ChatRepository _repo;
  final NotifyUsers _notify;
  final UnitOfWork _uow;

  Future<Conversation> call({required Session actor, required Conversation conversation, required List<String> userIds}) async {
    final fresh = userIds.where((id) => !conversation.participantIds.contains(id)).toList();
    if (fresh.isEmpty) throw const RuleViolation('Everyone selected is already in this conversation.');
    return _uow.run(() async {
      final updated = await _repo.updateConversation(
        conversation.copyWith(participantIds: [...conversation.participantIds, ...fresh]),
      );
      await _notify(
        userIds: fresh,
        type: NotificationType.chat,
        title: 'Added to ${conversation.title}',
        body: '${actor.user.name} invited you.',
        ticketId: conversation.ticketId,
      );
      return updated;
    });
  }
}

/// Only the creator (or an admin) can delete a conversation.
class DeleteConversation {
  DeleteConversation(this._repo, this._uow);
  final ChatRepository _repo;
  final UnitOfWork _uow;

  Future<void> call({required Session actor, required Conversation conversation}) async {
    if (conversation.createdBy != actor.user.id && actor.activeRole != UserRole.admin) {
      throw const RuleViolation('Only the person who started this conversation can delete it.');
    }
    return _uow.run(() => _repo.deleteConversation(conversation.id));
  }
}
