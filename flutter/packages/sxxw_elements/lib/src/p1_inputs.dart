// Number formatting adapted by authorization from a_elements@3c256f1dc2d470e3b9d7fe788f2d295528708e25.
// Original: Proprietary. All rights reserved. See THIRD_PARTY_NOTICES.md.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'inputs.dart';
import 'motion.dart';

/// Canonical strings use a dot and no grouping; no parsing, precision or money.
class SxxwInputNumberFormat extends TextInputFormatter {
  SxxwInputNumberFormat({
    this.groupSeparator = ',',
    this.decimalSeparator = '.',
  }) {
    bool allowed(String value) {
      if (value.length != 1) return false;
      final code = value.codeUnitAt(0);
      return !(code >= 0xD800 && code <= 0xDFFF) &&
          !(code >= 48 && code <= 57) &&
          value != '-';
    }

    if (!allowed(groupSeparator) ||
        !allowed(decimalSeparator) ||
        groupSeparator == decimalSeparator) {
      throw ArgumentError(
        'Expected distinct single non-digit, non-surrogate separators',
      );
    }
  }
  final String groupSeparator, decimalSeparator;
  String canonicalize(String display) {
    final raw = display
        .replaceAll(groupSeparator, '')
        .replaceAll(decimalSeparator, '.');
    final result = StringBuffer();
    var point = false;
    for (var i = 0; i < raw.length; i++) {
      final code = raw.codeUnitAt(i), character = raw[i];
      if (code >= 48 && code <= 57) {
        result.write(character);
      } else if (character == '.' && !point) {
        result.write('.');
        point = true;
      } else if (character == '-' && i == 0) {
        result.write('-');
      }
    }
    return result.toString();
  }

  String display(String canonical) {
    final negative = canonical.startsWith('-');
    final unsigned = negative ? canonical.substring(1) : canonical;
    final point = unsigned.indexOf('.');
    final integer = point < 0 ? unsigned : unsigned.substring(0, point);
    final fraction = point < 0
        ? ''
        : '$decimalSeparator${unsigned.substring(point + 1)}';
    final grouped = StringBuffer();
    for (var i = 0; i < integer.length; i++) {
      if (i > 0 && (integer.length - i) % 3 == 0) grouped.write(groupSeparator);
      grouped.write(integer[i]);
    }
    return '${negative ? '-' : ''}$grouped$fraction';
  }

  int displayOffset(String formatted, int canonicalOffset) {
    if (canonicalOffset <= 0) return 0;
    var seen = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (formatted[i] != groupSeparator) seen++;
      if (seen == canonicalOffset) {
        var end = i + 1;
        while (end < formatted.length && formatted[end] == groupSeparator) {
          end++;
        }
        return end;
      }
    }
    return formatted.length;
  }

  int canonicalOffset(String text, int displayOffset) => canonicalize(
    text.substring(0, displayOffset.clamp(0, text.length)),
  ).length;
  TextEditingValue reformat(
    TextEditingValue value, {
    SxxwInputNumberFormat? from,
  }) {
    if (value.composing.isValid && !value.composing.isCollapsed) return value;
    final source = from ?? this;
    final formatted = display(source.canonicalize(value.text));
    int offset(int index) {
      if (index < 0) return formatted.length;
      final mapped = displayOffset(
        formatted,
        source.canonicalOffset(value.text, index),
      );
      // The positions immediately before and after a delimiter are distinct
      // editing positions even though they share a canonical offset.
      if (index < value.text.length &&
          value.text[index] == source.groupSeparator &&
          mapped > 0 &&
          formatted[mapped - 1] == groupSeparator) {
        return mapped - 1;
      }
      return mapped;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection(
        baseOffset: offset(value.selection.baseOffset),
        extentOffset: offset(value.selection.extentOffset),
        affinity: value.selection.affinity,
        isDirectional: value.selection.isDirectional,
      ),
    );
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _formatEdit(oldValue, newValue, from: this);

  TextEditingValue _formatEdit(
    TextEditingValue oldValue,
    TextEditingValue newValue, {
    required SxxwInputNumberFormat from,
  }) {
    final formatted = reformat(newValue, from: from);
    if ((oldValue.composing.isValid && !oldValue.composing.isCollapsed) ||
        (newValue.composing.isValid && !newValue.composing.isCollapsed)) {
      return formatted;
    }
    final before = oldValue.selection;
    final after = newValue.selection;
    final caret = after.extentOffset;
    if (!before.isCollapsed ||
        !after.isCollapsed ||
        caret < 0 ||
        caret >= oldValue.text.length ||
        before.extentOffset != caret + 1 ||
        oldValue.text[caret] != from.groupSeparator ||
        oldValue.text.replaceRange(caret, caret + 1, '') != newValue.text) {
      return formatted;
    }
    final mapped = formatted.selection.extentOffset;
    if (mapped <= 0 || formatted.text[mapped - 1] != groupSeparator) {
      return formatted;
    }
    // Backspace removed only the generated delimiter. Restore it with the
    // caret on the other side so the next Backspace can remove a digit.
    return formatted.copyWith(
      selection: formatted.selection.copyWith(
        baseOffset: mapped - 1,
        extentOffset: mapped - 1,
      ),
    );
  }
}

/// The controller holds displayed text; onChanged reports an ungrouped string.
/// Active IME composition is retained and is reported only after commitment.
class SxxwNumberInput extends StatefulWidget {
  const SxxwNumberInput({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.numberFormat,
    this.label,
    this.hint,
    this.helper,
    this.error,
    this.prefix,
    this.suffix,
    this.enabled = true,
    this.readOnly = false,
    this.clearable = false,
    this.clearLabel,
    this.onChanged,
    this.onSubmitted,
  });
  final TextEditingController? controller;
  final String? initialValue, label, hint, helper, error, clearLabel;
  final FocusNode? focusNode;
  final SxxwInputNumberFormat? numberFormat;
  final Widget? prefix, suffix;
  final bool enabled, readOnly, clearable;
  final ValueChanged<String>? onChanged, onSubmitted;
  @override
  State<SxxwNumberInput> createState() => _SxxwNumberInputState();
}

class _SxxwNumberInputState extends State<SxxwNumberInput> {
  final _defaultFormat = SxxwInputNumberFormat();
  TextEditingController? _owned;
  bool _formatting = false;
  bool _syncScheduled = false;
  bool _hasActiveComposition = false;
  late SxxwInputNumberFormat _appliedFormat;
  late String _lastCanonical;
  String? _textBeforeFormatChange;
  TextEditingValue? _pendingUserValue;
  String? _pendingUserCanonical;
  TextEditingValue? _lastSynchronizedValue;
  late final _editingFormatter = TextInputFormatter.withFunction(
    _formatUserEdit,
  );
  TextEditingController get _controller => widget.controller ?? _owned!;
  SxxwInputNumberFormat get _format => widget.numberFormat ?? _defaultFormat;
  bool get _hasPendingFormat =>
      _appliedFormat.groupSeparator != _format.groupSeparator ||
      _appliedFormat.decimalSeparator != _format.decimalSeparator;
  @override
  void initState() {
    super.initState();
    if (widget.controller != null && widget.initialValue != null)
      throw ArgumentError('controller and initialValue are exclusive');
    _appliedFormat = _format;
    if (widget.controller == null)
      _owned = TextEditingController(
        text: _format.display(widget.initialValue ?? ''),
      );
    _lastCanonical = _appliedFormat.canonicalize(_controller.text);
    _controller.addListener(_sync);
    _scheduleSync();
  }

  void _scheduleSync() {
    if (_syncScheduled) return;
    _syncScheduled = true;
    // The host may listen to its controller above this widget. Formatting
    // during build would notify that listener before it can rebuild safely.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (mounted) _sync();
    });
  }

  void _sync() {
    if (_formatting) return;
    final value = _controller.value;
    final wasComposing = _hasActiveComposition;
    _hasActiveComposition =
        value.composing.isValid && !value.composing.isCollapsed;
    if (_hasActiveComposition) return;
    // A host replacement after a widget update uses the new format. An
    // active draft and its commitment still use the old display's separators.
    if (!wasComposing &&
        _textBeforeFormatChange != null &&
        value.text != _textBeforeFormatChange) {
      _appliedFormat = _format;
      _lastSynchronizedValue = null;
    }
    _textBeforeFormatChange = null;
    // Controller listeners also receive selection-only changes. Their offsets
    // already address this display text, so remapping a grouping boundary would
    // move a valid caret without a text, locale or composition change.
    if (_pendingUserValue == null &&
        _lastSynchronizedValue?.text == value.text &&
        _lastSynchronizedValue?.composing == value.composing &&
        !_hasPendingFormat) {
      _lastSynchronizedValue = value;
      _appliedFormat = _format;
      return;
    }
    final userEdit = _pendingUserValue == value && _pendingUserValue != null;
    final canonical = userEdit
        ? _pendingUserCanonical!
        : _appliedFormat.canonicalize(value.text);
    _pendingUserValue = null;
    _pendingUserCanonical = null;
    final next = _format.reformat(value, from: _appliedFormat);
    _appliedFormat = _format;
    if (next != value) {
      _formatting = true;
      try {
        _controller.value = next;
      } finally {
        _formatting = false;
      }
    }
    _lastSynchronizedValue = next;
    final changed = canonical != _lastCanonical;
    _lastCanonical = canonical;
    if (userEdit && changed) widget.onChanged?.call(canonical);
  }

  TextEditingValue _formatUserEdit(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    _pendingUserValue = null;
    _pendingUserCanonical = null;
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    // A pending locale uses the rule that actually produced the display text.
    // The new rule takes over only once composition has committed.
    final next = _format._formatEdit(oldValue, newValue, from: _appliedFormat);
    _appliedFormat = _format;
    _textBeforeFormatChange = null;
    if (next != oldValue) {
      _pendingUserValue = next;
      _pendingUserCanonical = _appliedFormat.canonicalize(next.text);
    }
    return next;
  }

  @override
  void didUpdateWidget(SxxwNumberInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && widget.initialValue != null)
      throw ArgumentError('controller and initialValue are exclusive');
    if (oldWidget.controller != widget.controller) {
      _lastSynchronizedValue = null;
      final old = oldWidget.controller ?? _owned!, previous = old.value;
      old.removeListener(_sync);
      if (oldWidget.controller == null) {
        _owned!.dispose();
        _owned = null;
      }
      if (widget.controller == null)
        _owned = TextEditingController.fromValue(previous);
      else {
        _appliedFormat = _format;
        _hasActiveComposition = false;
        _lastCanonical = _appliedFormat.canonicalize(_controller.text);
      }
      _pendingUserValue = null;
      _pendingUserCanonical = null;
      _controller.addListener(_sync);
    }
    _textBeforeFormatChange = _hasPendingFormat
        ? _textBeforeFormatChange ?? _controller.text
        : null;
    _scheduleSync();
  }

  @override
  void dispose() {
    _controller.removeListener(_sync);
    _owned?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SxxwInput(
    controller: _controller,
    focusNode: widget.focusNode,
    label: widget.label,
    hint: widget.hint,
    helper: widget.helper,
    error: widget.error,
    prefix: widget.prefix,
    suffix: widget.suffix,
    enabled: widget.enabled,
    readOnly: widget.readOnly,
    clearable: widget.clearable,
    clearLabel: widget.clearLabel,
    autocorrect: false,
    enableSuggestions: false,
    keyboardType: const TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    ),
    inputFormatters: [_editingFormatter],
    onCleared: () => widget.onChanged?.call(''),
    onSubmitted: (_) =>
        widget.onSubmitted?.call(_appliedFormat.canonicalize(_controller.text)),
  );
}

class SxxwInputPair extends StatelessWidget {
  const SxxwInputPair({
    super.key,
    required this.first,
    required this.second,
    this.firstWidth = 240,
    this.secondWidth = 96,
    this.gap = 8,
  });
  final Widget first, second;
  final double firstWidth, secondWidth, gap;
  @override
  Widget build(BuildContext context) {
    if (!firstWidth.isFinite ||
        !secondWidth.isFinite ||
        firstWidth <= 0 ||
        secondWidth <= 0 ||
        !gap.isFinite ||
        gap < 0) {
      throw ArgumentError(
        'InputPair requires positive widths and a finite gap',
      );
    }
    return LayoutBuilder(
      builder: (context, bounds) => Wrap(
        spacing: gap,
        runSpacing: gap,
        crossAxisAlignment: WrapCrossAlignment.start,
        children: [
          SizedBox(width: math.min(firstWidth, bounds.maxWidth), child: first),
          SizedBox(
            width: math.min(secondWidth, bounds.maxWidth),
            child: second,
          ),
        ],
      ),
    );
  }
}

class SxxwInputAction extends StatefulWidget {
  const SxxwInputAction({
    super.key,
    required this.semanticLabel,
    required this.icon,
    required this.onPressed,
    this.enabled = true,
    this.readOnly = false,
  });
  final String semanticLabel;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool enabled, readOnly;
  @override
  State<SxxwInputAction> createState() => _SxxwInputActionState();
}

class _SxxwInputActionState extends State<SxxwInputAction> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    if (widget.semanticLabel.trim().isEmpty)
      throw ArgumentError('Input action requires a semantic name');
    final active =
        widget.enabled && !widget.readOnly && widget.onPressed != null;
    return IconButton(
      tooltip: widget.semanticLabel,
      onPressed: active ? widget.onPressed : null,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      padding: const EdgeInsets.all(12),
      onHover: (v) => setState(() => _hover = v),
      icon: ElementVisual(
        duration: elementMotionEnabled(context)
            ? const Duration(milliseconds: 120)
            : Duration.zero,
        iconColor:
            context.sxxwComponents[_hover && active
                ? SxxwComponentColorToken.inputValue
                : SxxwComponentColorToken.inputHint],
        child: Icon(widget.icon, size: 16),
      ),
    );
  }
}

class SxxwInputAffixDivider extends StatelessWidget {
  const SxxwInputAffixDivider({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: SizedBox(
      width: 1,
      height: 12,
      child: ColoredBox(
        color: context.sxxwColors[SxxwColorToken.borderPrimary],
      ),
    ),
  );
}
