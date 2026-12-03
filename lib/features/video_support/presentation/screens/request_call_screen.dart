import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';

/// Ask for a video consultation on a ticket.
class RequestCallScreen extends ConsumerStatefulWidget {
  const RequestCallScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<RequestCallScreen> createState() => _RequestCallScreenState();
}

class _RequestCallScreenState extends ConsumerState<RequestCallScreen> {
  final _note = TextEditingController();
  DateTime? _at;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final at = _at;
    if (at == null || !at.isAfter(ref.data.now)) {
      setState(() => _error = 'Pick a time in the future');
      return;
    }
    final ok = await ref.actions.run(
      context,
      (s, actor) => s.requestCall(actor: actor, ticketId: widget.ticketId, preferredAt: at, note: _note.text),
      success: 'Video call requested',
    );
    if (ok && mounted) context.pushReplacement(Routes.calls);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(widget.ticketId);
    if (ticket == null || !d.ticketsFor(s).any((t) => t.id == ticket.id)) {
      return const AppScaffold(title: 'Video support', body: PermissionDeniedState(message: 'This ticket is not part of your account.'));
    }
    final pending = d.callsOf(ticket.id).where((c) => c.status == CallStatus.requested || c.status == CallStatus.scheduled).toList();

    if (ticket.status.isTerminal || pending.isNotEmpty) {
      return AppScaffold(
        title: 'Request a video call',
        subtitle: ticket.number,
        body: EmptyStateWidget(
          icon: Icons.videocam_outlined,
          title: pending.isNotEmpty ? 'A call is already booked' : 'Ticket is closed',
          message: pending.isNotEmpty
              ? '${pending.first.meetingId} · ${pending.first.preferredAt.dateTimeLabel}'
              : 'Video support is available while a ticket is open.',
          actionLabel: pending.isNotEmpty ? 'Open call' : null,
          onAction: pending.isNotEmpty ? () => context.push(Routes.call(pending.first.id)) : null,
        ),
      );
    }

    return AppScaffold.list(
      title: 'Request a video call',
      subtitle: '${ticket.number} · ${ticket.title}',
      bottomBar: PrimaryButton(label: 'Send request', onPressed: _submit),
      children: [
        AppCard(
          child: Row(
            children: [
              const IconWell(Icons.videocam_outlined),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'A support engineer confirms the slot, then you can join from the app. (Demo: no real video connection is made.)',
                  style: AppTypography.body,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        DateTimeField(
          label: 'Preferred date and time',
          value: _at,
          firstDate: d.now,
          lastDate: d.now.add(const Duration(days: 30)),
          errorText: _error,
          onChanged: (v) => setState(() {
            _at = v;
            _error = null;
          }),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _note,
          label: 'What should the engineer look at? (optional)',
          maxLines: 4,
          minLines: 3,
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    );
  }
}
