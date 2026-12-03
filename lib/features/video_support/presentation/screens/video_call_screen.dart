import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/call_request.dart';

enum _Phase { lobby, waiting, connected }

/// A stand-in for the Jitsi meeting: meeting id, waiting / connected / ended
/// states and call controls. No real network or media is used.
class VideoCallScreen extends ConsumerStatefulWidget {
  const VideoCallScreen({super.key, required this.callId});
  final String callId;

  @override
  ConsumerState<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends ConsumerState<VideoCallScreen> {
  _Phase _phase = _Phase.lobby;
  Timer? _connect;
  Timer? _tick;
  int _seconds = 0;
  bool _muted = false;
  bool _cameraOff = false;

  @override
  void dispose() {
    _connect?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  void _join() {
    setState(() => _phase = _Phase.waiting);
    _connect = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _phase = _Phase.connected);
      _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
    });
  }

  Future<void> _hangUp(CallRequest call) async {
    _connect?.cancel();
    _tick?.cancel();
    if (_phase == _Phase.connected) {
      await ref.actions.run(context, (s, a) => s.finishCall.complete(actor: a, request: call, durationSeconds: _seconds));
    }
    if (mounted) setState(() => _phase = _Phase.lobby);
  }

  String get _clock => '${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final call = d.calls.where((c) => c.id == widget.callId).firstOrNull;
    if (call == null || !d.callsFor(s).any((c) => c.id == call.id)) {
      return const AppScaffold(title: 'Video call', body: PermissionDeniedState(message: 'This call is not available to you.'));
    }
    final ticket = d.ticket(call.ticketId);
    final inRoom = _phase != _Phase.lobby && call.status == CallStatus.scheduled;

    if (inRoom) return _room(call);

    return AppScaffold.list(
      title: 'Video call',
      subtitle: ticket == null ? null : '${ticket.number} · ${ticket.title}',
      bottomBar: call.status == CallStatus.scheduled ? PrimaryButton(label: 'Join call', icon: Icons.videocam_rounded, onPressed: _join) : null,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Meeting ${call.meetingId}', style: AppTypography.heading)),
                  StatusBadge.call(call.status),
                  IconButton(
                    tooltip: 'Copy meeting ID',
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: call.meetingId));
                      AppSnack.show(context, 'Meeting ID copied');
                    },
                  ),
                ],
              ),
              InfoRow('When', call.preferredAt.dateTimeLabel),
              InfoRow('Requested by', d.userName(call.requestedBy)),
              InfoRow('Host', call.hostId == null ? 'To be confirmed' : d.userName(call.hostId)),
              if (call.durationSeconds != null) InfoRow('Duration', '${(call.durationSeconds! / 60).ceil()} min'),
              if (call.note.isNotEmpty) InfoRow('Note', call.note),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        switch (call.status) {
          CallStatus.requested => const EmptyStateWidget(
              icon: Icons.hourglass_empty_rounded,
              title: 'Waiting for confirmation',
              message: 'Support will confirm the slot and host.',
              compact: true,
            ),
          CallStatus.scheduled => const EmptyStateWidget(
              icon: Icons.videocam_outlined,
              title: 'Ready when you are',
              message: 'Demo meeting room – no real video connection is made.',
              compact: true,
            ),
          CallStatus.completed => const EmptyStateWidget(icon: Icons.check_circle_outline_rounded, title: 'Call ended', compact: true),
          CallStatus.cancelled => const EmptyStateWidget(icon: Icons.cancel_outlined, title: 'Call cancelled', compact: true),
        },
      ],
    );
  }

  Widget _room(CallRequest call) {
    final d = ref.data;
    final s = ref.session;
    final otherId = call.requestedBy == s.user.id ? call.hostId : call.requestedBy;
    final other = d.userName(otherId);
    return Scaffold(
      backgroundColor: AppColors.textMain,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(call.meetingId, style: AppTypography.label.copyWith(color: Colors.white70)),
                  ),
                  const StatusBadge('DEMO', tone: BadgeTone.warning),
                ],
              ),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      UserAvatar(name: other, size: 96, ring: true),
                      const SizedBox(height: AppSpacing.lg),
                      Text(other, style: AppTypography.title.copyWith(color: Colors.white)),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _phase == _Phase.waiting ? 'Waiting for $other to join…' : 'Connected · $_clock',
                        style: AppTypography.body.copyWith(color: Colors.white70),
                      ),
                      if (_cameraOff) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text('Your camera is off', style: AppTypography.caption.copyWith(color: Colors.white54)),
                      ],
                    ],
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Control(
                    icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    label: _muted ? 'Unmute' : 'Mute',
                    onTap: () => setState(() => _muted = !_muted),
                  ),
                  const SizedBox(width: AppSpacing.xl),
                  _Control(icon: Icons.call_end_rounded, label: 'End call', color: AppColors.error, onTap: () => _hangUp(call)),
                  const SizedBox(width: AppSpacing.xl),
                  _Control(
                    icon: _cameraOff ? Icons.videocam_off_rounded : Icons.videocam_rounded,
                    label: _cameraOff ? 'Start video' : 'Stop video',
                    onTap: () => setState(() => _cameraOff = !_cameraOff),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

class _Control extends StatelessWidget {
  const _Control({required this.icon, required this.label, required this.onTap, this.color});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: color ?? Colors.white24,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: Icon(icon, color: Colors.white, size: 26)),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(label, style: AppTypography.caption.copyWith(color: Colors.white70)),
          ],
        ),
      );
}
