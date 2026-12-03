class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.participantIds,
    required this.createdBy,
    this.ticketId,
  });

  final String id;
  final String title;
  final List<String> participantIds;
  final String createdBy;
  final String? ticketId;

  Conversation copyWith({List<String>? participantIds}) => Conversation(
        id: id,
        title: title,
        participantIds: participantIds ?? this.participantIds,
        createdBy: createdBy,
        ticketId: ticketId,
      );
}
