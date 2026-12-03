import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_info.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/providers.dart';

/// Configuration hub (administrator).
class AdminSettingsScreen extends ConsumerWidget {
  const AdminSettingsScreen({super.key});

  Future<void> _announce(BuildContext context, WidgetRef ref) async {
    final result = await FormSheet.show<(String, String, Set<UserRole>)>(
      context,
      title: 'System announcement',
      subtitle: 'Delivered as an in-app notification (demo).',
      builder: (_) => const _AnnouncementForm(),
    );
    if (result == null || !context.mounted) return;
    final (title, message, audience) = result;
    final count = await ref.actions.call<int>(context, (s, a) => s.sendAnnouncement(actor: a, title: title, message: message, audience: audience));
    if (count != null && context.mounted) AppSnack.show(context, 'Announcement sent to $count people');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.session;
    final sections = <(String, List<(IconData, String, String, VoidCallback)>)>[
      ('Service desk', [
        (Icons.category_outlined, 'Service categories', 'Complaint types', () => context.push(Routes.adminCategories)),
        (Icons.timer_outlined, 'SLA policies', 'Response and resolution targets', () => context.push(Routes.adminSla)),
        (Icons.rule_rounded, 'Workflow rules', 'Duplicates, warranty, closure evidence', () => context.push(Routes.adminWorkflow)),
        (Icons.inventory_2_outlined, 'Inventory', 'Spare part stock and prices', () => context.push(Routes.adminInventory)),
      ]),
      ('Money', [
        (Icons.percent_rounded, 'Tax & billing', 'GST, labour rate, payment terms', () => context.push(Routes.adminBilling)),
        (Icons.credit_card_outlined, 'Payment configuration', 'Demo methods only', () => context.push(Routes.adminPaymentConfig)),
      ]),
      ('Access', [
        (Icons.admin_panel_settings_outlined, 'Roles & permissions', 'What each role may do', () => context.push(Routes.adminRoles)),
        (Icons.apartment_outlined, 'Organisations', 'Client accounts', () => context.push(Routes.adminOrganizations)),
        (Icons.history_edu_outlined, 'Audit log', 'Who changed what', () => context.push(Routes.audit)),
      ]),
      ('Prototype', [
        (Icons.campaign_outlined, 'Send announcement', 'Notify everyone or a role', () => _announce(context, ref)),
        (Icons.restart_alt_rounded, 'Demo data', 'Reset, simulate errors', () => context.push(Routes.adminDemo)),
        (Icons.terminal_rounded, 'Local API console', 'The in-app backend', () => context.push(Routes.adminApiConsole)),
      ]),
    ];

    return TabPage(
      title: 'Settings',
      subtitle: 'FIMER Care $kAppVersion',
      children: [
        AppCard(
          onTap: () => context.push(Routes.profile),
          child: Row(
            children: [
              UserAvatar(name: s.user.name, seed: s.user.photoSeed, size: 52),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.user.name, style: AppTypography.heading),
                    Text('${s.activeRole.label} · ${s.user.email}', style: AppTypography.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
        for (final (label, items) in sections) ...[
          SectionHeader(label),
          for (final (icon, title, subtitle, onTap) in items)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(icon: icon, title: title, subtitle: subtitle, onTap: onTap),
            ),
        ],
        const SizedBox(height: AppSpacing.md),
        SecondaryButton(label: 'Change password', icon: Icons.lock_reset_rounded, onPressed: () => context.push(Routes.changePassword)),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          label: 'Sign out',
          icon: Icons.logout_rounded,
          destructive: true,
          onPressed: () async {
            final ok = await ConfirmationBottomSheet.show(context, title: 'Sign out?', confirmLabel: 'Sign out');
            if (ok) await ref.read(sessionProvider.notifier).signOut();
          },
        ),
      ],
    );
  }
}

class _AnnouncementForm extends StatefulWidget {
  const _AnnouncementForm();

  @override
  State<_AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends State<_AnnouncementForm> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _message = TextEditingController();
  final Set<UserRole> _audience = {};

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(controller: _title, label: 'Title', validator: (v) => Validators.minLength(v, 3, 'Title')),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _message, label: 'Message', maxLines: 3, minLines: 2, validator: (v) => Validators.minLength(v, 5, 'Message')),
            const SizedBox(height: AppSpacing.md),
            const Text('Audience (none selected = everyone)', style: AppTypography.caption),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final r in UserRole.values)
                  FilterChip(label: Text(r.label), selected: _audience.contains(r), onSelected: (on) => setState(() => on ? _audience.add(r) : _audience.remove(r))),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Send announcement',
              onPressed: () {
                if (_form.currentState!.validate()) Navigator.of(context).pop((_title.text, _message.text, _audience));
              },
            ),
          ],
        ),
      );
}
