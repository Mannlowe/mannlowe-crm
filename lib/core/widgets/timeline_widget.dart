import 'package:flutter/material.dart';

import '../../app/theme/app_animations.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../features/tickets/domain/entities/activity_event.dart';
import '../../shared/enums/workflow_enums.dart';
import '../../shared/models/app_data.dart';
import '../extensions/formatters.dart';
import 'category_icons.dart';
import 'motion.dart';

/// Vertical ticket history. The rail draws in once on first build (restrained
/// progress animation); the newest event is highlighted.
class TimelineWidget extends StatefulWidget {
  const TimelineWidget({super.key, required this.events, required this.data, this.maxItems, this.newestFirst = true});

  final List<ActivityEvent> events;
  final AppData data;

  /// Collapse to this many events with a "Show all" toggle.
  final int? maxItems;
  final bool newestFirst;

  @override
  State<TimelineWidget> createState() => _TimelineWidgetState();
}

class _TimelineWidgetState extends State<TimelineWidget> {
  bool _expanded = false;

  Color _tone(ActivityKind k) => switch (k) {
        ActivityKind.escalation => AppColors.error,
        ActivityKind.closure || ActivityKind.payment || ActivityKind.feedback => AppColors.success,
        ActivityKind.rma || ActivityKind.expense || ActivityKind.parts => AppColors.warning,
        _ => AppColors.primary,
      };

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.events]..sort((a, b) => widget.newestFirst ? b.at.compareTo(a.at) : a.at.compareTo(b.at));
    final limit = widget.maxItems;
    final shown = (!_expanded && limit != null && sorted.length > limit) ? sorted.take(limit).toList() : sorted;
    if (sorted.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text('No activity yet.', style: AppTypography.caption.copyWith(fontSize: 13)),
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppAnimations.of(context, AppAnimations.slow),
      curve: Curves.easeOut,
      builder: (context, progress, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < shown.length; i++)
            FadeSlideIn(
              key: ValueKey(shown[i].id),
              index: i,
              offset: 8,
              child: _Row(
                event: shown[i],
                data: widget.data,
                color: _tone(shown[i].kind),
                first: i == 0,
                last: i == shown.length - 1,
                highlight: widget.newestFirst ? i == 0 : i == shown.length - 1,
                railProgress: progress,
              ),
            ),
          if (limit != null && sorted.length > limit)
            Padding(
              padding: const EdgeInsets.only(left: 36),
              child: TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(_expanded ? 'Show less' : 'Show all ${sorted.length} events'),
              ),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.event,
    required this.data,
    required this.color,
    required this.first,
    required this.last,
    required this.highlight,
    required this.railProgress,
  });

  final ActivityEvent event;
  final AppData data;
  final Color color;
  final bool first;
  final bool last;
  final bool highlight;
  final double railProgress;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: highlight ? color : color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(activityIcon(event.kind), size: 15, color: highlight ? Colors.white : color),
                ),
                if (!last)
                  Expanded(
                    child: FractionallySizedBox(
                      heightFactor: railProgress,
                      alignment: Alignment.topCenter,
                      child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 2), color: AppColors.border),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.message, style: highlight ? AppTypography.bodyStrong : AppTypography.body),
                  const SizedBox(height: 2),
                  Text(
                    '${data.userName(event.actorId)} · ${event.at.dateTimeLabel}',
                    style: AppTypography.caption.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
