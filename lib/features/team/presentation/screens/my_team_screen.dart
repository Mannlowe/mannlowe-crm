import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/models/app_data.dart';
import '../../../../shared/providers/providers.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../role_management/domain/entities/session.dart';

/// My Team (KT 8.17): members, assigned engineers, hierarchy and contacts.
class MyTeamScreen extends ConsumerWidget {
  const MyTeamScreen({super.key});

  /// Section title -> members, by role.
  List<(String, List<AppUser>)> _team(AppData d, Session s) {
    final me = s.user.id;
    List<AppUser> users(Iterable<String?> ids) => ids.nonNulls.toSet().where((id) => id != me).map(d.user).nonNulls.toList();
    switch (s.activeRole) {
      case UserRole.technician:
        final lead = d.profile(me)?.reportsTo;
        return [
          ('Team lead', users([lead])),
          ('Teammates', lead == null ? const [] : d.teamOf(lead).where((u) => u.id != me).toList()),
        ];
      case UserRole.supervisor:
        return [('Engineers reporting to you', d.teamOf(me)), ('Other engineers', d.technicianUsers.where((u) => d.profile(u.id)?.reportsTo != me).toList())];
      case UserRole.manager:
        final engineers = d.ticketsFor(s).map((t) => d.assignedTechnician(t.id)?.id);
        return [('Engineers on your accounts', users(engineers))];
      case UserRole.client:
        final engineers = d.ticketsFor(s).map((t) => d.assignedTechnician(t.id)?.id);
        return [('Account manager', users([d.org(s.user.orgId)?.managerId])), ('Your engineers', users(engineers))];
      case UserRole.admin:
        return [('Staff', d.users.where((u) => u.id != me && !u.hasRole(UserRole.client)).toList())];
    }
  }

  void _member(BuildContext context, WidgetRef ref, AppUser u) {
    final d = ref.data;
    final profile = d.profile(u.id);
    FormSheet.show<void>(
      context,
      title: u.name,
      subtitle: u.roles.map((r) => r.label).join(', '),
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoRow('Phone', u.phone),
          InfoRow('Email', u.email),
          if (profile != null) ...[
            InfoRow('Zone', profile.zone),
            InfoRow('Reports to', d.userName(profile.reportsTo)),
            InfoRow('Active jobs', '${d.activeJobCount(u.id)}'),
            InfoRow('Skills', profile.skills.join(', ')),
          ],
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: 'Chat',
            icon: Icons.chat_bubble_outline_rounded,
            onPressed: () async {
              final existing = d.conversationsFor(ref.session).where((c) => c.ticketId == null && c.participantIds.length == 2 && c.participantIds.contains(u.id)).firstOrNull;
              Navigator.of(sheet).pop();
              if (existing != null) {
                context.push(Routes.chat(existing.id));
                return;
              }
              final c = await ref.actions.call(context, (s, a) => s.startConversation(actor: a, title: '${u.name} · ${a.user.name}', participantIds: [u.id]));
              if (c != null && context.mounted) context.push(Routes.chat(c.id));
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Copy phone number',
            icon: Icons.call_outlined,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: u.phone));
              Navigator.of(sheet).pop();
              AppSnack.show(context, 'Phone number copied');
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final sections = _team(d, ref.session).where((s) => s.$2.isNotEmpty).toList();
    return AppScaffold.list(
      title: 'My team',
      children: [
        if (sections.isEmpty)
          const EmptyStateWidget(icon: Icons.groups_outlined, title: 'No team members yet', message: 'People appear here once jobs are assigned.'),
        for (final (title, members) in sections) ...[
          SectionHeader('$title (${members.length})'),
          for (final u in members)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                onTap: () => _member(context, ref, u),
                child: Row(
                  children: [
                    UserAvatar(name: u.name, seed: u.photoSeed),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.name, style: AppTypography.bodyStrong),
                          Text(u.title.isNotEmpty ? u.title : u.roles.first.label, style: AppTypography.caption),
                        ],
                      ),
                    ),
                    if (d.profile(u.id) != null) StatusBadge.availability(d.availabilityOf(u.id), dense: true),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
