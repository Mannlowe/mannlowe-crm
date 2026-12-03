import '../../../../core/errors/failures.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../assets/domain/repositories/asset_repository.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../entities/ticket.dart';
import '../repositories/ticket_repository.dart';
import 'log_activity.dart';
import 'save_attachments.dart';

/// What the request form shows before the client submits.
class TicketPreflight {
  const TicketPreflight({this.duplicateOf, this.warrantyExpired = false, this.warrantyUntil});

  /// An active ticket already open for the same equipment and category.
  final Ticket? duplicateOf;
  final bool warrantyExpired;
  final DateTime? warrantyUntil;
}

/// Duplicate / warranty checks (rules are admin-configurable).
class CheckTicketRequest {
  CheckTicketRequest(this._tickets, this._assets, this._settings, this._clock);
  final TicketRepository _tickets;
  final AssetRepository _assets;
  final SettingsRepository _settings;
  final Clock _clock;

  Future<TicketPreflight> call({required String assetId, required String categoryId}) async {
    if (assetId.isEmpty) return const TicketPreflight();
    final rules = await _settings.getWorkflow();
    final asset = await _assets.getById(assetId);
    Ticket? duplicate;
    if (rules.blockDuplicateTickets) {
      final all = await _tickets.getAll();
      for (final t in all) {
        if (t.assetId == assetId && t.categoryId == categoryId && t.status.isActive) {
          duplicate = t;
          break;
        }
      }
    }
    return TicketPreflight(
      duplicateOf: duplicate,
      warrantyExpired: rules.warnOutOfWarranty && !asset.underWarranty(_clock.now()),
      warrantyUntil: asset.warrantyUntil,
    );
  }
}

class CreateTicket {
  CreateTicket(this._tickets, this._settings, this._preflight, this._saveAttachments, this._log, this._audit,
      this._notify, this._clock, this._uow);
  final TicketRepository _tickets;
  final SettingsRepository _settings;
  final CheckTicketRequest _preflight;
  final SaveAttachments _saveAttachments;
  final LogActivity _log;
  final RecordAudit _audit;
  final NotifyUsers _notify;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<Ticket> call({
    required Session actor,
    required String orgId,
    required String assetId,
    required String categoryId,
    required TicketPriority priority,
    required String title,
    required String description,
    required String contactName,
    required String contactPhone,
    required String siteAddress,
    String? contactEmail,
    List<AttachmentDraft> attachments = const [],
  }) async {
    if (title.trim().length < 5) throw const ValidationFailure('Give the request a short title (at least 5 characters).');
    if (description.trim().isEmpty) throw const ValidationFailure('Describe the problem so a technician can prepare.');
    if (assetId.isEmpty) throw const ValidationFailure('Select the equipment that needs service.');
    if (categoryId.isEmpty) throw const ValidationFailure('Select the type of service you need.');
    if (contactName.trim().length < 2) throw const ValidationFailure('Enter the customer name.');
    final phoneError = Validators.phone(contactPhone);
    if (phoneError != null) throw ValidationFailure(phoneError);
    final email = contactEmail?.trim() ?? '';
    if (email.isNotEmpty && Validators.email(email) != null) throw const ValidationFailure('Enter a valid email or leave it empty.');
    if (siteAddress.trim().length < 5) throw const ValidationFailure('Enter the installation address.');

    final check = await _preflight(assetId: assetId, categoryId: categoryId);
    if (check.duplicateOf != null) {
      throw RuleViolation('Ticket ${check.duplicateOf!.number} is already open for this equipment and service type.');
    }

    final policies = await _settings.getSlaPolicies();
    final resolution = policies.firstWhere((p) => p.priority == priority).resolutionHours;

    return _uow.run(() async {
      final now = _clock.now();
      final ticket = await _tickets.create(Ticket(
        id: '',
        number: '',
        orgId: orgId,
        assetId: assetId,
        createdBy: actor.user.id,
        title: title.trim(),
        description: description.trim(),
        categoryId: categoryId,
        priority: priority,
        status: TicketStatus.open,
        createdAt: now,
        updatedAt: now,
        slaDueAt: now.add(Duration(hours: resolution)),
        contactName: contactName.trim(),
        contactPhone: contactPhone.trim(),
        contactEmail: email.isEmpty ? null : email,
        siteAddress: siteAddress.trim(),
      ));
      if (attachments.isNotEmpty) {
        await _saveAttachments(
          uploadedBy: actor.user.id,
          ownerType: AttachmentOwner.ticket,
          ownerId: ticket.id,
          ticketId: ticket.id,
          drafts: attachments,
        );
      }
      await _log(
        ticketId: ticket.id,
        actorId: actor.user.id,
        kind: ActivityKind.created,
        message: 'Ticket ${ticket.number} created${check.warrantyExpired ? ' (equipment out of warranty)' : ''}',
      );
      await _audit(actor, 'ticket.created', 'ticket', ticket.id, newValue: ticket.number);
      await _notify(
        userIds: await _notify.idsWithRole([UserRole.supervisor, UserRole.manager]),
        type: NotificationType.ticket,
        title: 'New ticket ${ticket.number}',
        body: ticket.title,
        ticketId: ticket.id,
      );
      await _notify(
        userIds: [ticket.createdBy],
        type: NotificationType.ticket,
        title: 'Request ${ticket.number} registered',
        body: 'We received "${ticket.title}" and will assign an engineer.',
        ticketId: ticket.id,
      );
      return ticket;
    });
  }
}
