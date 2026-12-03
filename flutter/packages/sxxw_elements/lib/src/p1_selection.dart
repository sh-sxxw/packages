import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'motion.dart';
import 'p1_models.dart';
import 'style.dart';

/// A single host-owned selection. Missing values never select the first item.
class SxxwRadioGroup<T extends Object> extends StatefulWidget {
  SxxwRadioGroup({
    super.key,
    required List<SxxwOption<T>> options,
    required this.value,
    required this.onChanged,
    this.onReselect,
    this.enabled = true,
    this.semanticLabel,
    this.horizontal = false,
  }) : options = validatedOptions(options);
  final List<SxxwOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged, onReselect;
  final bool enabled, horizontal;
  final String? semanticLabel;
  @override
  State<SxxwRadioGroup<T>> createState() => _SxxwRadioGroupState<T>();
}

class _SxxwRadioGroupState<T extends Object> extends State<SxxwRadioGroup<T>> {
  final _nodes = <T, FocusNode>{};
  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant SxxwRadioGroup<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final values = widget.options.map((e) => e.value).toSet();
    for (final value in _nodes.keys.toList()) {
      if (!values.contains(value)) _nodes.remove(value)!.dispose();
    }
    for (final option in widget.options) {
      _nodes.putIfAbsent(option.value, () => FocusNode());
      _nodes[option.value]!.canRequestFocus = widget.enabled && option.enabled;
    }
  }

  void _activate(SxxwOption<T> option) {
    if (!widget.enabled || !option.enabled) return;
    _nodes[option.value]!.requestFocus();
    if (option.value == widget.value) {
      widget.onReselect?.call(option.value);
    } else {
      widget.onChanged?.call(option.value);
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (!widget.enabled || event is KeyUpEvent) return KeyEventResult.ignored;
    final options = widget.options.where((o) => o.enabled).toList();
    if (options.isEmpty) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final focused = options.indexWhere((o) => _nodes[o.value]!.hasFocus);
    final selected = options.indexWhere((o) => o.value == widget.value);
    var index = focused < 0 ? selected : focused;
    int? target;
    if (key == LogicalKeyboardKey.home) {
      target = 0;
    } else if (key == LogicalKeyboardKey.end) {
      target = options.length - 1;
    } else {
      var delta = 0;
      if (key == LogicalKeyboardKey.arrowDown) delta = 1;
      if (key == LogicalKeyboardKey.arrowUp) delta = -1;
      if (key == LogicalKeyboardKey.arrowRight) {
        delta = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
      }
      if (key == LogicalKeyboardKey.arrowLeft) {
        delta = Directionality.of(context) == TextDirection.rtl ? 1 : -1;
      }
      if (delta != 0) {
        if (index < 0) index = delta > 0 ? -1 : 0;
        target = (index + delta) % options.length;
      }
    }
    if (target == null) return KeyEventResult.ignored;
    final option = options[target];
    _nodes[option.value]!.requestFocus();
    _activate(option);
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.options.isEmpty) return const SizedBox.shrink();
    final children = widget.options
        .map(
          (o) => _RadioItem(
            key: ValueKey(o.value),
            option: o,
            selected: o.value == widget.value,
            enabled: widget.enabled && o.enabled,
            focusNode: _nodes[o.value]!,
            onTap: () => _activate(o),
          ),
        )
        .toList();
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: Focus(
        onKeyEvent: _key,
        canRequestFocus: false,
        child: widget.horizontal
            ? Wrap(spacing: 8, children: children)
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
      ),
    );
  }
}

class _RadioItem<T extends Object> extends StatefulWidget {
  const _RadioItem({
    super.key,
    required this.option,
    required this.selected,
    required this.enabled,
    required this.focusNode,
    required this.onTap,
  });
  final SxxwOption<T> option;
  final bool selected, enabled;
  final FocusNode focusNode;
  final VoidCallback onTap;
  @override
  State<_RadioItem<T>> createState() => _RadioItemState<T>();
}

class _RadioItemState<T extends Object> extends State<_RadioItem<T>> {
  bool _hover = false, _focus = false;
  @override
  Widget build(BuildContext context) {
    final cc = context.sxxwComponents;
    final color =
        cc[_focus
            ? SxxwComponentColorToken.checkboxFocusOutline
            : _hover
            ? SxxwComponentColorToken.checkboxHoverBorder
            : SxxwComponentColorToken.checkboxBorder];
    final duration = elementMotionEnabled(context)
        ? const Duration(milliseconds: 120)
        : Duration.zero;
    return Semantics(
      checked: widget.selected,
      inMutuallyExclusiveGroup: true,
      enabled: widget.enabled,
      focusable: widget.enabled,
      focused: _focus,
      label: widget.option.label,
      onTap: widget.enabled ? widget.onTap : null,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            focusNode: widget.focusNode,
            onTap: widget.enabled ? widget.onTap : null,
            onHover: (v) => setState(() => _hover = v),
            onFocusChange: (v) => setState(() => _focus = v),
            borderRadius: BorderRadius.circular(4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Opacity(
                opacity: widget.enabled ? 1 : .5,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElementVisual(
                        duration: duration,
                        curve: Curves.easeOut,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color,
                            width: _focus ? 2 : 1.2,
                          ),
                        ),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: Center(
                            child: TweenAnimationBuilder<double>(
                              duration: duration,
                              curve: Curves.easeOut,
                              tween: Tween(end: widget.selected ? 1 : 0),
                              builder: (_, value, _) => Transform.scale(
                                scale: value,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color:
                                        cc[SxxwComponentColorToken
                                            .checkboxFill],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        widget.option.label,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              context.sxxwColors[SxxwColorToken.contentPrimary],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Explicit tri-state control, independent of the P0 boolean checkbox API.
class SxxwMixedCheckbox extends StatefulWidget {
  const SxxwMixedCheckbox({
    super.key,
    required this.value,
    required this.label,
    this.onChanged,
    this.enabled = true,
    this.focusNode,
    this.semanticLabel,
  });
  final SxxwCheckState value;
  final String label;
  final String? semanticLabel;
  final bool enabled;
  final ValueChanged<SxxwCheckState>? onChanged;
  final FocusNode? focusNode;
  @override
  State<SxxwMixedCheckbox> createState() => _SxxwMixedCheckboxState();
}

class _SxxwMixedCheckboxState extends State<SxxwMixedCheckbox>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 240),
  );
  late double _checkFrom = widget.value == SxxwCheckState.checked ? 1 : 0;
  late double _dashFrom = widget.value == SxxwCheckState.mixed ? 1 : 0;
  late double _checkTo = _checkFrom, _dashTo = _dashFrom;
  double _scaleFrom = 1;
  bool _hover = false, _focus = false;
  double _mark(double from, double to) {
    final elapsed = _motion.value * _motion.duration!.inMilliseconds;
    final delay = to > from && from == 0 ? 80 : 0;
    final t = ((elapsed - delay) / (to > from ? 160 : 120)).clamp(0.0, 1.0);
    return from +
        (to - from) * (to > from ? elementOut : Curves.easeIn).transform(t);
  }

  double get _scale {
    if (_motion.isCompleted) return 1;
    final t = (_motion.value * _motion.duration!.inMilliseconds / 220).clamp(
      0.0,
      1.0,
    );
    final peak = _checkTo + _dashTo > 0 ? 1.18 : .88;
    return t < .4
        ? _scaleFrom + (peak - _scaleFrom) * elementOut.transform(t / .4)
        : peak + (1 - peak) * elementOut.transform((t - .4) / .6);
  }

  @override
  void didUpdateWidget(SxxwMixedCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _checkFrom = _mark(_checkFrom, _checkTo);
      _dashFrom = _mark(_dashFrom, _dashTo);
      _scaleFrom = _scale;
      _checkTo = widget.value == SxxwCheckState.checked ? 1 : 0;
      _dashTo = widget.value == SxxwCheckState.mixed ? 1 : 0;
      _motion.duration = Duration(
        milliseconds: widget.value == SxxwCheckState.unchecked ? 220 : 240,
      );
      if (elementMotionEnabled(context)) {
        _motion.forward(from: 0);
      } else {
        _motion.value = 1;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!elementMotionEnabled(context)) {
      _motion.stop();
      _motion.value = 1;
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.semanticLabel ?? widget.label;
    if (name.trim().isEmpty)
      throw ArgumentError('Mixed checkbox requires a semantic name');
    final cc = context.sxxwComponents;
    final active = widget.value != SxxwCheckState.unchecked;
    final duration = elementMotionEnabled(context)
        ? const Duration(milliseconds: 120)
        : Duration.zero;
    void activate() {
      if (widget.enabled) widget.onChanged?.call(widget.value.next);
    }

    return Semantics(
      label: name,
      checked: widget.value == SxxwCheckState.checked,
      mixed: widget.value == SxxwCheckState.mixed,
      enabled: widget.enabled,
      focused: _focus,
      focusable: widget.enabled,
      onTap: widget.enabled ? activate : null,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.enabled ? activate : null,
            focusNode: widget.focusNode,
            canRequestFocus: widget.enabled,
            onHover: (v) => setState(() => _hover = widget.enabled && v),
            onFocusChange: (v) => setState(() => _focus = v),
            borderRadius: BorderRadius.circular(4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Opacity(
                opacity: widget.enabled ? 1 : .5,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: AnimatedBuilder(
                        animation: _motion,
                        builder: (_, _) => Transform.scale(
                          scale: _scale,
                          child: ElementVisual(
                            duration: duration,
                            decoration: BoxDecoration(
                              color:
                                  cc[active
                                      ? (_hover
                                            ? SxxwComponentColorToken
                                                  .checkboxHoverFill
                                            : SxxwComponentColorToken
                                                  .checkboxFill)
                                      : (_hover
                                            ? SxxwComponentColorToken
                                                  .checkboxHoverBackground
                                            : SxxwComponentColorToken
                                                  .checkboxBackground)],
                              borderRadius: BorderRadius.circular(
                                Theme.of(context).brightness == Brightness.dark
                                    ? 4
                                    : 2,
                              ),
                              border: Border.all(
                                width: _focus ? 2 : 1.2,
                                color:
                                    cc[_focus
                                        ? SxxwComponentColorToken
                                              .checkboxFocusOutline
                                        : _hover
                                        ? SxxwComponentColorToken
                                              .checkboxHoverBorder
                                        : SxxwComponentColorToken
                                              .checkboxBorder],
                              ),
                            ),
                            child: CustomPaint(
                              size: const Size(16, 16),
                              painter: _MixedMark(
                                cc[SxxwComponentColorToken.checkboxMark],
                                _mark(_checkFrom, _checkTo),
                                _mark(_dashFrom, _dashTo),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        widget.label,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MixedMark extends CustomPainter {
  const _MixedMark(this.color, this.check, this.dash);
  final Color color;
  final double check, dash;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * .24, size.height * .5)
      ..lineTo(size.width * .44, size.height * .7)
      ..lineTo(size.width * .78, size.height * .32);
    if (check > 0) {
      final m = path.computeMetrics().first;
      canvas.drawPath(m.extractPath(0, m.length * check), paint);
    }
    if (dash > 0)
      canvas.drawLine(
        Offset(size.width * .25, size.height * .5),
        Offset(size.width * (.25 + .5 * dash), size.height * .5),
        paint,
      );
  }

  @override
  bool shouldRepaint(_MixedMark oldDelegate) =>
      color != oldDelegate.color ||
      check != oldDelegate.check ||
      dash != oldDelegate.dash;
}
