import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/app_user.dart';

/// Create or edit a demo user and their roles.
class UserEditorScreen extends ConsumerStatefulWidget {
  const UserEditorScreen({super.key, this.userId});

  /// Null = create a new user.
  final String? userId;

  @override
  ConsumerState<UserEditorScreen> createState() => _UserEditorScreenState();
}

class _UserEditorScreenState extends ConsumerState<UserEditorScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _title = TextEditingController();
  final Set<UserRole> _roles = {};
  String? _orgId;
  bool _active = true;
  bool _seeded = false;
  String? _rolesError;

  AppUser? get _existing => ref.data.user(widget.userId);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final u = _existing;
    if (u != null) {
      _name.text = u.name;
      _email.text = u.email;
      _phone.text = u.phone;
      _title.text = u.title;
      _roles.addAll(u.roles);
      _orgId = u.orgId;
      _active = u.active;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _title]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _rolesError = _roles.isEmpty ? 'Choose at least one role' : null);
    if (!_form.currentState!.validate() || _roles.isEmpty) return;
    final existing = _existing;
    if (existing != null && existing.active && !_active) {
      final ok = await ConfirmationBottomSheet.show(
        context,
        title: 'Deactivate ${existing.name}?',
        message: 'They can no longer sign in. History stays intact.',
        confirmLabel: 'Deactivate',
        destructive: true,
      );
      if (!ok || !mounted) return;
    }
    final orgId = _roles.contains(UserRole.client) ? _orgId : null;
    final done = await ref.actions.run(
      context,
      (s, a) => existing == null
          ? s.manageUsers.create(
              actor: a,
              name: _name.text,
              email: _email.text,
              phone: _phone.text,
              title: _title.text,
              roles: _roles.toList(),
              orgId: orgId,
            )
          : s.manageUsers.update(
              actor: a,
              user: existing,
              name: _name.text,
              email: _email.text,
              phone: _phone.text,
              title: _title.text,
              roles: _roles.toList(),
              active: _active,
              orgId: orgId,
            ),
      success: existing == null ? 'User added' : 'User saved',
    );
    if (done && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    if (!ref.can(Permission.manageUsers) || (widget.userId != null && _existing == null)) {
      return const AppScaffold(title: 'User', body: PermissionDeniedState(message: 'Only administrators manage users.'));
    }
    final creating = widget.userId == null;
    final self = widget.userId == ref.session.user.id;
    return AppScaffold(
      title: creating ? 'New user' : 'Edit user',
      subtitle: creating ? null : _existing?.email,
      bottomBar: PrimaryButton(label: creating ? 'Create user' : 'Save changes', onPressed: _save),
      body: Form(
        key: _form,
        child: ListView(
          padding: pagePadding(context),
          children: [
            AppTextField(controller: _name, label: 'Full name', textCapitalization: TextCapitalization.words, validator: (v) => Validators.required(v, 'Name')),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _email, label: 'Email', keyboardType: TextInputType.emailAddress, validator: Validators.email),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _phone, label: 'Mobile', keyboardType: TextInputType.phone, validator: Validators.phone),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _title, label: 'Job title (optional)'),
            const SizedBox(height: AppSpacing.lg),
            Text('Roles', style: AppTypography.bodyStrong.copyWith(fontSize: 13)),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final r in UserRole.values)
                  FilterChip(
                    label: Text(r.label),
                    selected: _roles.contains(r),
                    onSelected: (on) => setState(() {
                      on ? _roles.add(r) : _roles.remove(r);
                      _rolesError = null;
                    }),
                  ),
              ],
            ),
            if (_rolesError != null) Text(_rolesError!, style: AppTypography.caption.copyWith(color: Theme.of(context).colorScheme.error)),
            if (_roles.contains(UserRole.client)) ...[
              const SizedBox(height: AppSpacing.md),
              AppDropdown<String>(
                label: 'Organisation',
                value: _orgId,
                options: [for (final o in d.orgs) DropdownOption(o.id, o.name)],
                validator: (v) => v == null ? 'Clients belong to an organisation' : null,
                onChanged: (v) => setState(() => _orgId = v),
              ),
            ],
            if (!creating) ...[
              const SizedBox(height: AppSpacing.md),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active account', style: AppTypography.body),
                subtitle: self ? const Text('You cannot deactivate yourself.', style: AppTypography.caption) : null,
                value: _active,
                onChanged: self ? null : (v) => setState(() => _active = v),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            const Text('Demo accounts sign in with the shared demo password.', style: AppTypography.caption),
          ],
        ),
      ),
    );
  }
}
