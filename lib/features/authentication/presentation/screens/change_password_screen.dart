import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final ok = await ref.actions.run(
      context,
      (s, actor) => s.changePassword(
        actor: actor,
        currentPassword: _current.text,
        newPassword: _next.text,
        confirmPassword: _confirm.text,
      ),
      success: 'Password changed',
    );
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold.list(
      title: 'Change password',
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Use at least 8 characters with a letter and a number.', style: AppTypography.caption),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _current,
                label: 'Current password',
                obscure: true,
                prefixIcon: Icons.lock_outline_rounded,
                textInputAction: TextInputAction.next,
                validator: (v) => (v == null || v.isEmpty) ? 'Enter your current password.' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _next,
                label: 'New password',
                obscure: true,
                prefixIcon: Icons.lock_reset_rounded,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final t = v ?? '';
                  if (t.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(t) || !RegExp(r'\d').hasMatch(t)) {
                    return 'At least 8 characters, with a letter and a number.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _confirm,
                label: 'Confirm new password',
                obscure: true,
                prefixIcon: Icons.lock_reset_rounded,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (v) => v != _next.text ? 'The two passwords do not match.' : null,
              ),
              const SizedBox(height: AppSpacing.xxl),
              PrimaryButton(label: 'Update password', onPressed: _submit),
            ],
          ),
        ),
      ],
    );
  }
}
