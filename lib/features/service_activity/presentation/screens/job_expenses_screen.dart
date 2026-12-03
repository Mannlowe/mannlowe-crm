import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/field_job.dart';

/// Out-of-pocket job expenses, sent to the manager for approval.
class JobExpensesScreen extends ConsumerWidget {
  const JobExpensesScreen({super.key, required this.ticketId});
  final String ticketId;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final result = await FormSheet.show<(ExpenseCategory, int, String)>(
      context,
      title: 'Add expense',
      builder: (_) => const _ExpenseForm(),
    );
    if (result == null || !context.mounted) return;
    final (category, amount, note) = result;
    await ref.actions.run(
      context,
      (s, a) => s.submitExpense(actor: a, ticketId: ticketId, category: category, amountPaise: amount, note: note),
      success: 'Expense sent for approval',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FieldJobGate(
      ticketId: ticketId,
      title: 'Job expenses',
      allowed: (t) => t.status != TicketStatus.assigned && !t.status.isTerminal,
      closedMessage: 'Expenses can be added while the job is open.',
      builder: (context, ticket) {
        final d = ref.data;
        final mine = d.expensesOf(ticket.id).reversed.toList();
        final total = mine.fold<int>(0, (sum, e) => sum + e.amountPaise);
        final approved = mine.where((e) => e.status == ApprovalStatus.approved).fold<int>(0, (sum, e) => sum + e.amountPaise);
        return AppScaffold.list(
          title: 'Job expenses',
          subtitle: ticket.number,
          bottomBar: PrimaryButton(label: 'Add expense', icon: Icons.add_rounded, onPressed: () => _add(context, ref)),
          children: [
            JobHeader(ticket: ticket),
            AppCard(
              child: Column(
                children: [InfoRow('Total claimed', total.inr, bold: true), InfoRow('Approved', approved.inr)],
              ),
            ),
            const SectionHeader('Claims'),
            if (mine.isEmpty)
              const EmptyStateWidget(icon: Icons.receipt_outlined, title: 'No expenses yet', compact: true)
            else
              for (final e in mine)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${e.category.label} · ${e.amountPaise.inr}', style: AppTypography.bodyStrong),
                              Text(e.note, style: AppTypography.caption),
                              Text(e.at.dateTimeLabel, style: AppTypography.caption),
                            ],
                          ),
                        ),
                        StatusBadge.approval(e.status, dense: true),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _ExpenseForm extends StatefulWidget {
  const _ExpenseForm();

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  ExpenseCategory _category = ExpenseCategory.travel;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppDropdown<ExpenseCategory>(
              label: 'Category',
              value: _category,
              options: [for (final c in ExpenseCategory.values) DropdownOption(c, c.label)],
              onChanged: (v) => setState(() => _category = v ?? ExpenseCategory.other),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _amount,
              label: 'Amount (₹)',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: rupeeInputFormatters,
              validator: Validators.amount,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _note, label: 'What was it for?', validator: (v) => Validators.required(v, 'Note')),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Submit for approval',
              onPressed: () {
                if (!_form.currentState!.validate()) return;
                Navigator.of(context).pop((_category, parseRupeesToPaise(_amount.text)!, _note.text));
              },
            ),
          ],
        ),
      );
}
