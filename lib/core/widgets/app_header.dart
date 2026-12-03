import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/routes.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../shared/providers/app_providers.dart';
import 'buttons.dart';
import 'role_switcher.dart';

/// Header of a bottom-tab page: title block on the left, notification bell and
/// the account / role switcher on the right.
class AppHeader extends ConsumerWidget {
  const AppHeader({super.key, required this.title, this.subtitle, this.actions = const [], this.showAccount = true});

  final String title;
  final String? subtitle;

  /// Extra buttons placed before the bell.
  final List<Widget> actions;
  final bool showAccount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(appDataProvider.select((a) => a.value?.unreadNotifications ?? 0));
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (subtitle != null) Text(subtitle!, style: AppTypography.caption.copyWith(fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                Semantics(
                  header: true,
                  child: Text(title, style: AppTypography.display.copyWith(fontSize: 24), maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          for (final a in actions) ...[a, const SizedBox(width: AppSpacing.sm)],
          AppIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: unread > 0 ? 'Notifications, $unread unread' : 'Notifications',
            badge: unread,
            onPressed: () => context.push(Routes.notifications),
          ),
          if (showAccount) ...[const SizedBox(width: AppSpacing.sm), const RoleSwitcher()],
        ],
      ),
    );
  }
}
