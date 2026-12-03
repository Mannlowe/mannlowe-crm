import '../../../../shared/enums/workflow_enums.dart';

/// Attachment metadata (no binary content in the prototype - [seed] picks a
/// deterministic placeholder tile). Used for ticket supporting images, RMA
/// attachments and chat images.
class Attachment {
  const Attachment({
    required this.id,
    required this.ownerType,
    required this.ownerId,
    required this.ticketId,
    required this.kind,
    required this.name,
    required this.sizeKb,
    required this.uploadedBy,
    required this.at,
    required this.seed,
  });

  final String id;
  final AttachmentOwner ownerType;
  final String ownerId;
  final String? ticketId;
  final AttachmentKind kind;
  final String name;
  final int sizeKb;
  final String uploadedBy;
  final DateTime at;
  final int seed;

  String get sizeLabel => sizeKb >= 1024 ? '${(sizeKb / 1024).toStringAsFixed(1)} MB' : '$sizeKb KB';
}
