import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sxxw_theme/sxxw_theme.dart';
import 'motion.dart';

/// Owns an internal controller only when the host does not supply one.
/// Programmatic edits never invoke onChanged; composing ranges are not rewritten.
class SxxwInput extends StatefulWidget {
  const SxxwInput({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.label,
    this.hint,
    this.helper,
    this.error,
    this.prefix,
    this.suffix,
    this.clearable = false,
    this.clearLabel,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.onSubmitted,
    this.onCleared,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.autofillHints,
    this.decoration,
    this.style,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final String? label, hint, helper, error, clearLabel;
  final Widget? prefix, suffix;
  final bool clearable, enabled, readOnly, obscureText;
  final bool autocorrect, enableSuggestions;
  final int? maxLines, minLines;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onCleared;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final InputDecoration? decoration;
  final TextStyle? style;

  @override
  State<SxxwInput> createState() => _SxxwInputState();
}

class _SxxwInputState extends State<SxxwInput> {
  TextEditingController? _owned;
  FocusNode? _ownedFocus;
  TextEditingController get _controller => widget.controller ?? _owned!;
  FocusNode get _focus => widget.focusNode ?? _ownedFocus!;

  void _validate() {
    if (widget.controller != null && widget.initialValue != null) {
      throw ArgumentError('controller and initialValue are mutually exclusive');
    }
    if (widget.obscureText && widget.maxLines != 1) {
      throw ArgumentError('Secure input supports a single line');
    }
    if ((widget.minLines != null && widget.minLines! <= 0) ||
        (widget.maxLines != null && widget.maxLines! <= 0) ||
        (widget.minLines != null &&
            widget.maxLines != null &&
            widget.minLines! > widget.maxLines!)) {
      throw ArgumentError('Expected a positive, ordered line range');
    }
  }

  @override
  void initState() {
    super.initState();
    _validate();
    if (widget.controller == null)
      _owned = TextEditingController(text: widget.initialValue);
    if (widget.focusNode == null) _ownedFocus = FocusNode();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant SxxwInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    _validate();
    if (oldWidget.controller != widget.controller) {
      final old = oldWidget.controller ?? _owned!;
      final previous = old.value;
      old.removeListener(_changed);
      if (oldWidget.controller == null) {
        _owned!.dispose();
        _owned = null;
      }
      if (widget.controller == null)
        _owned = TextEditingController.fromValue(previous);
      _controller.addListener(_changed);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocus!).removeListener(_changed);
      if (oldWidget.focusNode == null) {
        _ownedFocus!.dispose();
        _ownedFocus = null;
      }
      if (widget.focusNode == null) _ownedFocus = FocusNode();
      _focus.addListener(_changed);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _focus.removeListener(_changed);
    _owned?.dispose();
    _ownedFocus?.dispose();
    super.dispose();
  }

  void _clear() {
    if (!widget.enabled || widget.readOnly || _controller.text.isEmpty) return;
    _controller.value = const TextEditingValue(
      selection: TextSelection.collapsed(offset: 0),
    );
    widget.onChanged?.call('');
    widget.onCleared?.call();
  }

  @override
  Widget build(BuildContext context) {
    final cc = context.sxxwComponents;
    final foundations = context.sxxwFoundations;
    final surfaceInset = widget.decoration == null ? 4.0 : 0.0;
    // Preserve an 8px visible gap around the 40px surface, while the editor's
    // independent 48px target extends 4px above and below that surface.
    final outerMessageGap = math.max(
      0.0,
      foundations.spacing(SxxwSpacingToken.s8) - surfaceInset,
    );
    final controls = <Widget>[
      if (widget.suffix != null) widget.suffix!,
      if (widget.clearable &&
          _focus.hasFocus &&
          _controller.text.isNotEmpty &&
          widget.enabled &&
          !widget.readOnly)
        _InputIconAction(
          label:
              widget.clearLabel ??
              MaterialLocalizations.of(context).deleteButtonTooltip,
          base: cc[SxxwComponentColorToken.inputClear],
          hover: cc[SxxwComponentColorToken.inputClearHover],
          onPressed: _clear,
          icon: Icons.cancel,
          size: 18,
        ),
    ];
    final defaults = InputDecoration(
      isDense: true,
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      constraints: const BoxConstraints(minHeight: 48),
      contentPadding: EdgeInsets.symmetric(
        horizontal: foundations.spacing(SxxwSpacingToken.s12),
        vertical: 14,
      ),
      hintText: widget.hint,
      prefixIcon: widget.prefix == null
          ? null
          : ElementVisual(
              duration: elementMotionEnabled(context)
                  ? const Duration(milliseconds: 120)
                  : Duration.zero,
              iconColor:
                  cc[_focus.hasFocus
                      ? SxxwComponentColorToken.inputValue
                      : SxxwComponentColorToken.inputHint],
              child: widget.prefix!,
            ),
      suffixIcon: controls.isEmpty
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: controls),
    );
    // Explicit decoration fields win; unspecified fields keep the component content.
    final d = widget.decoration;
    final decoration = d == null
        ? defaults
        : d.copyWith(
            labelText: d.labelText,
            hintText: d.hintText ?? defaults.hintText,
            helperText: d.helperText,
            errorText: d.errorText,
            prefixIcon: d.prefixIcon ?? defaults.prefixIcon,
            suffixIcon: d.suffixIcon ?? defaults.suffixIcon,
          );
    final field = TextField(
      controller: _controller,
      focusNode: _focus,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      obscureText: widget.obscureText,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      inputFormatters: widget.inputFormatters,
      autofillHints: widget.autofillHints,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      style:
          widget.style ??
          Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: context.sxxwFoundations.fontSize(SxxwTextSize.s12),
            height: 1,
            color: cc[SxxwComponentColorToken.inputValue],
          ),
      decoration: decoration,
    );
    return Opacity(
      opacity: widget.enabled ? 1 : .5,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.label != null)
            Padding(
              padding: EdgeInsets.only(bottom: outerMessageGap),
              child: ExcludeSemantics(
                child: Text(
                  widget.label!,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: context.sxxwFoundations.fontSize(
                      SxxwTextSize.s12,
                    ),
                    color: cc[SxxwComponentColorToken.inputLabel],
                  ),
                ),
              ),
            ),
          if (widget.decoration != null)
            Semantics(label: widget.label, child: field)
          else
            Stack(
              children: [
                Positioned.fill(
                  top: surfaceInset,
                  bottom: surfaceInset,
                  child: ElementVisual(
                    duration: elementMotionEnabled(context)
                        ? const Duration(milliseconds: 120)
                        : Duration.zero,
                    child: const SizedBox.expand(),
                    key: const ValueKey('sxxw-input-surface'),
                    decoration: BoxDecoration(
                      color: cc[SxxwComponentColorToken.inputFill],
                      borderRadius: BorderRadius.circular(
                        context.sxxwFoundations.componentRadius(
                          SxxwComponentRadius.input,
                        ),
                      ),
                      border: Border.all(
                        color: widget.error != null
                            ? Theme.of(context).colorScheme.error
                            : context.sxxwColors[_focus.hasFocus
                                  ? SxxwColorToken.brandDefault
                                  : SxxwColorToken.borderPrimary],
                      ),
                    ),
                  ),
                ),
                Semantics(label: widget.label, child: field),
              ],
            ),
          if (widget.error != null || widget.helper != null)
            Padding(
              padding: EdgeInsets.only(top: outerMessageGap),
              child: Semantics(
                liveRegion: widget.error != null,
                child: Text(
                  widget.error ?? widget.helper!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: widget.error != null
                        ? Theme.of(context).colorScheme.error
                        : cc[SxxwComponentColorToken.inputHint],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SxxwSearchInput extends StatelessWidget {
  const SxxwSearchInput({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.label,
    this.hint,
    this.error,
    this.clearLabel,
    this.enabled = true,
    this.readOnly = false,
    this.onChanged,
    this.onSubmitted,
    this.onCleared,
  });
  final TextEditingController? controller;
  final String? initialValue, label, hint, error, clearLabel;
  final FocusNode? focusNode;
  final bool enabled, readOnly;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onCleared;
  @override
  Widget build(BuildContext context) => SxxwInput(
    controller: controller,
    initialValue: initialValue,
    focusNode: focusNode,
    label: label,
    hint: hint,
    error: error,
    clearLabel: clearLabel,
    enabled: enabled,
    readOnly: readOnly,
    clearable: true,
    prefix: const Icon(Icons.search),
    textInputAction: TextInputAction.search,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    onCleared: onCleared,
  );
}

class SxxwSecureInput extends StatefulWidget {
  const SxxwSecureInput({
    super.key,
    required this.showTextLabel,
    required this.hideTextLabel,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.label,
    this.hint,
    this.error,
    this.initiallyObscured = true,
    this.obscured,
    this.enabled = true,
    this.readOnly = false,
    this.onChanged,
    this.onSubmitted,
    this.onObscuredChanged,
    this.autofillHints,
  });
  final String showTextLabel, hideTextLabel;
  final TextEditingController? controller;
  final String? initialValue, label, hint, error;
  final FocusNode? focusNode;
  final bool initiallyObscured, enabled, readOnly;
  final bool? obscured;
  final ValueChanged<String>? onChanged, onSubmitted;
  final ValueChanged<bool>? onObscuredChanged;
  final Iterable<String>? autofillHints;
  @override
  State<SxxwSecureInput> createState() => _SxxwSecureInputState();
}

class _SxxwSecureInputState extends State<SxxwSecureInput> {
  late bool _obscured = widget.initiallyObscured;
  @override
  Widget build(BuildContext context) => SxxwInput(
    controller: widget.controller,
    initialValue: widget.initialValue,
    focusNode: widget.focusNode,
    label: widget.label,
    hint: widget.hint,
    error: widget.error,
    enabled: widget.enabled,
    readOnly: widget.readOnly,
    obscureText: widget.obscured ?? _obscured,
    autocorrect: false,
    enableSuggestions: false,
    autofillHints: widget.autofillHints,
    onChanged: widget.onChanged,
    onSubmitted: widget.onSubmitted,
    suffix: _InputIconAction(
      label: (widget.obscured ?? _obscured)
          ? widget.showTextLabel
          : widget.hideTextLabel,
      onPressed: !widget.enabled || widget.readOnly
          ? null
          : () {
              final next = !(widget.obscured ?? _obscured);
              if (widget.obscured == null) setState(() => _obscured = next);
              widget.onObscuredChanged?.call(next);
            },
      base: context.sxxwComponents[SxxwComponentColorToken.inputHint],
      hover: context.sxxwComponents[SxxwComponentColorToken.inputValue],
      icon: (widget.obscured ?? _obscured)
          ? Icons.visibility_outlined
          : Icons.visibility_off_outlined,
    ),
  );
}

class _InputIconAction extends StatefulWidget {
  const _InputIconAction({
    required this.label,
    required this.icon,
    required this.base,
    required this.hover,
    required this.onPressed,
    this.size = 20,
  });
  final String label;
  final IconData icon;
  final Color base, hover;
  final double size;
  final VoidCallback? onPressed;
  @override
  State<_InputIconAction> createState() => _InputIconActionState();
}

class _InputIconActionState extends State<_InputIconAction> {
  bool _hovered = false;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: widget.label,
    onPressed: widget.onPressed,
    onHover: (hovered) => setState(() => _hovered = hovered),
    icon: ElementVisual(
      duration: elementMotionEnabled(context)
          ? const Duration(milliseconds: 120)
          : Duration.zero,
      iconColor: _hovered && widget.onPressed != null
          ? widget.hover
          : widget.base,
      child: Icon(widget.icon, size: widget.size),
    ),
  );
}
