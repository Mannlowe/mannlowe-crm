import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_info.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/providers.dart';

/// Profile (KT 7.13 / 8.18): details, edit, change password, logout.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.asTab = false});

  /// True when shown as a bottom-navigation tab (with the app header), false when pushed.
  final bool asTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final u = d.user(s.user.id) ?? s.user;
    final org = d.org(u.orgId);
    final isClient = s.activeRole == UserRole.client;
    final isStaffWithTeam = s.activeRole != UserRole.admin;

    final children = <Widget>[
      AppCard(
        child: Column(
          children: [
            UserAvatar(name: u.name, seed: u.photoSeed, size: 84, ring: true),
            const SizedBox(height: AppSpacing.md),
            Text(u.name, style: AppTypography.title),
            Text(s.activeRole.label, style: AppTypography.caption),
            const SizedBox(height: AppSpacing.md),
            InfoRow('Phone', u.phone),
            InfoRow('Email', u.email),
            InfoRow('Address', u.address.isNotEmpty ? u.address : (org?.address ?? '—')),
            InfoRow('Company', org?.name ?? 'FIMER Care (demo)'),
            if (u.title.isNotEmpty) InfoRow('Title', u.title),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      ActionTile(icon: Icons.edit_outlined, title: 'Edit profile', subtitle: 'Name, phone, address and photo', onTap: () => context.push(Routes.editProfile)),
      const SizedBox(height: AppSpacing.sm),
      ActionTile(icon: Icons.lock_reset_rounded, title: 'Change password', onTap: () => context.push(Routes.changePassword)),
      const SizedBox(height: AppSpacing.sm),
      if (isStaffWithTeam) ...[
        ActionTile(icon: Icons.groups_outlined, title: 'My team', onTap: () => context.push(Routes.team)),
        const SizedBox(height: AppSpacing.sm),
      ],
      ActionTile(icon: Icons.notifications_none_rounded, title: 'Notifications', onTap: () => context.push(Routes.notifications)),
      const SizedBox(height: AppSpacing.sm),
      if (isClient) ...[
        ActionTile(icon: Icons.history_rounded, title: 'Service history', onTap: () => context.push(Routes.serviceHistory)),
        const SizedBox(height: AppSpacing.sm),
        ActionTile(icon: Icons.solar_power_outlined, title: 'My equipment', onTap: () => context.push(Routes.assets)),
        const SizedBox(height: AppSpacing.sm),
      ],
      ActionTile(icon: Icons.videocam_outlined, title: 'Video support', onTap: () => context.push(Routes.calls)),
      const SizedBox(height: AppSpacing.sm),
      if (u.roles.length > 1) ...[
        const SectionHeader('Switch role'),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final r in u.roles)
              ChoiceChip(
                label: Text(r.label),
                selected: r == s.activeRole,
                onSelected: (_) => ref.read(sessionProvider.notifier).switchRole(r),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      const SizedBox(height: AppSpacing.md),
      SecondaryButton(
        label: 'Sign out',
        icon: Icons.logout_rounded,
        destructive: true,
        onPressed: () async {
          final ok = await ConfirmationBottomSheet.show(context, title: 'Sign out?', confirmLabel: 'Sign out', icon: Icons.logout_rounded);
          if (ok) await ref.read(sessionProvider.notifier).signOut();
        },
      ),
      const SizedBox(height: AppSpacing.md),
      const Center(child: Text('FIMER Care · version $kAppVersion · demo data', style: AppTypography.caption)),
    ];

    return asTab ? TabPage(title: 'Profile', children: children) : AppScaffold.list(title: 'Profile', children: children);
  }
}
