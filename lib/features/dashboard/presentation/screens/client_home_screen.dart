import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/providers/providers.dart';

/// Client dashboard: hero call-to-action, key numbers, what needs the client's
/// attention (estimates to approve, balances to pay, feedback to give) and the
/// latest active requests. Everything is derived from the shared data snapshot.
class ClientHomeScreen extends ConsumerWidget {
  const ClientHomeScreen({super.key});

  String _greeting(DateTime now) {
    final h = now.hour;
    return h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final tickets = d.ticketsFor(s);
    final active = tickets.where((t) => t.status.isActive).toList();
    final pendingEstimates = d.pendingEstimatesFor(s);
    final invoices = d.invoicesFor(s);
    final owing = invoices.where((i) => d.outstanding(i) > 0).toList();
    final outstanding = owing.fold<int>(0, (sum, i) => sum + d.outstanding(i));
    final needFeedback = tickets.where((t) => t.status == TicketStatus.closed && d.feedbackOf(t.id) == null).toList();
    final unreadChat = d.totalUnreadChat(s);
    final canCreate = ref.can(Permission.createTicket);

    final attention = <Widget>[
      for (final e in pendingEstimates)
        ActionTile(
          icon: Icons.request_quote_outlined,
          tone: BadgeTone.warning,
          title: 'Approve estimate ${e.number}',
          subtitle: '${e.totalPaise.inr} · ${d.ticket(e.ticketId)?.number ?? ''}',
          onTap: () => context.push(Routes.estimate(e.id)),
        ),
      for (final i in owing)
        ActionTile(
          icon: Icons.receipt_long_outlined,
          tone: d.isOverdue(i) ? BadgeTone.danger : BadgeTone.primary,
          title: '${d.isOverdue(i) ? 'Overdue: ' : ''}Invoice ${i.number}',
          subtitle: '${d.outstanding(i).inr} due ${i.dueAt.dateLabel}',
          onTap: () => context.push(Routes.invoice(i.id)),
        ),
      for (final t in needFeedback)
        ActionTile(
          icon: Icons.star_outline_rounded,
          title: 'Rate the service on ${t.number}',
          subtitle: t.title,
          onTap: () => context.push(Routes.feedback(t.id)),
        ),
    ];

    return TabPage(
      title: 'Hello, ${s.user.name.split(' ').first}',
      subtitle: '${_greeting(d.now)} · ${d.orgName(s.user.orgId)}',
      children: [
        ParallaxHero(
          height: 172,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Need service?', style: AppTypography.title.copyWith(color: Colors.white, fontSize: 22)),
              const SizedBox(height: 4),
              Text('Raise a request and follow every step live.', style: AppTypography.body.copyWith(color: Colors.white70)),
              const Spacer(),
              Row(
                children: [
                  if (canCreate)
                    ElevatedButton.icon(
                      onPressed: () => context.push(Routes.newTicket),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('New request'),
                      style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: Colors.white, foregroundColor: AppColors.primary),
                    ),
                  const Spacer(),
                  Text('${active.length} active', style: AppTypography.bodyStrong.copyWith(color: Colors.white)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        MetricGrid(
          children: [
            MetricCard(label: 'Active requests', value: active.length, icon: Icons.confirmation_number_outlined, onTap: () => context.go(Routes.clientTickets)),
            MetricCard(
              label: 'Awaiting your approval',
              value: pendingEstimates.length,
              icon: Icons.request_quote_outlined,
              tone: BadgeTone.warning,
              onTap: pendingEstimates.isEmpty ? null : () => context.push(Routes.estimates),
            ),
            MetricCard(
              label: 'Outstanding balance',
              value: outstanding,
              format: (v) => v.round().inrCompact,
              icon: Icons.account_balance_wallet_outlined,
              tone: outstanding > 0 ? BadgeTone.danger : BadgeTone.success,
              onTap: () => context.go(Routes.clientPayments),
            ),
            MetricCard(label: 'Unread messages', value: unreadChat, icon: Icons.chat_bubble_outline_rounded, onTap: () => context.go(Routes.clientChat)),
          ],
        ),
        SectionHeader('Quick access'),
        QuickActionRow(
          actions: [
            QuickActionButton(icon: Icons.solar_power_outlined, label: 'My equipment', onTap: () => context.push(Routes.assets)),
            QuickActionButton(icon: Icons.history_rounded, label: 'Service history', onTap: () => context.push(Routes.serviceHistory)),
            QuickActionButton(icon: Icons.videocam_outlined, label: 'Video support', onTap: () => context.push(Routes.calls)),
            QuickActionButton(icon: Icons.star_outline_rounded, label: 'Feedback', badge: needFeedback.length, onTap: () => context.push(Routes.feedbackList)),
          ],
        ),
        if (attention.isNotEmpty) ...[
          const SectionHeader('Needs your attention'),
          for (var i = 0; i < attention.length; i++) Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: FadeSlideIn(index: i, child: attention[i])),
        ],
        SectionHeader('Active requests', actionLabel: active.length > 3 ? 'See all' : null, onAction: () => context.go(Routes.clientTickets)),
        if (active.isEmpty)
          const AppCard(child: EmptyStateWidget(icon: Icons.check_circle_outline_rounded, title: 'All clear', message: 'You have no open service requests.', compact: true))
        else
          for (var i = 0; i < active.take(3).length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: TicketCard(ticket: active[i], data: d, index: i, onTap: () => context.push(Routes.ticket(active[i].id))),
            ),
      ],
    );
  }
}
