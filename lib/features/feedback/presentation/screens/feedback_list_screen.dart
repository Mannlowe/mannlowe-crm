import 'package:flutter/material.dart' hide Feedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/feedback.dart';

enum _Band {
  all('All'),
  high('4★ and up'),
  low('Below 3★');

  const _Band(this.label);
  final String label;

  bool test(Feedback f) => switch (this) {
        all => true,
        high => f.average >= 4,
        low => f.average < 3,
      };
}

/// Customer ratings in scope: averages per question and every comment.
class FeedbackListScreen extends ConsumerStatefulWidget {
  const FeedbackListScreen({super.key});

  @override
  ConsumerState<FeedbackListScreen> createState() => _FeedbackListScreenState();
}

class _FeedbackListScreenState extends ConsumerState<FeedbackListScreen> {
  _Band _band = _Band.all;

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final all = d.feedbackFor(s).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final shown = all.where(_band.test).toList();

    double avg(int Function(Feedback f) pick) => all.isEmpty ? 0 : all.fold<int>(0, (sum, f) => sum + pick(f)) / all.length;
    final overall = all.isEmpty ? 0.0 : all.fold<double>(0, (sum, f) => sum + f.average) / all.length;

    return AppScaffold.list(
      title: 'Customer feedback',
      children: [
        if (all.isEmpty)
          const EmptyStateWidget(icon: Icons.star_outline_rounded, title: 'No feedback yet', message: 'Ratings appear after tickets are closed.')
        else ...[
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Text(overall.toStringAsFixed(1), style: AppTypography.display),
                    const SizedBox(width: AppSpacing.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RatingStars(value: overall, size: 22),
                        Text('${all.length} ratings', style: AppTypography.caption),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                for (final (label, value) in [
                  ('Engineer behaviour', avg((f) => f.behaviour)),
                  ('Resolution quality', avg((f) => f.resolution)),
                  ('Response time', avg((f) => f.responseTime)),
                  ('Overall satisfaction', avg((f) => f.overall)),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      children: [
                        Expanded(flex: 5, child: Text(label, style: AppTypography.caption.copyWith(fontSize: 13))),
                        Expanded(flex: 4, child: ProgressBar(value: value / 5, color: value >= 4 ? AppColors.success : AppColors.warning)),
                        const SizedBox(width: AppSpacing.sm),
                        Text(value.toStringAsFixed(1), style: AppTypography.bodyStrong),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilterChipRow<_Band>(
            options: _Band.values,
            selected: _band,
            onSelected: (b) => setState(() => _band = b),
            labelOf: (b) => b.label,
            countOf: (b) => all.where(b.test).length,
          ),
          const SizedBox(height: AppSpacing.md),
          if (shown.isEmpty)
            const EmptyStateWidget(title: 'No ratings in this band', compact: true)
          else
            for (final f in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: AppCard(
                  onTap: () => context.push(Routes.ticket(f.ticketId)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          RatingStars(value: f.average, size: 18),
                          const SizedBox(width: AppSpacing.sm),
                          Text(f.average.toStringAsFixed(1), style: AppTypography.bodyStrong),
                          const Spacer(),
                          Text(f.createdAt.dateLabel, style: AppTypography.caption),
                        ],
                      ),
                      if (f.comment.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text('“${f.comment}”', style: AppTypography.body),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '${d.ticket(f.ticketId)?.number ?? ''} · ${d.orgName(f.orgId)} · ${d.userName(f.technicianId.isEmpty ? null : f.technicianId)}',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }
}
