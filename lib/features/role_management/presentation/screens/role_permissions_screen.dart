import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/providers.dart';

/// Permission matrix per role. A proposed extension: the final approval matrix
/// should be confirmed before production (spec 15).
class RolePermissionsScreen extends ConsumerStatefulWidget {
  const RolePermissionsScreen({super.key});

  @override
  ConsumerState<RolePermissionsScreen> createState() => _RolePermissionsScreenState();
}

class _RolePermissionsScreenState extends ConsumerState<RolePermissionsScreen> {
  UserRole _role = UserRole.manager;
  Map<UserRole, Set<Permission>>? _draft;

  static const _locked = {Permission.manageRoles, Permission.manageUsers};

  Map<UserRole, Set<Permission>> get _current =>
      _draft ?? {for (final r in UserRole.values) r: {...ref.data.permissionsOf(r)}};

  bool get _dirty {
    final draft = _draft;
    if (draft == null) return false;
    return UserRole.values.any((r) {
      final saved = ref.data.permissionsOf(r), edited = draft[r]!;
      return saved.length != edited.length || !saved.containsAll(edited);
    });
  }

  Future<void> _save() async {
    final ok = await ConfirmationBottomSheet.show(
      context,
      title: 'Save permissions?',
      message: 'Screens show or hide actions for every user with these roles.',
      confirmLabel: 'Save',
    );
    if (!ok || !mounted) return;
    final draft = _current;
    final done = await ref.actions.run(context, (s, a) => s.manageSettings.saveRolePermissions(actor: a, permissions: draft), success: 'Permissions saved');
    if (done && mounted) setState(() => _draft = null);
  }

  @override
  Widget build(BuildContext context) {
    ref.data; // rebuild after saves
    if (!ref.can(Permission.manageRoles)) {
      return const AppScaffold(title: 'Roles & permissions', body: PermissionDeniedState(message: 'Only administrators manage roles.'));
    }
    final permissions = _current;
    final selected = permissions[_role]!;
    return AppScaffold.list(
      title: 'Roles & permissions',
      bottomBar: PrimaryButton(label: 'Save changes', onPressed: _dirty ? _save : null),
      actions: [
        TextButton(
          onPressed: () => setState(() => _draft = DefaultRolePermissions.build()),
          child: const Text('Defaults'),
        ),
      ],
      children: [
        FilterChipRow<UserRole>(
          options: UserRole.values,
          selected: _role,
          onSelected: (r) => setState(() => _role = r),
          labelOf: (r) => r.label,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text('${selected.length} of ${Permission.values.length} permissions. Real enforcement belongs in the backend.', style: AppTypography.caption),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            children: [
              for (final p in Permission.values)
                SwitchListTile.adaptive(
                  dense: true,
                  title: Text(p.label, style: AppTypography.body),
                  subtitle: _role == UserRole.admin && _locked.contains(p) ? const Text('Required for administrators', style: AppTypography.caption) : null,
                  value: selected.contains(p),
                  onChanged: _role == UserRole.admin && _locked.contains(p)
                      ? null
                      : (on) => setState(() {
                            final next = {for (final e in permissions.entries) e.key: {...e.value}};
                            on ? next[_role]!.add(p) : next[_role]!.remove(p);
                            _draft = next;
                          }),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
