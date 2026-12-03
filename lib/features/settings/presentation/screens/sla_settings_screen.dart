import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/sla_policy.dart';

/// Response and resolution targets per priority.
class SlaSettingsScreen extends ConsumerWidget {
  const SlaSettingsScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, SlaPolicy policy) async {
    final result = await FormSheet.show<SlaPolicy>(
      context,
      title: '${policy.priority.label} priority targets',
      subtitle: 'Applies to tickets raised from now on.',
      builder: (_) => _SlaForm(policy: policy),
    );
    if (result == null || !context.mounted) return;
    await ref.actions.run(context, (s, a) => s.manageSettings.saveSla(actor: a, policy: result), success: 'SLA saved');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    if (!ref.can(Permission.configureSettings)) {
      return const AppScaffold(title: 'SLA policies', body: PermissionDeniedState(message: 'Only administrators configure SLAs.'));
    }
    final policies = d.slaPolicies.toList()..sort((a, b) => b.priority.index.compareTo(a.priority.index));
    return AppScaffold.list(
      title: 'SLA policies',
      children: [
        for (final p in policies)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppCard(
              onTap: () => _edit(context, ref, p),
              child: Row(
                children: [
                  StatusBadge.priority(p.priority),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text('Respond ${p.responseHours} h · resolve ${p.resolutionHours} h', style: AppTypography.body),
                  ),
                  const Icon(Icons.edit_outlined, size: 18),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SlaForm extends StatefulWidget {
  const _SlaForm({required this.policy});
  final SlaPolicy policy;

  @override
  State<_SlaForm> createState() => _SlaFormState();
}

class _SlaFormState extends State<_SlaForm> {
  final _form = GlobalKey<FormState>();
  late final _response = TextEditingController(text: '${widget.policy.responseHours}');
  late final _resolution = TextEditingController(text: '${widget.policy.resolutionHours}');

  @override
  void dispose() {
    _response.dispose();
    _resolution.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _response,
              label: 'Response within (hours)',
              keyboardType: TextInputType.number,
              validator: (v) => Validators.positiveInt(v, 'Response hours'),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _resolution,
              label: 'Resolve within (hours)',
              keyboardType: TextInputType.number,
              validator: (v) {
                final base = Validators.positiveInt(v, 'Resolution hours');
                if (base != null) return base;
                final response = int.tryParse(_response.text.trim()) ?? 0;
                return int.parse(v!.trim()) < response ? 'Cannot be shorter than the response time' : null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Save targets',
              onPressed: () {
                if (!_form.currentState!.validate()) return;
                Navigator.of(context).pop(
                  widget.policy.copyWith(responseHours: int.parse(_response.text.trim()), resolutionHours: int.parse(_resolution.text.trim())),
                );
              },
            ),
          ],
        ),
      );
}
