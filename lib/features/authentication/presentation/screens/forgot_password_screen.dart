import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../shared/providers/app_providers.dart';
import '../widgets/auth_layout.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  String? _confirmation;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _confirmation = null;
    });
    if (!_form.currentState!.validate()) return;
    try {
      final message = await ref.read(servicesProvider).requestPasswordReset(_email.text);
      if (mounted) setState(() => _confirmation = message);
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      showBack: true,
      headline: 'Reset your password',
      subtitle: 'Enter your work email and we will send a reset link.',
      children: [
        if (_confirmation != null) FormBanner(_confirmation!, isError: false, icon: Icons.mark_email_read_outlined),
        if (_error != null) FormBanner(_error!),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _email,
                label: 'Email',
                hint: 'name@company.com',
                prefixIcon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: Validators.email,
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(label: 'Send reset link', onPressed: _submit),
            ],
          ),
        ),
      ],
    );
  }
}
