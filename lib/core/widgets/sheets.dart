import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'app_inputs.dart';
import 'buttons.dart';

/// Snackbar helpers. Errors are red; nothing here ever blocks the UI.
abstract final class AppSnack {
  static void show(BuildContext context, String message) => showOn(ScaffoldMessenger.maybeOf(context), message);

  static void error(BuildContext context, String message) => showOn(ScaffoldMessenger.maybeOf(context), message, isError: true);

  /// Use with a messenger captured *before* an `await`.
  static void showOn(ScaffoldMessengerState? messenger, String message, {bool isError = false}) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: isError ? AppColors.error : AppColors.textMain,
          duration: Duration(seconds: isError ? 5 : 3),
        ),
      );
  }
}

/// "Are you sure?" sheet. Resolves `true` only when the user confirms.
class ConfirmationBottomSheet extends StatelessWidget {
  const ConfirmationBottomSheet({
    super.key,
    required this.title,
    this.message,
    this.confirmLabel = 'Confirm',
    this.cancelLabel = 'Cancel',
    this.destructive = false,
    this.icon,
  });

  final String title;
  final String? message;
  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;
  final IconData? icon;

  static Future<bool> show(
    BuildContext context, {
    required String title,
    String? message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
    IconData? icon,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      builder: (_) => ConfirmationBottomSheet(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        destructive: destructive,
        icon: icon,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.error : AppColors.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(child: Text(title, style: AppTypography.title)),
            ],
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(message!, style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
          ],
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(label: confirmLabel, destructive: destructive, onPressed: () => Navigator.of(context).pop(true)),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(label: cancelLabel, onPressed: () => Navigator.of(context).pop(false)),
        ],
      ),
    );
  }
}

/// Sheet that insists on a written reason (reject, cancel, escalate, RMA...).
/// Resolves the trimmed reason, or null when dismissed.
class ReasonBottomSheet extends StatefulWidget {
  const ReasonBottomSheet({
    super.key,
    required this.title,
    required this.confirmLabel,
    this.message,
    this.hint = 'Reason',
    this.minLength = 5,
    this.destructive = true,
    this.initialValue,
  });

  final String title;
  final String confirmLabel;
  final String? message;
  final String hint;
  final int minLength;
  final bool destructive;
  final String? initialValue;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String confirmLabel,
    String? message,
    String hint = 'Reason',
    int minLength = 5,
    bool destructive = true,
    String? initialValue,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ReasonBottomSheet(
        title: title,
        confirmLabel: confirmLabel,
        message: message,
        hint: hint,
        minLength: minLength,
        destructive: destructive,
        initialValue: initialValue,
      ),
    );
  }

  @override
  State<ReasonBottomSheet> createState() => _ReasonBottomSheetState();
}

class _ReasonBottomSheetState extends State<ReasonBottomSheet> {
  final _form = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.title, style: AppTypography.title),
              if (widget.message != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(widget.message!, style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _controller,
                label: widget.hint,
                hint: 'Write at least ${widget.minLength} characters',
                maxLines: 4,
                minLines: 3,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return 'A reason is required.';
                  if (t.length < widget.minLength) return 'Add a little more detail (at least ${widget.minLength} characters).';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(label: widget.confirmLabel, destructive: widget.destructive, onPressed: _submit),
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(label: 'Cancel', onPressed: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ),
    );
  }
}

/// Generic modal sheet for short forms (keyboard-aware, scrollable).
abstract final class FormSheet {
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required Widget Function(BuildContext context) builder,
    String? subtitle,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl + MediaQuery.viewInsetsOf(ctx).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.title),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(subtitle, style: AppTypography.caption.copyWith(fontSize: 13)),
              ],
              const SizedBox(height: AppSpacing.lg),
              builder(ctx),
            ],
          ),
        ),
      ),
    );
  }
}
