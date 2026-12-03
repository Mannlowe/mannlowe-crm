import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_info.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/fixtures/demo_credentials.dart';
import '../../../../shared/providers/app_providers.dart';
import '../providers/remembered_login.dart';
import '../widgets/auth_layout.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _remember = false;

  @override
  void initState() {
    super.initState();
    RememberedLogin.read().then((id) {
      if (mounted && id != null && _email.text.isEmpty) {
        setState(() {
          _email.text = id;
          _remember = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    try {
      // Convenience only: never make signing in wait for device storage.
      unawaited(RememberedLogin.write(_remember ? _email.text.trim() : null));
      await ref.read(sessionProvider.notifier).signIn(_email.text, _password.text);
      // The router guard now moves the user to their role's home.
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notice = ref.watch(sessionNoticeProvider);
    return AuthLayout(
      headline: 'Welcome back',
      subtitle: 'Sign in to manage service requests, jobs and payments.',
      children: [
        if (notice != null) FormBanner(notice, isError: false, icon: Icons.timer_off_outlined),
        if (_error != null) FormBanner(_error!),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _email,
                label: 'Email or mobile number',
                hint: 'name@company.com or 98200 20000',
                prefixIcon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                validator: Validators.emailOrPhone,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _password,
                label: 'Password',
                hint: 'Your password',
                prefixIcon: Icons.lock_outline_rounded,
                obscure: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _submit(),
                validator: (v) => Validators.required(v, 'Password'),
              ),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _remember = !_remember),
                      child: Row(
                        children: [
                          Checkbox(value: _remember, onChanged: (v) => setState(() => _remember = v ?? false)),
                          const Flexible(child: Text('Remember me', style: AppTypography.body)),
                        ],
                      ),
                    ),
                  ),
                  TextButton(onPressed: () => context.push(Routes.forgotPassword), child: const Text('Forgot password?')),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              PrimaryButton(label: 'Sign in', onPressed: _submit),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const Row(
          children: [
            Expanded(child: Divider()),
            Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('or', style: AppTypography.caption)),
            Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        SecondaryButton(label: 'Explore with a demo account', icon: Icons.people_alt_outlined, onPressed: () => context.push(Routes.demo)),
        const SizedBox(height: AppSpacing.xl),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.science_outlined, size: 18, color: AppColors.primary),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Demo prototype: sample data served by an in-app local API. Every demo account uses the password $kDemoPassword. No real payments or emails.',
                  style: TextStyle(fontSize: 12.5, height: 1.45, color: AppColors.primaryDark, fontFamily: AppTypography.fontFamily),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Center(child: Text('FIMER Care · version $kAppVersion', style: AppTypography.caption)),
      ],
    );
  }
}
