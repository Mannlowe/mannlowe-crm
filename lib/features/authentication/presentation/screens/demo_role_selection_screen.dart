import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/app_providers.dart';
import '../../domain/entities/app_user.dart';
import '../providers/auth_providers.dart';

/// Demo role selection: pick a role, then one of its seeded users and enter the
/// app in one tap (password is the shared demo password).
class DemoRoleSelectionScreen extends ConsumerStatefulWidget {
  const DemoRoleSelectionScreen({super.key});

  @override
  ConsumerState<DemoRoleSelectionScreen> createState() => _DemoRoleSelectionScreenState();
}

class _DemoRoleSelectionScreenState extends ConsumerState<DemoRoleSelectionScreen> {
  UserRole _role = UserRole.client;
  String? _signingIn;

  Future<void> _enter(AppUser user) async {
    setState(() => _signingIn = user.id);
    try {
      final notifier = ref.read(sessionProvider.notifier);
      await notifier.signInDemo(user);
      notifier.switchRole(_role);
    } on AppFailure catch (failure) {
      if (mounted) AppSnack.error(context, failure.message);
    } finally {
      if (mounted) setState(() => _signingIn = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(demoAccountsProvider);
    return AppScaffold.list(
      title: 'Choose a demo role',
      children: [
        const Text('Each role sees its own navigation, screens and permissions. All accounts are sample data.', style: AppTypography.caption),
        const SizedBox(height: AppSpacing.lg),
        FilterChipRow<UserRole>(
          options: UserRole.values,
          selected: _role,
          onSelected: (r) => setState(() => _role = r),
          labelOf: (r) => r.label,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          color: AppColors.primarySoft,
          borderColor: AppColors.primary.withValues(alpha: 0.2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconWell(_role.icon, color: AppColors.primary, background: Colors.white),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(_role.blurb, style: AppTypography.body.copyWith(color: AppColors.primaryDark))),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        accounts.when(
          loading: () => const Column(children: [SkeletonCard(lines: 2), SizedBox(height: AppSpacing.md), SkeletonCard(lines: 2)]),
          error: (e, _) => ErrorStateWidget.failure(e, compact: true, onRetry: () => ref.invalidate(demoAccountsProvider)),
          data: (all) {
            final users = all.where((u) => u.hasRole(_role) && u.active).toList();
            if (users.isEmpty) return const EmptyStateWidget(title: 'No demo users for this role', compact: true);
            return Column(
              children: [
                for (var i = 0; i < users.length; i++)
                  Padding(
                    key: ValueKey('${_role.name}-${users[i].id}'),
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: FadeSlideIn(
                      index: i,
                      child: _UserTile(user: users[i], role: _role, busy: _signingIn == users[i].id, disabled: _signingIn != null, onTap: () => _enter(users[i])),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(child: TextButton(onPressed: () => context.go(Routes.login), child: const Text('Sign in with email instead'))),
      ],
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user, required this.role, required this.busy, required this.disabled, required this.onTap});

  final AppUser user;
  final UserRole role;
  final bool busy;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final others = user.roles.where((r) => r != role).map((r) => r.label).toList();
    return AppCard(
      onTap: disabled ? null : onTap,
      semanticLabel: 'Sign in as ${user.name}, ${role.label}',
      child: Row(
        children: [
          UserAvatar(name: user.name, seed: user.photoSeed, size: 46),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, style: AppTypography.heading),
                Text(user.title, style: AppTypography.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (others.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.neutralSoft, borderRadius: AppRadius.pillBorder),
                    child: Text('Also: ${others.join(', ')}', style: AppTypography.label.copyWith(fontSize: 11)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
              : const Icon(Icons.arrow_forward_rounded, color: AppColors.primary),
        ],
      ),
    );
  }
}
