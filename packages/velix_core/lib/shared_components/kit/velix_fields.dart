import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';

/// A labelled text field: label-medium label above, the themed field below, error under it.
/// Passwords get a show/hide toggle.
class VelixField extends StatefulWidget {
  const VelixField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.password = false,
    this.prefixIcon,
    this.prefix,
    this.maxLines = 1,
    this.autofillHints,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.helper,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.none,
    this.maxLength,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final bool password;
  final IconData? prefixIcon;

  /// A widget inside the field before the text (e.g. a country code).
  final Widget? prefix;
  final int maxLines;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? helper;
  final bool enabled;
  final TextCapitalization textCapitalization;
  final int? maxLength;

  @override
  State<VelixField> createState() => _VelixFieldState();
}

class _VelixFieldState extends State<VelixField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: text.labelMedium!.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        TextFormField(
          controller: widget.controller,
          enabled: widget.enabled,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          validator: widget.validator,
          obscureText: widget.password && _hidden,
          maxLines: widget.password ? 1 : widget.maxLines,
          maxLength: widget.maxLength,
          autofillHints: widget.autofillHints,
          inputFormatters: widget.inputFormatters,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onSubmitted,
          textCapitalization: widget.textCapitalization,
          style: text.titleSmall!.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: widget.hint,
            helperText: widget.helper,
            helperMaxLines: 2,
            errorMaxLines: 3,
            prefixIcon: widget.prefix != null
                ? Padding(padding: const EdgeInsets.only(left: 16, right: 4), child: widget.prefix)
                : (widget.prefixIcon == null ? null : Icon(widget.prefixIcon, size: 20)),
            prefixIconConstraints: widget.prefix != null ? const BoxConstraints(minWidth: 0, minHeight: 0) : null,
            suffixIcon: widget.password
                ? IconButton(
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

/// A row of single-choice chips (filters, document types). Scrolls sideways if it doesn't fit.
class VelixChoiceChips<T> extends StatelessWidget {
  const VelixChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.labelOf,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelOf;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (final option in options) ...[
            ChoiceChip(
              label: Text(labelOf(option)),
              selected: option == selected,
              showCheckmark: true,
              onSelected: (_) => onSelected(option),
              visualDensity: VisualDensity.standard,
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

/// A divider with a short label in the middle ("or").
class VelixOrDivider extends StatelessWidget {
  const VelixOrDivider(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(child: Divider(color: scheme.outlineVariant)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(label, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: scheme.onSurfaceVariant)),
        ),
        Expanded(child: Divider(color: scheme.outlineVariant)),
      ],
    );
  }
}

/// The logo, at its one sanctioned size, on the light ground only (DESIGN.md "The logo").
class VelixLogo extends StatelessWidget {
  const VelixLogo({super.key, this.height = 54});

  final double height;

  @override
  Widget build(BuildContext context) {
    // The Fixed Mark Rule: no recolouring for night; the raster logo only sits on light grounds,
    // so at night it gets a paper plate rather than an improvised variant.
    final night = Theme.of(context).brightness == Brightness.dark;
    final logo = Image.asset(
      'packages/velix_core/assets/logos/velix_logo_transparent.png',
      height: height,
      errorBuilder: (_, __, ___) => Text('Velix', style: Theme.of(context).textTheme.headlineSmall),
    );
    if (!night) return logo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: VelixPalette.paper, borderRadius: BorderRadius.circular(VelixRadius.control)),
      child: logo,
    );
  }
}

/// A one-time code: one field (so pasting the whole code works, and the phone can autofill it
/// from an SMS or email), set in the mono face with wide spacing, plus a Paste button.
class VelixCodeField extends StatefulWidget {
  const VelixCodeField({super.key, required this.controller, this.length = 6, this.onCompleted, this.autofocus = true});

  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onCompleted;
  final bool autofocus;

  @override
  State<VelixCodeField> createState() => _VelixCodeFieldState();
}

class _VelixCodeFieldState extends State<VelixCodeField> {
  void _changed(String value) {
    if (value.length == widget.length) widget.onCompleted?.call(value);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final digits = (data?.text ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    final code = digits.length > widget.length ? digits.substring(0, widget.length) : digits;
    widget.controller.value = TextEditingValue(text: code, selection: TextSelection.collapsed(offset: code.length));
    _changed(code);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: widget.controller,
          autofocus: widget.autofocus,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(widget.length)],
          onChanged: _changed,
          style: VelixTypography.dataLarge.copyWith(fontSize: 30, letterSpacing: 10, color: Theme.of(context).colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: '·' * widget.length,
            hintStyle: VelixTypography.dataLarge.copyWith(fontSize: 30, letterSpacing: 10, color: Theme.of(context).colorScheme.outline),
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
          ),
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _paste,
            icon: const Icon(Icons.content_paste_rounded, size: 18),
            label: Text('Paste code', style: text.labelLarge),
          ),
        ),
      ],
    );
  }
}
