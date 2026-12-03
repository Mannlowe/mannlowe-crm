import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'app_card.dart';
import 'motion.dart';
import 'status_badge.dart';

/// KPI tile: icon, count-up number, label and an optional caption.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.format,
    this.icon,
    this.tone = BadgeTone.primary,
    this.caption,
    this.onTap,
  });

  final String label;
  final num value;

  /// e.g. `(v) => v.round().inrCompact`; defaults to a whole number.
  final String Function(num value)? format;
  final IconData? icon;
  final BadgeTone tone;
  final String? caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      semanticLabel: '$label: ${(format ?? (v) => v.round().toString())(value)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              if (icon != null) IconWell(icon!, color: tone.foreground, size: 32, iconSize: 18),
              const Spacer(),
              if (onTap != null) const Icon(Icons.arrow_outward_rounded, size: 16, color: AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: CountUp(value: value, format: format, style: AppTypography.metric),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTypography.caption.copyWith(fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
          if (caption != null)
            Text(caption!, style: AppTypography.caption.copyWith(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

/// 2-column (or [columns]) grid of [MetricCard]s with staggered entrance.
class MetricGrid extends StatelessWidget {
  const MetricGrid({super.key, required this.children, this.columns = 2, this.height = 144});

  final List<Widget> children;
  final int columns;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: _ratio(context, scale),
      children: staggered(children),
    );
  }

  double _ratio(BuildContext context, double scale) {
    final width = (MediaQuery.sizeOf(context).width.clamp(0, AppSpacing.maxContentWidth) - AppSpacing.lg * 2 - AppSpacing.md * (columns - 1)) / columns;
    return width / (height * scale);
  }
}
