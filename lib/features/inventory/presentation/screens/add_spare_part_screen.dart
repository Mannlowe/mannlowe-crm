import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../../service_activity/presentation/widgets/field_job.dart';
import '../widgets/part_picker.dart';

/// Add a consumed part (KT 8.11 / 15): valid part from stock, quantity above
/// zero, remarks when the workflow requires them.
class AddSparePartScreen extends ConsumerStatefulWidget {
  const AddSparePartScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<AddSparePartScreen> createState() => _AddSparePartScreenState();
}

class _AddSparePartScreenState extends ConsumerState<AddSparePartScreen> {
  final _quantity = TextEditingController(text: '1');
  final _remarks = TextEditingController();
  String _query = '';
  String? _partId;
  String? _partError;
  String? _qtyError;
  String? _remarksError;

  @override
  void dispose() {
    _quantity.dispose();
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final d = ref.data;
    final part = d.part(_partId);
    final qty = int.tryParse(_quantity.text.trim());
    setState(() {
      _partError = part == null ? 'Select a spare part' : null;
      _qtyError = qty == null || qty <= 0
          ? 'Quantity must be greater than zero'
          : (part != null && qty > part.stock ? 'Only ${part.stock} ${part.unit} in stock' : null);
      _remarksError = d.workflow.requirePartRemarks && _remarks.text.trim().isEmpty ? 'Remarks are required' : null;
    });
    if (_partError != null || _qtyError != null || _remarksError != null) return;
    final chosen = part!;
    final ok = await ref.actions.run(
      context,
      (s, a) => s.addPartToJob(actor: a, ticketId: widget.ticketId, partId: chosen.id, quantity: qty!, remarks: _remarks.text),
      success: '${chosen.name} added',
    );
    if (ok && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return FieldJobGate(
      ticketId: widget.ticketId,
      title: 'Add spare part',
      allowed: (t) => t.status.allowsSiteWork,
      closedMessage: 'Parts can be added once you are on site.',
      builder: (context, ticket) {
        final d = ref.data;
        final q = _query.trim().toLowerCase();
        final parts = d.parts.where((p) => q.isEmpty || '${p.name} ${p.sku} ${p.category}'.toLowerCase().contains(q)).toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        final selected = d.part(_partId);
        final onJob = d.usagesOf(ticket.id).where((u) => u.partId == _partId).firstOrNull;
        return AppScaffold.list(
          title: 'Add spare part',
          subtitle: ticket.number,
          bottomBar: PrimaryButton(label: 'Save to job', onPressed: _save),
          children: [
            if (selected != null) ...[
              PartTile(part: selected, selected: true),
              if (onJob != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text('Already on this job: ${onJob.quantity} ${onJob.unit}. Saving adds to that line.', style: AppTypography.caption),
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppTextField(controller: _quantity, label: 'Quantity', keyboardType: TextInputType.number),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: AppTextField(key: ValueKey(selected.id), label: 'Unit', initialValue: selected.unit, enabled: false)),
                ],
              ),
              if (_qtyError != null) Text(_qtyError!, style: AppTypography.caption.copyWith(color: AppColors.error)),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _remarks,
                label: d.workflow.requirePartRemarks ? 'Remarks' : 'Remarks (optional)',
                maxLines: 3,
                minLines: 2,
              ),
              if (_remarksError != null) Text(_remarksError!, style: AppTypography.caption.copyWith(color: AppColors.error)),
              const SectionHeader('Change part'),
            ],
            SearchField(hint: 'Search name, part number, category', onChanged: (v) => setState(() => _query = v)),
            if (_partError != null) Text(_partError!, style: AppTypography.caption.copyWith(color: AppColors.error)),
            const SizedBox(height: AppSpacing.sm),
            if (parts.isEmpty)
              const EmptyStateWidget(title: 'No matching part', compact: true)
            else
              for (final p in parts.where((p) => p.id != _partId))
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: PartTile(
                    part: p,
                    onTap: p.outOfStock
                        ? null
                        : () => setState(() {
                              _partId = p.id;
                              _partError = null;
                              _qtyError = null;
                            }),
                  ),
                ),
          ],
        );
      },
    );
  }
}
