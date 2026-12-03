import '../../../../core/utils/clock.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../entities/attachment.dart';
import '../repositories/attachment_repository.dart';

/// A file chosen in the (mock) picker - metadata only.
class AttachmentDraft {
  const AttachmentDraft({required this.name, this.kind = AttachmentKind.image, this.sizeKb = 640});
  final String name;
  final AttachmentKind kind;
  final int sizeKb;
}

/// Stores attachment metadata against a ticket / RMA / message.
class SaveAttachments {
  SaveAttachments(this._repo, this._clock);
  final AttachmentRepository _repo;
  final Clock _clock;

  Future<List<Attachment>> call({
    required String uploadedBy,
    required AttachmentOwner ownerType,
    required String ownerId,
    required String? ticketId,
    required List<AttachmentDraft> drafts,
  }) async {
    final saved = <Attachment>[];
    for (var i = 0; i < drafts.length; i++) {
      final d = drafts[i];
      saved.add(await _repo.create(Attachment(
        id: '',
        ownerType: ownerType,
        ownerId: ownerId,
        ticketId: ticketId,
        kind: d.kind,
        name: d.name,
        sizeKb: d.sizeKb,
        uploadedBy: uploadedBy,
        at: _clock.now(),
        seed: (d.name.hashCode.abs() + i * 7) % 97,
      )));
    }
    return saved;
  }
}
