import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_typography.dart';

/// Filled call-to-action (48-52 px).
///
/// [onPressed] may be async: while its future runs the button shows a spinner
/// and ignores further taps - this is the app-wide duplicate-submission guard.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.destructive = false,
    this.expand = true,
  });

  final String label;
  final FutureOr<void> Function()? onPressed;
  final IconData? icon;

  /// Force the busy look from outside (e.g. while a form-level future runs).
  final bool loading;
  final bool destructive;
  final bool expand;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    final result = widget.onPressed!();
    if (result is Future<void>) {
      setState(() => _busy = true);
      try {
        await result;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _busy || widget.loading;
    // While the action's own sheet or dialog is open, stay disabled but do not
    // spin behind it; the spinner shows once the work itself is running.
    final spinning = busy && (widget.loading || (ModalRoute.isCurrentOf(context) ?? true));
    final button = ElevatedButton(
      onPressed: widget.onPressed == null || busy ? null : _tap,
      style: ElevatedButton.styleFrom(
        minimumSize: Size(widget.expand ? double.infinity : 0, AppTheme.buttonHeight),
        backgroundColor: widget.destructive ? AppColors.error : AppColors.primary,
        disabledBackgroundColor: (widget.destructive ? AppColors.error : AppColors.primary).withValues(alpha: busy ? 0.75 : 0.35),
        disabledForegroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20),
      ),
      child: _Content(label: widget.label, icon: widget.icon, busy: spinning, color: Colors.white),
    );
    return widget.expand ? button : IntrinsicWidth(child: button);
  }
}

/// Outlined secondary action. Same async/duplicate-tap behaviour as [PrimaryButton].
class SecondaryButton extends StatefulWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
    this.expand = true,
  });

  final String label;
  final FutureOr<void> Function()? onPressed;
  final IconData? icon;
  final bool destructive;
  final bool expand;

  @override
  State<SecondaryButton> createState() => _SecondaryButtonState();
}

class _SecondaryButtonState extends State<SecondaryButton> {
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    final result = widget.onPressed!();
    if (result is Future<void>) {
      setState(() => _busy = true);
      try {
        await result;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.destructive ? AppColors.error : AppColors.primary;
    final spinning = _busy && (ModalRoute.isCurrentOf(context) ?? true);
    final button = OutlinedButton(
      onPressed: widget.onPressed == null || _busy ? null : _tap,
      style: OutlinedButton.styleFrom(
        minimumSize: Size(widget.expand ? double.infinity : 0, AppTheme.buttonHeight),
        foregroundColor: color,
        side: BorderSide(color: widget.destructive ? AppColors.error.withValues(alpha: 0.4) : AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 20),
      ),
      child: _Content(label: widget.label, icon: widget.icon, busy: spinning, color: color),
    );
    return widget.expand ? button : IntrinsicWidth(child: button);
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.label, required this.icon, required this.busy, required this.color});

  final String label;
  final IconData? icon;
  final bool busy;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy)
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: color))
        else if (icon != null)
          Icon(icon, size: 20),
        if (busy || icon != null) const SizedBox(width: 8),
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.bodyStrong.copyWith(color: color))),
      ],
    );
  }
}

/// Round icon button with a >=44 px touch target and a tooltip (accessibility).
class AppIconButton extends StatelessWidget {
  const AppIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed, this.badge = 0, this.color});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final int badge;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    Widget glyph = Icon(icon, color: color ?? AppColors.textMain);
    if (badge > 0) {
      glyph = Badge(
        label: Text(badge > 99 ? '99+' : '$badge'),
        backgroundColor: AppColors.error,
        child: glyph,
      );
    }
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.buttonBorder),
      ),
      icon: glyph,
    );
  }
}
