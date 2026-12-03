import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// White rounded card with a thin border; tappable when [onTap] is set.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
    this.margin,
    this.gradient,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;
  final EdgeInsetsGeometry? margin;
  final Gradient? gradient;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final card = Material(
      color: gradient == null ? color : Colors.transparent,
      borderRadius: AppRadius.cardBorder,
      child: Ink(
        decoration: BoxDecoration(
          color: gradient == null ? color : null,
          gradient: gradient,
          borderRadius: AppRadius.cardBorder,
          border: Border.all(color: borderColor),
          boxShadow: const [BoxShadow(color: Color(0x0A183B98), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.cardBorder,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    final wrapped = margin == null ? card : Padding(padding: margin!, child: card);
    return semanticLabel == null ? wrapped : Semantics(label: semanticLabel, button: onTap != null, child: wrapped);
  }
}

/// "Title ........ See all" row above a group of cards.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction, this.trailing, this.padding});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.md),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppTypography.heading, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ?trailing,
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(minimumSize: const Size(48, 36), padding: const EdgeInsets.symmetric(horizontal: 8)),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

/// Label on the left, value on the right (details screens, receipts).
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.valueWidget, this.bold = false, this.valueColor, this.dense = false});

  final String label;
  final String value;
  final Widget? valueWidget;
  final bool bold;
  final Color? valueColor;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 3 : 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 4, child: Text(label, style: AppTypography.caption.copyWith(fontSize: 13))),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 6,
            child: valueWidget ??
                Text(
                  value,
                  textAlign: TextAlign.end,
                  style: (bold ? AppTypography.bodyStrong : AppTypography.body).copyWith(color: valueColor),
                ),
          ),
        ],
      ),
    );
  }
}

/// Small rounded icon well used in tiles and metric cards.
class IconWell extends StatelessWidget {
  const IconWell(this.icon, {super.key, this.color = AppColors.primary, this.background, this.size = 40, this.iconSize = 20});

  final IconData icon;
  final Color color;
  final Color? background;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background ?? color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Icon(icon, color: color, size: iconSize),
      );
}

/// Thin progress bar with an animated fill.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, this.color = AppColors.primary, this.height = 8, this.trackColor = AppColors.neutralSoft});

  final double value;
  final Color color;
  final Color trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0, 1).toDouble()),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: height,
          backgroundColor: trackColor,
          valueColor: AlwaysStoppedAnimation(color),
        ),
      ),
    );
  }
}
