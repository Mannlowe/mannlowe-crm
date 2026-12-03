import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/models/money.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/estimate.dart';

/// Labour, visit, parts, additional charges, discount and tax with a live total.
/// Revises the pending estimate when one exists.
class CreateEstimateScreen extends ConsumerStatefulWidget {
  const CreateEstimateScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<CreateEstimateScreen> createState() => _CreateEstimateScreenState();
}

class _CreateEstimateScreenState extends ConsumerState<CreateEstimateScreen> {
  final _form = GlobalKey<FormState>();
  final _hours = TextEditingController(text: '2');
  final _parts = TextEditingController(text: '0');
  final _additional = TextEditingController(text: '0');
  final _discount = TextEditingController(text: '0');
  final _note = TextEditingController();
  Estimate? _revising;
  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final d = ref.data;
    _revising = d.estimatesOf(widget.ticketId).where((e) => e.status == ApprovalStatus.pending).lastOrNull;
    final e = _revising;
    if (e != null) {
      String rupees(int paise) => paise % 100 == 0 ? '${paise ~/ 100}' : (paise / 100).toStringAsFixed(2);
      final rate = d.billing.labourRatePerHourPaise;
      _hours.text = '${rate == 0 ? 1 : (e.charges.labourPaise / rate).round()}';
      _parts.text = rupees(e.charges.partsPaise);
      _additional.text = rupees(e.charges.additionalPaise);
      _discount.text = rupees(e.charges.discountPaise);
      _note.text = e.note ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_hours, _parts, _additional, _discount, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  int _paise(TextEditingController c) => parseRupeesToPaise(c.text) ?? 0;

  ChargeBreakdown _preview() {
    final billing = ref.data.billing;
    return ChargeBreakdown.withTax(
      labourPaise: (int.tryParse(_hours.text.trim()) ?? 0) * billing.labourRatePerHourPaise,
      visitChargePaise: billing.visitChargePaise,
      partsPaise: _paise(_parts),
      additionalPaise: _paise(_additional),
      discountPaise: _paise(_discount),
      taxBasisPoints: billing.gstBasisPoints,
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final revising = _revising;
    final hours = int.parse(_hours.text.trim());
    final saved = await ref.actions.call<Estimate>(
      context,
      (s, a) => revising == null
          ? s.createEstimate(
              actor: a,
              ticketId: widget.ticketId,
              labourHours: hours,
              partsPaise: _paise(_parts),
              additionalPaise: _paise(_additional),
              discountPaise: _paise(_discount),
              note: _note.text,
            )
          : s.updateEstimate(
              actor: a,
              estimate: revising,
              labourHours: hours,
              partsPaise: _paise(_parts),
              additionalPaise: _paise(_additional),
              discountPaise: _paise(_discount),
              note: _note.text,
            ),
      success: revising == null ? 'Estimate sent to the client' : 'Estimate updated',
    );
    if (saved != null && mounted) context.pushReplacement(Routes.estimate(saved.id));
  }

  String? _money(String? v) => (v == null || v.trim().isEmpty || parseRupeesToPaise(v) == null) ? 'Enter an amount (0 or more)' : null;

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(widget.ticketId);
    final allowed = (s.activeRole == UserRole.manager || s.activeRole == UserRole.supervisor) &&
        ticket != null &&
        d.ticketsFor(s).any((t) => t.id == ticket.id);
    if (!allowed) {
      return const AppScaffold(title: 'Estimate', body: PermissionDeniedState(message: 'Estimates are prepared by a manager or supervisor.'));
    }
    if (ticket.status.isTerminal || d.invoiceOf(ticket.id) != null) {
      return AppScaffold(
        title: 'Estimate',
        subtitle: ticket.number,
        body: const EmptyStateWidget(icon: Icons.lock_outline_rounded, title: 'This ticket cannot be quoted', message: 'It is closed or already invoiced.'),
      );
    }
    final preview = _preview();
    Widget money(TextEditingController c, String label) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: AppTextField(
            controller: c,
            label: label,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: rupeeInputFormatters,
            validator: _money,
            onChanged: (_) => setState(() {}),
          ),
        );

    return AppScaffold(
      title: _revising == null ? 'New estimate' : 'Revise ${_revising!.number}',
      subtitle: '${ticket.number} · ${d.orgName(ticket.orgId)}',
      bottomBar: PrimaryButton(label: _revising == null ? 'Send ${preview.totalPaise.inr}' : 'Save ${preview.totalPaise.inr}', onPressed: _save),
      body: Form(
        key: _form,
        child: ListView(
          padding: pagePadding(context),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            AppCard(child: Text(ticket.title, style: AppTypography.bodyStrong)),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _hours,
              label: 'Labour hours',
              helper: '${d.billing.labourRatePerHourPaise.inr} per hour · visit charge ${d.billing.visitChargePaise.inr}',
              keyboardType: TextInputType.number,
              validator: (v) => Validators.positiveInt(v, 'Labour hours'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
            money(_parts, 'Spare parts (₹)'),
            money(_additional, 'Additional approved charges (₹)'),
            money(_discount, 'Discount (₹)'),
            AppTextField(controller: _note, label: 'Note to client (optional)', maxLines: 3, minLines: 2),
            const SizedBox(height: AppSpacing.lg),
            ChargeBreakdownCard(charges: preview, title: 'Preview', taxLabel: 'GST ${d.billing.gstBasisPoints / 100}%'),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }
}
