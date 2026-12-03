import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/usecases/create_ticket.dart';
import '../../domain/usecases/save_attachments.dart';

/// Client raises a service request. Duplicate and warranty rules run as soon
/// as the equipment and service type are chosen, so nothing surprises the
/// client after pressing submit.
class CreateTicketScreen extends ConsumerStatefulWidget {
  const CreateTicketScreen({super.key});

  @override
  ConsumerState<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends ConsumerState<CreateTicketScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final List<AttachmentDraft> _drafts = [];

  String? _assetId;
  String? _categoryId;
  TicketPriority _priority = TicketPriority.medium;
  TicketPreflight _preflight = const TicketPreflight();
  int _preflightRun = 0;
  Ticket? _created;
  bool _readQuery = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_readQuery) return;
    _readQuery = true;
    // Customer details are prefilled from the signed-in account (editable).
    final user = ref.session.user;
    _name.text = user.name;
    _phone.text = user.phone;
    _email.text = user.email;
    // "Raise a request" on an equipment page preselects that equipment.
    if (GoRouter.maybeOf(context) != null) {
      final preselected = GoRouterState.of(context).uri.queryParameters['asset'];
      if (preselected != null && ref.data.assetsFor(ref.session).any((a) => a.id == preselected)) {
        _selectAsset(preselected);
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    super.dispose();
  }

  /// Choosing equipment also fills its installation address.
  void _selectAsset(String? id) {
    _assetId = id;
    final asset = ref.data.asset(id);
    if (asset != null) _address.text = asset.address;
  }

  Future<void> _check() async {
    final asset = _assetId, category = _categoryId;
    final run = ++_preflightRun;
    if (asset == null || category == null) {
      setState(() => _preflight = const TicketPreflight());
      return;
    }
    final result = await ref.services.checkTicketRequest(assetId: asset, categoryId: category);
    if (mounted && run == _preflightRun) setState(() => _preflight = result);
  }

  Future<void> _addFiles() async {
    final picked = await AttachmentPickerSheet.show(context, title: 'Add a photo of the problem');
    if (picked != null && mounted) setState(() => _drafts.addAll(picked));
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final orgId = ref.session.user.orgId;
    final ticket = await ref.actions.call<Ticket>(
      context,
      (s, actor) => s.createTicket(
        actor: actor,
        orgId: orgId!,
        assetId: _assetId!,
        categoryId: _categoryId!,
        priority: _priority,
        title: _title.text,
        description: _description.text,
        contactName: _name.text,
        contactPhone: _phone.text,
        contactEmail: _email.text,
        siteAddress: _address.text,
        attachments: _drafts,
      ),
    );
    if (ticket != null && mounted) setState(() => _created = ticket);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    if (!ref.can(Permission.createTicket)) {
      return const AppScaffold(title: 'New service request', body: PermissionDeniedState(message: 'Only clients can raise service requests.'));
    }
    final created = _created;
    if (created != null) return _Confirmation(ticket: created);

    final assets = d.assetsFor(s);
    final asset = d.asset(_assetId);
    final categories = d.categories.where((c) => c.active).toList();
    final duplicate = _preflight.duplicateOf;

    return AppScaffold(
      title: 'New service request',
      subtitle: d.orgName(s.user.orgId),
      bottomBar: PrimaryButton(label: 'Submit request', onPressed: duplicate == null ? _submit : null),
      body: Form(
        key: _form,
        child: ListView(
          padding: pagePadding(context),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            AppDropdown<String>(
              label: 'Equipment',
              hint: 'Which equipment needs service?',
              value: _assetId,
              options: [for (final a in assets) DropdownOption(a.id, a.name, subtitle: '${a.model} · ${a.serialNumber}')],
              validator: (v) => v == null ? 'Select the equipment' : null,
              onChanged: (v) {
                setState(() => _selectAsset(v));
                _check();
              },
            ),
            if (asset != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppTextField(key: ValueKey('serial-${asset.id}'), label: 'Serial number', initialValue: asset.serialNumber, readOnly: true, enabled: false),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(
                    asset.underWarranty(d.now) ? 'In warranty' : 'Out of warranty',
                    tone: asset.underWarranty(d.now) ? BadgeTone.success : BadgeTone.warning,
                    dense: true,
                  ),
                  Text('${asset.site} · until ${asset.warrantyUntil.dateLabel}', style: AppTypography.caption),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppDropdown<String>(
              label: 'Service type',
              hint: 'What kind of help do you need?',
              value: _categoryId,
              options: [for (final c in categories) DropdownOption(c.id, c.name)],
              validator: (v) => v == null ? 'Select the service type' : null,
              onChanged: (v) {
                setState(() => _categoryId = v);
                _check();
              },
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  if (duplicate != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: _Banner(
                        color: AppColors.error,
                        background: AppColors.errorSoft,
                        icon: Icons.content_copy_rounded,
                        title: '${duplicate.number} is already open',
                        message: 'A request for this equipment and service type is still being worked on.',
                        actionLabel: 'View ${duplicate.number}',
                        onAction: () => context.push(Routes.ticket(duplicate.id)),
                      ),
                    ),
                  if (_preflight.warrantyExpired)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: _Banner(
                        color: AppColors.warning,
                        background: AppColors.warningSoft,
                        icon: Icons.shield_outlined,
                        title: 'Out of warranty',
                        message: 'The warranty ended on ${_preflight.warrantyUntil?.dateLabel}. This visit may be chargeable; we will send an estimate first.',
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Priority', style: AppTypography.bodyStrong.copyWith(fontSize: 13)),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final p in TicketPriority.values)
                  ChoiceChip(label: Text(p.label), selected: _priority == p, onSelected: (_) => setState(() => _priority = p)),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(_slaHint(), style: AppTypography.caption),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _title,
              label: 'Short title',
              hint: 'e.g. Inverter shows isolation fault',
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => (v ?? '').trim().length < 5 ? 'Give the request a short title (at least 5 characters)' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _description,
              label: 'What is happening?',
              hint: 'Alarms, error codes, when it started…',
              maxLines: 5,
              minLines: 3,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => Validators.required(v, 'Description'),
            ),
            const SectionHeader('Your details'),
            AppTextField(
              controller: _name,
              label: 'Customer name',
              textCapitalization: TextCapitalization.words,
              validator: (v) => (v ?? '').trim().length < 2 ? 'Enter the customer name' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _phone, label: 'Contact number', keyboardType: TextInputType.phone, validator: Validators.phone),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _email,
              label: 'Email (optional)',
              keyboardType: TextInputType.emailAddress,
              validator: (v) => (v ?? '').trim().isEmpty ? null : Validators.email(v),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _address,
              label: 'Installation address',
              maxLines: 3,
              minLines: 2,
              validator: (v) => (v ?? '').trim().length < 5 ? 'Enter the installation address' : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Photos (optional)', style: AppTypography.bodyStrong.copyWith(fontSize: 13)),
            const SizedBox(height: AppSpacing.sm),
            AttachmentGrid(
              items: [for (final a in _drafts) AttachmentView.fromDraft(a)],
              onAdd: _addFiles,
              onRemove: (view) => setState(() => _drafts.removeWhere((a) => a.name == view.name)),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  String _slaHint() {
    final policy = ref.data.slaFor(_priority);
    if (policy == null) return '';
    return 'We aim to respond within ${policy.responseHours} h and resolve within ${policy.resolutionHours} h.';
  }
}

class _Confirmation extends StatelessWidget {
  const _Confirmation({required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0.6, end: 1),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
                child: const IconWell(Icons.check_rounded, color: AppColors.success, background: AppColors.successSoft, size: 84, iconSize: 44),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Request sent', style: AppTypography.title),
              const SizedBox(height: AppSpacing.sm),
              Text(ticket.number, style: AppTypography.display.copyWith(color: AppColors.primary)),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'We will assign a technician and keep you posted. Resolve target: ${ticket.slaDueAt.dateTimeLabel}.',
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xxl),
              PrimaryButton(label: 'View ticket', onPressed: () => context.pushReplacement(Routes.ticket(ticket.id))),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(label: 'Back to tickets', onPressed: () => context.go(Routes.clientTickets)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.color,
    required this.background,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final Color color;
  final Color background;
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => AppCard(
        color: background,
        borderColor: color.withValues(alpha: 0.3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.bodyStrong),
                  const SizedBox(height: 2),
                  Text(message, style: AppTypography.caption.copyWith(color: AppColors.textMain, fontSize: 13)),
                  if (actionLabel != null)
                    TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
                      child: Text(actionLabel!),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}
