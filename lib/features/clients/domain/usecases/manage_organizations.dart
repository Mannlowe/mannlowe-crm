import '../../../../core/errors/failures.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../role_management/domain/entities/session.dart';
import '../entities/client_org.dart';
import '../repositories/client_repository.dart';

/// Administrators create and maintain client organisations.
class ManageOrganizations {
  ManageOrganizations(this._clients, this._audit, this._uow);
  final ClientRepository _clients;
  final RecordAudit _audit;
  final UnitOfWork _uow;

  /// An empty id creates a new organisation.
  Future<ClientOrg> save({required Session actor, required ClientOrg org}) async {
    if (actor.activeRole != UserRole.admin) throw const RuleViolation('Only an administrator can change organisations.');
    if (org.name.trim().length < 2) throw const ValidationFailure('Enter the organisation name.');
    if (org.address.trim().length < 5) throw const ValidationFailure('Enter the address.');
    if (org.contactName.trim().length < 2) throw const ValidationFailure('Enter the contact person.');
    final phoneError = Validators.phone(org.contactPhone);
    if (phoneError != null) throw ValidationFailure(phoneError);
    final emailError = Validators.email(org.contactEmail);
    if (emailError != null) throw ValidationFailure(emailError);
    final others = (await _clients.getAll()).where((o) => o.id != org.id);
    if (others.any((o) => o.name.toLowerCase() == org.name.trim().toLowerCase())) {
      throw const RuleViolation('An organisation with that name already exists.');
    }
    return _uow.run(() async {
      final creating = org.id.isEmpty;
      final saved = creating ? await _clients.create(org) : await _clients.update(org);
      await _audit(actor, creating ? 'organization.created' : 'organization.updated', 'organization', saved.id, newValue: saved.name);
      return saved;
    });
  }
}
