import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/chat_people.dart';

/// Invite more people into a conversation (KT 7.10).
class InviteUsersScreen extends ConsumerStatefulWidget {
  const InviteUsersScreen({super.key, required this.conversationId});
  final String conversationId;

  @override
  ConsumerState<InviteUsersScreen> createState() => _InviteUsersScreenState();
}

class _InviteUsersScreenState extends ConsumerState<InviteUsersScreen> {
  final Set<String> _picked = {};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final c = d.conversationsFor(s).where((x) => x.id == widget.conversationId).firstOrNull;
    if (c == null) {
      return const AppScaffold(title: 'Invite people', body: EmptyStateWidget(title: 'Conversation not found'));
    }
    final q = _query.trim().toLowerCase();
    final candidates = chatContacts(d, s).where((u) => !c.participantIds.contains(u.id) && (q.isEmpty || u.name.toLowerCase().contains(q))).toList();

    return AppScaffold.list(
      title: 'Invite people',
      subtitle: c.title,
      bottomBar: PrimaryButton(
        label: _picked.isEmpty ? 'Select people' : 'Invite ${_picked.length}',
        onPressed: _picked.isEmpty
            ? null
            : () async {
                final ok = await ref.actions.run(
                  context,
                  (sv, a) => sv.inviteToConversation(actor: a, conversation: c, userIds: _picked.toList()),
                  success: 'Invitation sent',
                );
                if (ok && context.mounted) Navigator.of(context).maybePop();
              },
      ),
      children: [
        SearchField(hint: 'Search by name', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.sm),
        if (candidates.isEmpty)
          const EmptyStateWidget(title: 'Nobody else to invite', compact: true)
        else
          for (final u in candidates)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              secondary: UserAvatar(name: u.name, seed: u.photoSeed),
              title: Text(u.name, style: AppTypography.bodyStrong),
              subtitle: Text(u.roles.map((r) => r.label).join(', '), style: AppTypography.caption),
              value: _picked.contains(u.id),
              onChanged: (on) => setState(() => on == true ? _picked.add(u.id) : _picked.remove(u.id)),
            ),
      ],
    );
  }
}
