import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/role_routes.dart';
import '../../app/router/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../shared/enums/user_role.dart';
import '../../shared/providers/app_providers.dart';
import 'buttons.dart';
import 'status_badge.dart';
import 'user_avatar.dart';

/// Avatar button in the header. Opens the account sheet where a multi-role
/// user switches role, anyone can pick another demo user, and sign out.
class RoleSwitcher extends ConsumerWidget {
  const RoleSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: 'Account and role: ${session.activeRole.label}',
      child: InkWell(
        borderRadius: AppRadius.pillBorder,
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => const _AccountSheet(),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              UserAvatar(name: session.user.name, seed: session.user.photoSeed, size: 38),
              if (session.user.isMultiRole)
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                    child: const Icon(Icons.swap_horiz_rounded, size: 11, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountSheet extends ConsumerWidget {
  const _AccountSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final user = session.user;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(name: user.name, seed: user.photoSeed, size: 52),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: AppTypography.heading),
                    Text(user.email, style: AppTypography.caption, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 6),
                    StatusBadge(session.activeRole.label, tone: BadgeTone.primary, dense: true),
                  ],
                ),
              ),
            ],
          ),
          if (user.isMultiRole) ...[
            const SizedBox(height: AppSpacing.xl),
            const Text('Switch role', style: AppTypography.bodyStrong),
            const SizedBox(height: AppSpacing.sm),
            for (final role in user.roles)
              _RoleTile(
                role: role,
                selected: role == session.activeRole,
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(sessionProvider.notifier).switchRole(role);
                  // The router guard moves the user to the new role's home.
                  context.go(RoleRoutes.homeOf(role));
                },
              ),
          ],
          const SizedBox(height: AppSpacing.xl),
          _SheetAction(
            icon: Icons.person_outline_rounded,
            label: 'My profile',
            onTap: () {
              Navigator.of(context).pop();
              context.push(Routes.profile);
            },
          ),
          _SheetAction(
            icon: Icons.lock_outline_rounded,
            label: 'Change password',
            onTap: () {
              Navigator.of(context).pop();
              context.push(Routes.changePassword);
            },
          ),
          _SheetAction(
            icon: Icons.people_alt_outlined,
            label: 'Switch demo user',
            onTap: () async {
              Navigator.of(context).pop();
              await ref.read(sessionProvider.notifier).signOut();
              if (context.mounted) context.go(Routes.demo);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: 'Sign out',
            icon: Icons.logout_rounded,
            destructive: true,
            onPressed: () async {
              Navigator.of(context).pop();
              await ref.read(sessionProvider.notifier).signOut();
            },
          ),
        ],
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({required this.role, required this.selected, required this.onTap});
  final UserRole role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        borderRadius: AppRadius.cardSmallBorder,
        child: InkWell(
          borderRadius: AppRadius.cardSmallBorder,
          onTap: selected ? null : onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: AppRadius.cardSmallBorder,
              border: Border.all(color: selected ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border),
            ),
            child: Row(
              children: [
                Icon(RoleRoutes.tabsOf(role).first.selectedIcon, color: selected ? AppColors.primary : AppColors.textSecondary),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text(role.label, style: AppTypography.bodyStrong)),
                if (selected) const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.textSecondary),
      title: Text(label, style: AppTypography.body),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
      onTap: onTap,
    );
  }
}
