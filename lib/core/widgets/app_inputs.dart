import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../extensions/formatters.dart';

/// Label-above text field with built-in validation display.
///
/// Set [obscure] for passwords (adds a show/hide toggle). Validation runs as the
/// user interacts, so required-field errors appear without a failed submit.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.helper,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.prefixIcon,
    this.prefixText,
    this.suffix,
    this.obscure = false,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.autofillHints,
    this.initialValue,
    this.focusNode,
    this.onTap,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? helper;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final IconData? prefixIcon;
  final String? prefixText;
  final Widget? suffix;
  final bool obscure;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final Iterable<String>? autofillHints;
  final String? initialValue;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final TextCapitalization textCapitalization;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final field = TextFormField(
      controller: widget.controller,
      initialValue: widget.controller == null ? widget.initialValue : null,
      focusNode: widget.focusNode,
      validator: widget.validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      inputFormatters: widget.inputFormatters,
      obscureText: _hidden,
      maxLines: widget.obscure ? 1 : widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      autofillHints: widget.autofillHints,
      onTap: widget.onTap,
      textCapitalization: widget.textCapitalization,
      style: AppTypography.body,
      decoration: InputDecoration(
        hintText: widget.hint,
        helperText: widget.helper,
        helperMaxLines: 3,
        errorMaxLines: 3,
        counterText: '',
        prefixIcon: widget.prefixIcon == null ? null : Icon(widget.prefixIcon, size: 20, color: AppColors.textSecondary),
        prefixText: widget.prefixText,
        prefixStyle: AppTypography.body,
        suffixIcon: widget.obscure
            ? IconButton(
                tooltip: _hidden ? 'Show password' : 'Hide password',
                icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : widget.suffix,
      ),
    );
    if (widget.label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 2),
          child: Text(widget.label!, style: AppTypography.bodyStrong.copyWith(fontSize: 13)),
        ),
        field,
      ],
    );
  }
}

/// One entry of an [AppDropdown].
class DropdownOption<T> {
  const DropdownOption(this.value, this.label, {this.subtitle});
  final T value;
  final String label;
  final String? subtitle;
}

/// Label-above dropdown, styled like [AppTextField].
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.options,
    required this.onChanged,
    this.value,
    this.label,
    this.hint = 'Select',
    this.validator,
    this.enabled = true,
    this.helper,
  });

  final List<DropdownOption<T>> options;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String? label;
  final String hint;
  final String? Function(T?)? validator;
  final bool enabled;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final selected = options.any((o) => o.value == value) ? value : null;
    final field = DropdownButtonFormField<T>(
      // Re-create when the selection changes from outside so the shown value follows.
      key: ValueKey('${label ?? hint}|$selected|${options.length}'),
      initialValue: selected,
      isExpanded: true,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
      borderRadius: AppRadius.cardSmallBorder,
      dropdownColor: AppColors.surface,
      style: AppTypography.body,
      hint: Text(hint, style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
      decoration: InputDecoration(helperText: helper, helperMaxLines: 3, errorMaxLines: 3),
      onChanged: enabled ? onChanged : null,
      items: [
        for (final o in options)
          DropdownMenuItem<T>(
            value: o.value,
            child: Text(o.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
    );
    if (label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 2),
          child: Text(label!, style: AppTypography.bodyStrong.copyWith(fontSize: 13)),
        ),
        field,
      ],
    );
  }
}

/// Rounded search box with a clear button.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.onChanged, this.hint = 'Search', this.controller, this.autofocus = false});

  final ValueChanged<String> onChanged;
  final String hint;
  final TextEditingController? controller;
  final bool autofocus;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final TextEditingController _controller = widget.controller ?? TextEditingController();

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      onChanged: (v) {
        setState(() {});
        widget.onChanged(v);
      },
      style: AppTypography.body,
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSecondary),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () {
                  _controller.clear();
                  setState(() {});
                  widget.onChanged('');
                },
              ),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}

/// Horizontal single-select chips (status / priority / period filters).
/// Use a nullable [T] and label `null` as "All".
class FilterChipRow<T> extends StatelessWidget {
  const FilterChipRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.labelOf,
    this.countOf,
  });

  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T option) labelOf;

  /// Optional badge count appended to a chip label, e.g. `All (12)`.
  final int? Function(T option)? countOf;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, i) {
          final o = options[i];
          final on = o == selected;
          final count = countOf?.call(o);
          return ChoiceChip(
            selected: on,
            onSelected: (_) => onSelected(o),
            label: Text(count == null ? labelOf(o) : '${labelOf(o)} ($count)'),
            labelStyle: AppTypography.bodyStrong.copyWith(fontSize: 13, color: on ? AppColors.primary : AppColors.textSecondary),
            side: BorderSide(color: on ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border),
          );
        },
      ),
    );
  }
}

/// Tappable field that opens date and time pickers.
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.withTime = true,
    this.hint = 'Pick date & time',
    this.errorText,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool withTime;
  final String hint;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final initial = value ?? firstDate;
    final date = await showDatePicker(context: context, initialDate: initial.isBefore(firstDate) ? firstDate : initial, firstDate: firstDate, lastDate: lastDate);
    if (date == null || !context.mounted) return;
    if (!withTime) {
      onChanged(DateTime(date.year, date.month, date.day));
      return;
    }
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (time == null) return;
    onChanged(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) {
    final text = value == null ? null : (withTime ? value!.dateTimeLabel : DateFormat('d MMM yyyy').format(value!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 2),
          child: Text(label, style: AppTypography.bodyStrong.copyWith(fontSize: 13)),
        ),
        InkWell(
          borderRadius: AppRadius.buttonBorder,
          onTap: () => _pick(context),
          child: InputDecorator(
            decoration: InputDecoration(
              errorText: errorText,
              prefixIcon: const Icon(Icons.event_rounded, size: 20, color: AppColors.textSecondary),
              suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textSecondary),
            ),
            child: Text(
              text ?? hint,
              style: AppTypography.body.copyWith(color: text == null ? AppColors.textSecondary : AppColors.textMain),
            ),
          ),
        ),
      ],
    );
  }
}

/// Input formatter + parser for rupee amounts typed as `1234.50`.
final List<TextInputFormatter> rupeeInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'^\d{0,9}(\.\d{0,2})?')),
];
