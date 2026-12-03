import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/client_org.dart';

/// Create or edit a client organisation and its account manager.
class OrganizationEditorScreen extends ConsumerStatefulWidget {
  const OrganizationEditorScreen({super.key, this.orgId});

  /// Null = create a new organization.
  final String? orgId;

  @override
  ConsumerState<OrganizationEditorScreen> createState() => _OrganizationEditorScreenState();
}

class _OrganizationEditorScreenState extends ConsumerState<OrganizationEditorScreen> {
  static const _regions = ['West', 'South', 'North', 'East'];

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _industry = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  final _contact = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  String _region = 'West';
  String? _managerId;
  bool _active = true;
  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final o = ref.data.org(widget.orgId);
    if (o == null) return;
    _name.text = o.name;
    _industry.text = o.industry;
    _city.text = o.city;
    _address.text = o.address;
    _contact.text = o.contactName;
    _phone.text = o.contactPhone;
    _email.text = o.contactEmail;
    _region = o.region;
    _managerId = o.managerId;
    _active = o.active;
  }

  @override
  void dispose() {
    for (final c in [_name, _industry, _city, _address, _contact, _phone, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final done = await ref.actions.run(
      context,
      (s, a) => s.manageOrganizations.save(
        actor: a,
        org: ClientOrg(
          id: widget.orgId ?? '',
          name: _name.text.trim(),
          industry: _industry.text.trim(),
          city: _city.text.trim(),
          address: _address.text.trim(),
          region: _region,
          contactName: _contact.text.trim(),
          contactEmail: _email.text.trim(),
          contactPhone: _phone.text.trim(),
          managerId: _managerId,
          active: _active,
        ),
      ),
      success: widget.orgId == null ? 'Organisation added' : 'Organisation saved',
    );
    if (done && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    if (!ref.can(Permission.manageOrganizations) || (widget.orgId != null && d.org(widget.orgId) == null)) {
      return const AppScaffold(title: 'Organisation', body: PermissionDeniedState(message: 'Only administrators manage organisations.'));
    }
    final managers = d.users.where((u) => u.active && u.hasRole(UserRole.manager)).toList();
    Widget field(TextEditingController c, String label, {String? Function(String?)? validator, TextInputType? keyboard, int lines = 1}) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: AppTextField(controller: c, label: label, validator: validator, keyboardType: keyboard, maxLines: lines),
        );

    return AppScaffold(
      title: widget.orgId == null ? 'New organisation' : 'Edit organisation',
      bottomBar: PrimaryButton(label: 'Save organisation', onPressed: _save),
      body: Form(
        key: _form,
        child: ListView(
          padding: pagePadding(context),
          children: [
            field(_name, 'Name', validator: (v) => Validators.required(v, 'Name')),
            field(_industry, 'Industry'),
            field(_city, 'City', validator: (v) => Validators.required(v, 'City')),
            field(_address, 'Address', validator: (v) => Validators.required(v, 'Address'), lines: 2),
            AppDropdown<String>(
              label: 'Service region',
              value: _region,
              options: [for (final r in _regions) DropdownOption(r, r)],
              onChanged: (v) => setState(() => _region = v ?? 'West'),
            ),
            const SizedBox(height: AppSpacing.md),
            AppDropdown<String>(
              label: 'Account manager',
              hint: 'Not assigned',
              value: _managerId,
              options: [for (final m in managers) DropdownOption(m.id, m.name)],
              onChanged: (v) => setState(() => _managerId = v),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text('Contact', style: AppTypography.heading),
            const SizedBox(height: AppSpacing.sm),
            field(_contact, 'Contact person', validator: (v) => Validators.required(v, 'Contact person')),
            field(_phone, 'Contact mobile', validator: Validators.phone, keyboard: TextInputType.phone),
            field(_email, 'Contact email', validator: Validators.email, keyboard: TextInputType.emailAddress),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active', style: AppTypography.body),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            if (widget.orgId != null)
              TextButton(onPressed: () => context.push(Routes.client(widget.orgId!)), child: const Text('View tickets and account')),
          ],
        ),
      ),
    );
  }
}
