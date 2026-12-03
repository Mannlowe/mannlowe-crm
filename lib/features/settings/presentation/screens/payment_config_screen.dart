import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/payment_enums.dart';
import '../../../../shared/providers/providers.dart';

/// Display-only: the prototype never talks to a payment gateway.
class PaymentConfigScreen extends ConsumerWidget {
  const PaymentConfigScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    if (!ref.can(Permission.configureSettings)) {
      return const AppScaffold(title: 'Payment configuration', body: PermissionDeniedState(message: 'Only administrators view this.'));
    }
    return AppScaffold.list(
      title: 'Payment configuration',
      children: [
        const AppCard(
          color: AppColors.warningSoft,
          child: Row(
            children: [
              Icon(Icons.science_outlined, color: AppColors.warning),
              SizedBox(width: AppSpacing.md),
              Expanded(child: Text('Demo only – no payment gateway is configured or contacted.', style: AppTypography.bodyStrong)),
            ],
          ),
        ),
        const SectionHeader('Methods offered'),
        AppCard(
          child: Column(
            children: [
              for (final m in PaymentMethod.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(methodIcon(m), color: AppColors.primary),
                  title: Text(m.label, style: AppTypography.body),
                  trailing: const StatusBadge('Simulated', tone: BadgeTone.warning, dense: true),
                ),
            ],
          ),
        ),
        const SectionHeader('Rules applied'),
        AppCard(
          child: Column(
            children: [
              const InfoRow('Part payments', 'Allowed'),
              const InfoRow('Advance payments', 'Before invoicing, applied automatically'),
              const InfoRow('Failed payments', 'Never count as paid'),
              const InfoRow('Refunds', 'Linked to the original payment'),
              InfoRow('Payment terms', '${d.billing.paymentTermsDays} days'),
              InfoRow('Currency', d.billing.currency),
            ],
          ),
        ),
      ],
    );
  }
}
