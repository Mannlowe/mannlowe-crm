import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/models/app_data.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/call_request.dart';

/// Video consultations: request, schedule and join.
class CallRequestsScreen extends ConsumerStatefulWidget {
  const CallRequestsScreen({super.key});

  @override
  ConsumerState<CallRequestsScreen> createState() => _CallRequestsScreenState();
}

class _CallRequestsScreenState extends ConsumerState<CallRequestsScreen> {
  CallStatus? _filter;

  Future<void> _newRequest(AppData d) async {
    final s = ref.session;
    final tickets = d
        .ticketsFor(s)
        .where((t) => t.status.isActive && !d.callsOf(t.id).any((c) => c.status == CallStatus.requested || c.status == CallStatus.scheduled))
        .toList();
    final picked = await FormSheet.show<String>(
      context,
      title: 'Which request is the call about?',
      builder: (sheet) => tickets.isEmpty
          ? const EmptyStateWidget(title: 'No open ticket without a call', compact: true)
          : Column(
              children: [
                for (final t in tickets)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: ActionTile(
                      icon: Icons.confirmation_number_outlined,
                      title: '${t.number} · ${t.title}',
                      subtitle: t.status.label,
                      onTap: () => Navigator.of(sheet).pop(t.id),
                    ),
                  ),
              ],
            ),
    );
    if (picked != null && mounted) context.push(Routes.requestCall(picked));
  }

  Future<void> _schedule(CallRequest call, AppData d) async {
    String? host = call.hostId ?? d.assignedTechnician(call.ticketId)?.id;
    var at = call.preferredAt.isAfter(d.now) ? call.preferredAt : d.now.add(const Duration(hours: 2));
    final hosts = d.users.where((u) => u.active && (u.hasRole(UserRole.technician) || u.hasRole(UserRole.supervisor))).toList();
    final confirmed = await FormSheet.show<bool>(
      context,
      title: 'Schedule ${call.meetingId}',
      subtitle: d.ticket(call.ticketId)?.title,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setSheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppDropdown<String>(
              label: 'Host',
              value: host,
              options: [for (final u in hosts) DropdownOption(u.id, u.name, subtitle: u.title)],
              onChanged: (v) => setSheet(() => host = v),
            ),
            const SizedBox(height: AppSpacing.md),
            DateTimeField(
              label: 'Time',
              value: at,
              firstDate: d.now,
              lastDate: d.now.add(const Duration(days: 30)),
              onChanged: (v) => setSheet(() => at = v),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(label: 'Confirm slot', onPressed: host == null ? null : () => Navigator.of(sheet).pop(true)),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.actions.run(context, (s, a) => s.scheduleCall(actor: a, request: call, hostId: host!, at: at), success: 'Call scheduled');
  }

  Future<void> _cancel(CallRequest call) async {
    final ok = await ConfirmationBottomSheet.show(context, title: 'Cancel ${call.meetingId}?', confirmLabel: 'Cancel call', destructive: true);
    if (ok && mounted) {
      await ref.actions.run(context, (s, a) => s.finishCall.cancel(actor: a, request: call), success: 'Call cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final isClient = s.activeRole == UserRole.client;
    final calls = d.callsFor(s);
    final shown = _filter == null ? calls : calls.where((c) => c.status == _filter).toList();

    return AppScaffold.list(
      title: 'Video support',
      floatingActionButton: isClient
          ? FloatingActionButton.extended(onPressed: () => _newRequest(d), icon: const Icon(Icons.video_call_outlined), label: const Text('Request call'))
          : null,
      children: [
        FilterChipRow<CallStatus?>(
          options: const [null, ...CallStatus.values],
          selected: _filter,
          onSelected: (v) => setState(() => _filter = v),
          labelOf: (v) => v?.label ?? 'All',
          countOf: (v) => v == null ? calls.length : calls.where((c) => c.status == v).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          EmptyStateWidget(
            icon: Icons.videocam_off_outlined,
            title: calls.isEmpty ? 'No video calls yet' : 'Nothing in this list',
            message: calls.isEmpty && isClient ? 'Request one from any open ticket.' : null,
            compact: true,
          )
        else
          for (final c in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: AppCard(
                onTap: () => context.push(Routes.call(c.id)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(c.meetingId, style: AppTypography.label),
                        const SizedBox(width: AppSpacing.sm),
                        StatusBadge.call(c.status, dense: true),
                        const Spacer(),
                        Text(d.ticket(c.ticketId)?.number ?? '', style: AppTypography.caption),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(c.preferredAt.dateTimeLabel, style: AppTypography.bodyStrong),
                    Text(
                      'Requested by ${d.userName(c.requestedBy)}${c.hostId == null ? '' : ' · host ${d.userName(c.hostId)}'}',
                      style: AppTypography.caption,
                    ),
                    if (c.note.isNotEmpty) Text(c.note, style: AppTypography.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (c.status == CallStatus.requested || c.status == CallStatus.scheduled) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          if (!isClient && s.activeRole != UserRole.technician)
                            TextButton(onPressed: () => _schedule(c, d), child: Text(c.status == CallStatus.requested ? 'Schedule' : 'Change slot')),
                          if (c.status == CallStatus.scheduled)
                            TextButton(onPressed: () => context.push(Routes.call(c.id)), child: const Text('Join')),
                          if (c.requestedBy == s.user.id || (!isClient && s.activeRole != UserRole.technician))
                            TextButton(onPressed: () => _cancel(c), child: const Text('Cancel')),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
