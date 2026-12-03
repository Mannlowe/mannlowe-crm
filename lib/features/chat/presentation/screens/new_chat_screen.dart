import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/conversation.dart';
import '../widgets/chat_people.dart';

/// Start a conversation, optionally linked to a ticket.
class NewChatScreen extends ConsumerStatefulWidget {
  const NewChatScreen({super.key});

  @override
  ConsumerState<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends ConsumerState<NewChatScreen> {
  final _title = TextEditingController();
  final Set<String> _people = {};
  String? _ticketId;
  String _query = '';
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_people.isEmpty) {
      setState(() => _error = 'Choose at least one person');
      return;
    }
    final d = ref.data;
    final ticket = d.ticket(_ticketId);
    final title = _title.text.trim().isNotEmpty
        ? _title.text.trim()
        : ticket != null
            ? '${ticket.number} · ${ticket.title}'
            : _people.map((id) => d.userName(id).split(' ').first).join(', ');
    final conversation = await ref.actions.call<Conversation>(
      context,
      (s, a) => s.startConversation(actor: a, title: title, participantIds: _people.toList(), ticketId: _ticketId),
    );
    if (conversation != null && mounted) context.pushReplacement(Routes.chat(conversation.id));
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final q = _query.trim().toLowerCase();
    final contacts = chatContacts(d, s).where((u) => q.isEmpty || u.name.toLowerCase().contains(q)).toList();
    final tickets = d.ticketsFor(s).where((t) => t.status.isActive).toList();

    return AppScaffold.list(
      title: 'New chat',
      bottomBar: PrimaryButton(label: 'Start chat', onPressed: _start),
      children: [
        AppTextField(controller: _title, label: 'Chat name (optional)'),
        const SizedBox(height: AppSpacing.md),
        AppDropdown<String?>(
          label: 'About a ticket (optional)',
          hint: 'No ticket',
          value: _ticketId,
          options: [
            const DropdownOption<String?>(null, 'No ticket'),
            for (final t in tickets) DropdownOption<String?>(t.id, '${t.number} · ${t.title}'),
          ],
          onChanged: (v) => setState(() => _ticketId = v),
        ),
        const SectionHeader('People'),
        SearchField(hint: 'Search by name', onChanged: (v) => setState(() => _query = v)),
        if (_error != null) Text(_error!, style: AppTypography.caption.copyWith(color: Theme.of(context).colorScheme.error)),
        const SizedBox(height: AppSpacing.sm),
        if (contacts.isEmpty)
          const EmptyStateWidget(title: 'No contacts', compact: true)
        else
          for (final u in contacts)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              secondary: UserAvatar(name: u.name, seed: u.photoSeed),
              title: Text(u.name, style: AppTypography.bodyStrong),
              subtitle: Text(u.roles.map((r) => r.label).join(', '), style: AppTypography.caption),
              value: _people.contains(u.id),
              onChanged: (on) => setState(() {
                on == true ? _people.add(u.id) : _people.remove(u.id);
                _error = null;
              }),
            ),
      ],
    );
  }
}
