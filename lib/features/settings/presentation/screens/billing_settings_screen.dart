import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/models/money.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/billing_settings.dart';

/// GST, labour rate, visit charge and payment terms with a live example.
class BillingSettingsScreen extends ConsumerStatefulWidget {
  const BillingSettingsScreen({super.key});

  @override
  ConsumerState<BillingSettingsScreen> createState() => _BillingSettingsScreenState();
}

class _BillingSettingsScreenState extends ConsumerState<BillingSettingsScreen> {
  final _form = GlobalKey<FormState>();
  final _gst = TextEditingController();
  final _labour = TextEditingController();
  final _visit = TextEditingController();
  final _terms = TextEditingController();
  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final b = ref.data.billing;
    String rupees(int p) => p % 100 == 0 ? '${p ~/ 100}' : (p / 100).toStringAsFixed(2);
    _gst.text = (b.gstBasisPoints / 100).toStringAsFixed(b.gstBasisPoints % 100 == 0 ? 0 : 2);
    _labour.text = rupees(b.labourRatePerHourPaise);
    _visit.text = rupees(b.visitChargePaise);
    _terms.text = '${b.paymentTermsDays}';
  }

  @override
  void dispose() {
    for (final c in [_gst, _labour, _visit, _terms]) {
      c.dispose();
    }
    super.dispose();
  }

  BillingSettings _draft() => ref.data.billing.copyWith(
        gstBasisPoints: ((double.tryParse(_gst.text.trim()) ?? 0) * 100).round(),
        labourRatePerHourPaise: parseRupeesToPaise(_labour.text) ?? 0,
        visitChargePaise: parseRupeesToPaise(_visit.text) ?? 0,
        paymentTermsDays: int.tryParse(_terms.text.trim()) ?? 0,
      );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await ConfirmationBottomSheet.show(context, title: 'Save billing settings?', message: 'New estimates and invoices use these values.', confirmLabel: 'Save');
    if (!ok || !mounted) return;
    final draft = _draft();
    await ref.actions.run(context, (s, a) => s.manageSettings.saveBilling(actor: a, billing: draft), success: 'Billing settings saved');
  }

  @override
  Widget build(BuildContext context) {
    ref.data;
    if (!ref.can(Permission.configureSettings)) {
      return const AppScaffold(title: 'Tax & billing', body: PermissionDeniedState(message: 'Only administrators configure billing.'));
    }
    final draft = _draft();
    final sample = ChargeBreakdown.withTax(
      labourPaise: 2 * draft.labourRatePerHourPaise,
      visitChargePaise: draft.visitChargePaise,
      partsPaise: 250000,
      taxBasisPoints: draft.gstBasisPoints,
    );
    Widget field(TextEditingController c, String label, String? Function(String?) validator) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: AppTextField(
            controller: c,
            label: label,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: validator,
            onChanged: (_) => setState(() {}),
          ),
        );

    return AppScaffold(
      title: 'Tax & billing',
      bottomBar: PrimaryButton(label: 'Save settings', onPressed: _save),
      body: Form(
        key: _form,
        child: ListView(
          padding: pagePadding(context),
          children: [
            field(_gst, 'GST (%)', (v) {
              final n = double.tryParse((v ?? '').trim());
              return n == null || n < 0 || n > 50 ? 'Enter 0–50%' : null;
            }),
            field(_labour, 'Labour rate per hour (₹)', Validators.amount),
            field(_visit, 'Visit charge (₹)', (v) => parseRupeesToPaise(v ?? '') == null ? 'Enter an amount (0 or more)' : null),
            field(_terms, 'Payment terms (days)', (v) {
              final n = int.tryParse((v ?? '').trim());
              return n == null || n < 0 || n > 90 ? 'Enter 0–90 days' : null;
            }),
            const SizedBox(height: AppSpacing.sm),
            ChargeBreakdownCard(charges: sample, title: 'Example: 2 h labour + ₹2,500 parts', taxLabel: 'GST ${draft.gstBasisPoints / 100}%'),
          ],
        ),
      ),
    );
  }
}
