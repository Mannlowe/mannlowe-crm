import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'app_card.dart';
import 'motion.dart';
import 'status_badge.dart';

/// Tappable row: icon well, title, optional subtitle, optional trailing widget
/// (badge, value) and a chevron. For menus, settings hubs and "needs attention" lists.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.tone = BadgeTone.primary,
    this.index,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final BadgeTone tone;

  /// Set to stagger the entrance within a list.
  final int? index;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final tile = AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md + 2, vertical: AppSpacing.md),
      child: Row(
        children: [
          IconWell(icon, color: tone.foreground),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.bodyStrong, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (subtitle != null) Text(subtitle!, style: AppTypography.caption.copyWith(fontSize: 12.5), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: AppSpacing.sm), trailing!],
          if (showChevron && onTap != null) const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        ],
      ),
    );
    return index == null ? tile : FadeSlideIn(index: index!, child: tile);
  }
}

/// Square-ish shortcut button for a row of quick actions on dashboards.
class QuickActionButton extends StatelessWidget {
  const QuickActionButton({super.key, required this.icon, required this.label, required this.onTap, this.badge = 0});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    Widget glyph = IconWell(icon, size: 48, iconSize: 24);
    if (badge > 0) glyph = Badge(label: Text('$badge'), backgroundColor: AppColors.error, child: glyph);
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              glyph,
              const SizedBox(height: 6),
              Text(label, style: AppTypography.label.copyWith(fontSize: 11.5, color: AppColors.textMain), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

/// Evenly spaced row of [QuickActionButton]s (wraps to extra rows after 4).
class QuickActionRow extends StatelessWidget {
  const QuickActionRow({super.key, required this.actions});
  final List<QuickActionButton> actions;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.sm),
      child: LayoutBuilder(
        builder: (context, c) {
          const perRow = 4;
          final width = (c.maxWidth) / perRow;
          return Wrap(
            alignment: WrapAlignment.start,
            children: [for (final a in actions) SizedBox(width: width, child: a)],
          );
        },
      ),
    );
  }
}
