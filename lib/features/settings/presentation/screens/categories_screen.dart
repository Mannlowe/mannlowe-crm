import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/service_category.dart';

/// Service (complaint) categories offered on new requests.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, ServiceCategory? category) async {
    final result = await FormSheet.show<ServiceCategory>(
      context,
      title: category == null ? 'New category' : 'Edit category',
      builder: (_) => _CategoryForm(category: category),
    );
    if (result == null || !context.mounted) return;
    await ref.actions.run(context, (s, a) => s.manageSettings.saveCategory(actor: a, category: result), success: 'Category saved');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    if (!ref.can(Permission.configureSettings)) {
      return const AppScaffold(title: 'Service categories', body: PermissionDeniedState(message: 'Only administrators configure categories.'));
    }
    return AppScaffold.list(
      title: 'Service categories',
      bottomBar: PrimaryButton(label: 'Add category', icon: Icons.add_rounded, onPressed: () => _edit(context, ref, null)),
      children: [
        for (final c in d.categories)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppCard(
              onTap: () => _edit(context, ref, c),
              child: Row(
                children: [
                  IconWell(categoryIcon(c.iconKey)),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name, style: AppTypography.bodyStrong),
                        Text('${d.tickets.where((t) => t.categoryId == c.id).length} tickets', style: AppTypography.caption),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: c.active,
                    onChanged: (on) => ref.actions.run(
                      context,
                      (s, a) => s.manageSettings.saveCategory(actor: a, category: c.copyWith(active: on)),
                      success: on ? '${c.name} enabled' : '${c.name} hidden from new requests',
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({this.category});
  final ServiceCategory? category;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  static const _icons = ['bolt', 'wifi', 'battery', 'ev', 'build', 'install', 'other'];

  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name ?? '');
  late String _icon = widget.category?.iconKey ?? 'other';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(controller: _name, label: 'Name', validator: (v) => Validators.minLength(v, 3, 'Name')),
            const SizedBox(height: AppSpacing.md),
            const Text('Icon', style: AppTypography.caption),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final key in _icons)
                  ChoiceChip(label: Icon(categoryIcon(key), size: 20), selected: _icon == key, showCheckmark: false, onSelected: (_) => setState(() => _icon = key)),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Save category',
              onPressed: () {
                if (!_form.currentState!.validate()) return;
                Navigator.of(context).pop(ServiceCategory(
                  id: widget.category?.id ?? '',
                  name: _name.text.trim(),
                  iconKey: _icon,
                  active: widget.category?.active ?? true,
                ));
              },
            ),
          ],
        ),
      );
}
