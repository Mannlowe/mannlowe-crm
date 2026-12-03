import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/workflow_settings.dart';

/// The "where configured" rules of the KT, switchable by an administrator.
class WorkflowRulesScreen extends ConsumerWidget {
  const WorkflowRulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = ref.data.workflow;
    if (!ref.can(Permission.configureSettings)) {
      return const AppScaffold(title: 'Workflow rules', body: PermissionDeniedState(message: 'Only administrators change workflow rules.'));
    }
    Future<void> save(WorkflowSettings next) => ref.actions.run(context, (s, a) => s.manageSettings.saveWorkflow(actor: a, workflow: next), success: 'Rule updated');

    Widget rule(String title, String detail, bool value, WorkflowSettings Function(bool on) change) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: AppCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile.adaptive(
              title: Text(title, style: AppTypography.bodyStrong),
              subtitle: Text(detail, style: AppTypography.caption),
              value: value,
              onChanged: (on) => save(change(on)),
            ),
          ),
        );

    return AppScaffold.list(
      title: 'Workflow rules',
      children: [
        rule('Block duplicate requests', 'Same equipment and service type while one is open.', w.blockDuplicateTickets, (v) => w.copyWith(blockDuplicateTickets: v)),
        rule('Warn about expired warranty', 'Tell the client the visit may be chargeable.', w.warnOutOfWarranty, (v) => w.copyWith(warnOutOfWarranty: v)),
        rule('Require “after” photos to close', 'Mandatory images before a closure is submitted.', w.requireClosureImages, (v) => w.copyWith(requireClosureImages: v)),
        rule('Require spare part remarks', 'Engineers must add a remark for each part.', w.requirePartRemarks, (v) => w.copyWith(requirePartRemarks: v)),
        rule('Approved estimate before closure', 'When an estimate exists, the client must approve it first.', w.requireEstimateBeforeClosure, (v) => w.copyWith(requireEstimateBeforeClosure: v)),
        const SizedBox(height: AppSpacing.sm),
        const Text('Fixed rules: no scheduling before acceptance, only the assigned engineer updates a job, RMA reasons are mandatory.', style: AppTypography.caption),
      ],
    );
  }
}
