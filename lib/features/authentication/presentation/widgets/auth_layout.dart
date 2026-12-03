import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';

/// Shared frame of the signed-out screens: cobalt hero with the brand, then a
/// centred, width-limited content column.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.headline, required this.subtitle, required this.children, this.showBack = false});

  final String headline;
  final String subtitle;
  final List<Widget> children;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          children: [
            _Hero(headline: headline, subtitle: subtitle, showBack: showBack),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xxl, AppSpacing.xl, AppSpacing.xxxl),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.headline, required this.subtitle, required this.showBack});

  final String headline;
  final String subtitle;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Stack(
        children: [
          Positioned(right: -50, top: -40, child: _disc(180, 0.08)),
          Positioned(left: -40, bottom: -70, child: _disc(150, 0.06)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, AppSpacing.xxxl),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (showBack)
                            IconButton(
                              tooltip: 'Back',
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                              padding: EdgeInsets.zero,
                              alignment: Alignment.centerLeft,
                              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                            ),
                          const BrandMark(size: 44, light: true),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Semantics(header: true, child: Text(headline, style: AppTypography.display.copyWith(color: Colors.white))),
                      const SizedBox(height: AppSpacing.sm),
                      Text(subtitle, style: AppTypography.body.copyWith(color: Colors.white70)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _disc(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: alpha)),
      );
}

/// Inline banner for a message above a form (info / error).
class FormBanner extends StatelessWidget {
  const FormBanner(this.message, {super.key, this.isError = true, this.icon});

  final String message;
  final bool isError;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.error : AppColors.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isError ? AppColors.errorSoft : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? (isError ? Icons.error_outline_rounded : Icons.info_outline_rounded), color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: AppTypography.body.copyWith(color: isError ? AppColors.error : AppColors.primaryDark, fontSize: 13.5))),
        ],
      ),
    );
  }
}
