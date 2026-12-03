import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/payment_enums.dart';
import '../../domain/entities/payment_transaction.dart';
import '../../domain/usecases/payment_usecases.dart';

/// Banner shown on every screen that moves (simulated) money.
class DemoMoneyBanner extends StatelessWidget {
  const DemoMoneyBanner({super.key});

  @override
  Widget build(BuildContext context) => AppCard(
        color: AppColors.warningSoft,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            const Icon(Icons.science_outlined, size: 18, color: AppColors.warning),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'DEMO payment – no UPI, card or bank is contacted and no money moves.',
                style: AppTypography.caption.copyWith(color: AppColors.textMain),
              ),
            ),
          ],
        ),
      );
}

/// Payment method chips and the simulated gateway outcome.
class DemoMethodPicker extends StatelessWidget {
  const DemoMethodPicker({
    super.key,
    required this.method,
    required this.onMethod,
    required this.outcome,
    required this.onOutcome,
  });

  final PaymentMethod method;
  final ValueChanged<PaymentMethod> onMethod;
  final PaymentOutcome outcome;
  final ValueChanged<PaymentOutcome> onOutcome;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Method', style: AppTypography.bodyStrong.copyWith(fontSize: 13)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final m in PaymentMethod.values)
                ChoiceChip(
                  avatar: Icon(methodIcon(m), size: 18, color: method == m ? AppColors.primary : AppColors.textSecondary),
                  showCheckmark: false,
                  label: Text(m.label),
                  selected: method == m,
                  onSelected: (_) => onMethod(m),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Demo outcome', style: AppTypography.bodyStrong.copyWith(fontSize: 13)),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<PaymentOutcome>(
            segments: const [
              ButtonSegment(value: PaymentOutcome.success, label: Text('Success')),
              ButtonSegment(value: PaymentOutcome.pending, label: Text('Pending')),
              ButtonSegment(value: PaymentOutcome.failure, label: Text('Failed')),
            ],
            selected: {outcome},
            onSelectionChanged: (v) => onOutcome(v.first),
          ),
        ],
      );
}

/// Clear success / pending / failure state after a simulated payment (spec §11).
class PaymentResultView extends StatelessWidget {
  const PaymentResultView({
    super.key,
    required this.payment,
    required this.onReceipt,
    required this.onDone,
    this.onRetry,
    this.details = const [],
  });

  final PaymentTransaction payment;
  final VoidCallback onReceipt;
  final VoidCallback onDone;
  final VoidCallback? onRetry;
  final List<(String, String)> details;

  @override
  Widget build(BuildContext context) {
    final (icon, color, soft, title, message) = switch (payment.status) {
      PaymentStatus.failed => (
          Icons.close_rounded,
          AppColors.error,
          AppColors.errorSoft,
          'Payment failed',
          '${payment.failureReason ?? 'Declined'}. Nothing was added to the paid amount.',
        ),
      PaymentStatus.pending => (
          Icons.hourglass_top_rounded,
          AppColors.warning,
          AppColors.warningSoft,
          'Payment pending',
          'It counts only once it is confirmed as received.',
        ),
      _ => (Icons.check_rounded, AppColors.success, AppColors.successSoft, 'Payment successful', 'Thank you. The invoice is updated.'),
    };
    final animate = !MediaQuery.disableAnimationsOf(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      children: [
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: animate ? 0.4 : 1, end: 1),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: IconWell(icon, color: color, background: soft, size: 88, iconSize: 44),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(title, style: AppTypography.title, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xs),
        Text(payment.amountPaise.inr, style: AppTypography.display, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.sm),
        Text(message, textAlign: TextAlign.center, style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            children: [
              Align(alignment: Alignment.centerRight, child: StatusBadge.demo()),
              InfoRow('Reference', payment.reference),
              InfoRow('Method', payment.method.label),
              for (final (label, value) in details) InfoRow(label, value),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (onRetry != null && payment.status == PaymentStatus.failed) ...[
          PrimaryButton(label: 'Try again', icon: Icons.refresh_rounded, onPressed: onRetry),
          const SizedBox(height: AppSpacing.md),
        ],
        SecondaryButton(label: 'View receipt', onPressed: onReceipt),
        const SizedBox(height: AppSpacing.md),
        TextButton(onPressed: onDone, child: const Text('Done')),
      ],
    );
  }
}
