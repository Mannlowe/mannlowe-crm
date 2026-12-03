import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../../service_activity/presentation/widgets/field_job.dart';
import '../../../tickets/domain/usecases/save_attachments.dart';
import '../../domain/entities/rma_request.dart';

/// Raise an RMA (KT 8.12 / 16): product, component, fault, quantity, images
/// and remarks, sent for approval.
class RmaRequestScreen extends ConsumerStatefulWidget {
  const RmaRequestScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<RmaRequestScreen> createState() => _RmaRequestScreenState();
}

class _RmaRequestScreenState extends ConsumerState<RmaRequestScreen> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController(text: '1');
  final _reason = TextEditingController();
  final _remarks = TextEditingController();
  final List<AttachmentDraft> _photos = [];
  String? _partId;
  RmaRequest? _sent;
  bool _readQuery = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_readQuery) return;
    _readQuery = true;
    if (GoRouter.maybeOf(context) != null) {
      final part = GoRouterState.of(context).uri.queryParameters['part'];
      if (part != null && ref.data.part(part) != null) _partId = part;
    }
  }

  @override
  void dispose() {
    _quantity.dispose();
    _reason.dispose();
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final rma = await ref.actions.call<RmaRequest>(
      context,
      (s, a) => s.raiseRma(
        actor: a,
        ticketId: widget.ticketId,
        partId: _partId!,
        quantity: int.parse(_quantity.text.trim()),
        reason: _reason.text,
        remarks: _remarks.text,
        attachments: _photos,
      ),
    );
    if (rma != null && mounted) setState(() => _sent = rma);
  }

  @override
  Widget build(BuildContext context) {
    return FieldJobGate(
      ticketId: widget.ticketId,
      title: 'RMA request',
      allowed: (t) => !t.status.isTerminal,
      closedMessage: 'Returns are raised while the ticket is open.',
      builder: (context, ticket) {
        final d = ref.data;
        final sent = _sent;
        if (sent != null) {
          return AppScaffold(
            title: 'RMA sent',
            subtitle: ticket.number,
            body: EmptyStateWidget(
              icon: Icons.assignment_turned_in_outlined,
              title: '${sent.number} awaiting approval',
              message: 'The supervisor is notified. You will hear back when it is decided.',
              actionLabel: 'View ${sent.number}',
              onAction: () => context.pushReplacement(Routes.rma(sent.id)),
            ),
          );
        }
        final asset = d.asset(ticket.assetId);
        final existing = d.rmasOf(ticket.id).reversed.toList();
        final parts = d.parts.toList()..sort((a, b) => a.name.compareTo(b.name));
        return AppScaffold(
          title: 'RMA request',
          subtitle: ticket.number,
          bottomBar: PrimaryButton(label: 'Submit for approval', onPressed: _submit),
          body: Form(
            key: _form,
            child: ListView(
              padding: pagePadding(context),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                JobHeader(ticket: ticket),
                if (existing.isNotEmpty) ...[
                  const SectionHeader('Already raised'),
                  for (final r in existing)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: ActionTile(
                        icon: Icons.assignment_return_outlined,
                        title: '${r.number} · ${d.part(r.partId)?.name} × ${r.quantity}',
                        subtitle: r.status.label,
                        onTap: () => context.push(Routes.rma(r.id)),
                      ),
                    ),
                  const SectionHeader('New request'),
                ],
                AppTextField(label: 'Product', initialValue: asset == null ? '—' : '${asset.name} · ${asset.serialNumber}', enabled: false),
                const SizedBox(height: AppSpacing.md),
                AppDropdown<String>(
                  label: 'Defective component',
                  hint: 'Select the component',
                  value: _partId,
                  options: [for (final p in parts) DropdownOption(p.id, p.name, subtitle: p.sku)],
                  validator: (v) => v == null ? 'Select the component' : null,
                  onChanged: (v) => setState(() => _partId = v),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _quantity,
                  label: 'Quantity',
                  keyboardType: TextInputType.number,
                  validator: (v) => Validators.positiveInt(v, 'Quantity'),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _reason,
                  label: 'Fault description',
                  hint: 'What failed and how it was confirmed',
                  maxLines: 4,
                  minLines: 3,
                  validator: (v) => Validators.minLength(v, 5, 'Fault description'),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(controller: _remarks, label: 'Remarks (optional)', maxLines: 3, minLines: 2),
                const SizedBox(height: AppSpacing.md),
                Text('Images', style: AppTypography.bodyStrong.copyWith(fontSize: 13)),
                const SizedBox(height: AppSpacing.sm),
                AttachmentGrid(
                  items: [for (final p in _photos) AttachmentView.fromDraft(p)],
                  onAdd: () async {
                    final picked = await AttachmentPickerSheet.show(context, title: 'Photo of the component');
                    if (picked != null && mounted) setState(() => _photos.addAll(picked));
                  },
                  onRemove: (v) => setState(() => _photos.removeWhere((p) => p.name == v.name)),
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}
