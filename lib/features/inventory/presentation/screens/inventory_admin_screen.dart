import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/spare_part.dart';
import '../widgets/part_picker.dart';

enum _Stock {
  all('All'),
  low('Low stock'),
  out('Out of stock');

  const _Stock(this.label);
  final String label;

  bool test(SparePart p) => switch (this) {
        all => true,
        low => p.lowStock,
        out => p.outOfStock,
      };
}

/// Spare part catalogue with stock levels and prices (administration).
class InventoryAdminScreen extends ConsumerStatefulWidget {
  const InventoryAdminScreen({super.key});

  @override
  ConsumerState<InventoryAdminScreen> createState() => _InventoryAdminScreenState();
}

class _InventoryAdminScreenState extends ConsumerState<InventoryAdminScreen> {
  _Stock _filter = _Stock.all;
  String _query = '';

  Future<void> _adjust(SparePart part) async {
    final result = await FormSheet.show<(int, int, int)>(
      context,
      title: part.name,
      subtitle: part.sku,
      builder: (_) => _AdjustForm(part: part),
    );
    if (result == null || !mounted) return;
    final (stock, reorder, price) = result;
    await ref.actions.run(
      context,
      (s, a) => s.adjustPart(actor: a, partId: part.id, stock: stock, reorderLevel: reorder, unitPricePaise: price),
      success: '${part.sku} updated',
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    if (!ref.can(Permission.configureInventory)) {
      return const AppScaffold(title: 'Inventory', body: PermissionDeniedState(message: 'Only administrators manage inventory.'));
    }
    final q = _query.trim().toLowerCase();
    final shown = d.parts.where((p) => _filter.test(p) && (q.isEmpty || '${p.name} ${p.sku} ${p.category}'.toLowerCase().contains(q))).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final value = d.parts.fold<int>(0, (sum, p) => sum + p.stock * p.unitPricePaise);

    return AppScaffold.list(
      title: 'Inventory',
      subtitle: '${d.parts.length} SKUs',
      children: [
        AppCard(
          child: Column(
            children: [
              InfoRow('Stock value', value.inr, bold: true),
              InfoRow('Low on stock', '${d.parts.where((p) => p.lowStock).length}'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SearchField(hint: 'Search name, SKU, category', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.md),
        FilterChipRow<_Stock>(
          options: _Stock.values,
          selected: _filter,
          onSelected: (f) => setState(() => _filter = f),
          labelOf: (f) => f.label,
          countOf: (f) => d.parts.where(f.test).length,
        ),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(title: 'No parts match', compact: true)
        else
          for (final p in shown)
            Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: PartTile(part: p, onTap: () => _adjust(p))),
      ],
    );
  }
}

class _AdjustForm extends StatefulWidget {
  const _AdjustForm({required this.part});
  final SparePart part;

  @override
  State<_AdjustForm> createState() => _AdjustFormState();
}

class _AdjustFormState extends State<_AdjustForm> {
  final _form = GlobalKey<FormState>();
  late final _stock = TextEditingController(text: '${widget.part.stock}');
  late final _reorder = TextEditingController(text: '${widget.part.reorderLevel}');
  late final _price = TextEditingController(
    text: widget.part.unitPricePaise % 100 == 0 ? '${widget.part.unitPricePaise ~/ 100}' : (widget.part.unitPricePaise / 100).toStringAsFixed(2),
  );

  @override
  void dispose() {
    _stock.dispose();
    _reorder.dispose();
    _price.dispose();
    super.dispose();
  }

  String? _count(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return n == null || n < 0 ? 'Enter 0 or more' : null;
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(controller: _stock, label: 'In stock (${widget.part.unit})', keyboardType: TextInputType.number, validator: _count),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _reorder, label: 'Reorder level', keyboardType: TextInputType.number, validator: _count),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _price,
              label: 'Unit price (₹)',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: rupeeInputFormatters,
              validator: Validators.amount,
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Save part',
              onPressed: () {
                if (!_form.currentState!.validate()) return;
                Navigator.of(context).pop((int.parse(_stock.text.trim()), int.parse(_reorder.text.trim()), parseRupeesToPaise(_price.text)!));
              },
            ),
            TextButton(onPressed: () => AppSnack.show(context, 'Demo: purchase orders are not connected.'), child: const Text('Reorder')),
          ],
        ),
      );
}
