import 'package:flutter/material.dart';

import '../../app/router/role_routes.dart';
import '../../app/theme/app_colors.dart';

/// Role-specific bottom bar (Material 3 [NavigationBar] styled by the app theme)
/// with optional unread / pending badges per tab.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({super.key, required this.tabs, required this.currentIndex, required this.onSelected, this.badges = const {}});

  final List<RoleTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  /// Tab index -> count shown as a badge (0 hides it).
  final Map<int, int> badges;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onSelected,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (var i = 0; i < tabs.length; i++)
            NavigationDestination(
              icon: _icon(tabs[i].icon, badges[i] ?? 0),
              selectedIcon: _icon(tabs[i].selectedIcon, badges[i] ?? 0),
              label: tabs[i].label,
              tooltip: tabs[i].label,
            ),
        ],
      ),
    );
  }

  Widget _icon(IconData icon, int count) => count > 0
      ? Badge(label: Text(count > 99 ? '99+' : '$count'), backgroundColor: AppColors.error, child: Icon(icon))
      : Icon(icon);
}
