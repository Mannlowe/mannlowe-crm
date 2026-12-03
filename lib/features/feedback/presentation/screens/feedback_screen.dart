import 'package:flutter/material.dart' hide Feedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/feedback.dart';

/// 1-5 star rating of a closed ticket (client only), read-only once sent.
class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  static const _questions = ['Engineer behaviour', 'Resolution quality', 'Response time', 'Overall satisfaction'];

  final _ratings = [0, 0, 0, 0];
  final _comment = TextEditingController();
  bool _justSent = false;
  bool _showErrors = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_ratings.any((r) => r == 0)) {
      setState(() => _showErrors = true);
      return;
    }
    final ok = await ref.actions.run(
      context,
      (s, actor) => s.submitFeedback(
        actor: actor,
        ticketId: widget.ticketId,
        behaviour: _ratings[0],
        resolution: _ratings[1],
        responseTime: _ratings[2],
        overall: _ratings[3],
        comment: _comment.text,
      ),
    );
    if (ok && mounted) setState(() => _justSent = true);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(widget.ticketId);
    if (ticket == null || !d.ticketsFor(s).any((t) => t.id == ticket.id)) {
      return const AppScaffold(title: 'Feedback', body: PermissionDeniedState(message: 'This ticket is not part of your account.'));
    }
    final existing = d.feedbackOf(ticket.id);
    if (existing != null) return _Sent(feedback: existing, number: ticket.number, celebrate: _justSent);

    if (ticket.status != TicketStatus.closed || s.activeRole != UserRole.client) {
      return AppScaffold(
        title: 'Feedback',
        subtitle: ticket.number,
        body: EmptyStateWidget(
          icon: Icons.star_outline_rounded,
          title: s.activeRole != UserRole.client ? 'No feedback yet' : 'Not available yet',
          message: s.activeRole != UserRole.client
              ? 'The client has not rated this ticket.'
              : 'You can rate the service once ${ticket.number} is closed.',
        ),
      );
    }

    final engineer = d.assignedTechnician(ticket.id);
    return AppScaffold.list(
      title: 'Rate the service',
      subtitle: '${ticket.number} · ${ticket.title}',
      bottomBar: PrimaryButton(label: 'Send feedback', onPressed: _submit),
      children: [
        if (engineer != null) ...[
          AppCard(
            child: Row(
              children: [
                UserAvatar(name: engineer.name, seed: engineer.photoSeed, size: 48),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(engineer.name, style: AppTypography.bodyStrong),
                      Text('Your service engineer', style: AppTypography.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        for (var i = 0; i < _questions.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: AppCard(
              borderColor: _showErrors && _ratings[i] == 0 ? AppColors.error : AppColors.border,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_questions[i], style: AppTypography.bodyStrong),
                  const SizedBox(height: AppSpacing.xs),
                  RatingStars(value: _ratings[i].toDouble(), size: 34, onChanged: (v) => setState(() => _ratings[i] = v)),
                  if (_showErrors && _ratings[i] == 0)
                    Text('Choose 1 to 5 stars', style: AppTypography.caption.copyWith(color: AppColors.error)),
                ],
              ),
            ),
          ),
        AppTextField(
          controller: _comment,
          label: 'Comments (optional)',
          hint: 'What went well? What could be better?',
          maxLines: 4,
          minLines: 3,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    );
  }
}

class _Sent extends StatelessWidget {
  const _Sent({required this.feedback, required this.number, required this.celebrate});
  final Feedback feedback;
  final String number;
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    return AppScaffold.list(
      title: 'Feedback',
      subtitle: number,
      children: [
        const SizedBox(height: AppSpacing.lg),
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: celebrate && !MediaQuery.disableAnimationsOf(context) ? 0.6 : 1, end: 1),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: const IconWell(Icons.favorite_rounded, color: AppColors.success, background: AppColors.successSoft, size: 72, iconSize: 36),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(celebrate ? 'Thank you for your feedback' : 'Feedback received', textAlign: TextAlign.center, style: AppTypography.title),
        const SizedBox(height: AppSpacing.xs),
        Text('Sent ${feedback.createdAt.dateLabel}', textAlign: TextAlign.center, style: AppTypography.caption),
        const SizedBox(height: AppSpacing.xl),
        AppCard(
          child: Column(
            children: [
              for (final (label, value) in [
                ('Engineer behaviour', feedback.behaviour),
                ('Resolution quality', feedback.resolution),
                ('Response time', feedback.responseTime),
                ('Overall satisfaction', feedback.overall),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Expanded(child: Text(label, style: AppTypography.body)),
                      RatingStars(value: value.toDouble(), size: 18),
                    ],
                  ),
                ),
              if (feedback.comment.isNotEmpty) ...[
                const Divider(),
                Text('“${feedback.comment}”', style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
