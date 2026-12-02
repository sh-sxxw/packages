import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'style.dart';
import 'motion.dart';
import 'selection_track.dart';

class SxxwCheckbox extends StatefulWidget {
  const SxxwCheckbox({
    super.key,
    required this.value,
    this.label,
    this.semanticLabel,
    this.onChanged,
    this.enabled = true,
    this.focusNode,
  });
  final bool value, enabled;
  final String? label, semanticLabel;
  final ValueChanged<bool>? onChanged;
  final FocusNode? focusNode;
  @override
  State<SxxwCheckbox> createState() => _SxxwCheckboxState();
}

class _SxxwCheckboxState extends State<SxxwCheckbox>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 240),
  );
  late double _fromMark = widget.value ? 1 : 0;
  double _fromScale = 1;
  bool _animate = false;
  bool _hover = false, _focus = false;
  double get _mark {
    final elapsed = _motion.value * _motion.duration!.inMilliseconds;
    final delay = widget.value && _fromMark == 0 ? 80 : 0;
    final t = ((elapsed - delay) / (widget.value ? 160 : 120)).clamp(0.0, 1.0);
    return _fromMark +
        ((widget.value ? 1 : 0) - _fromMark) *
            (widget.value ? elementOut : Curves.easeIn).transform(t);
  }

  double get _scale {
    if (!_animate || _motion.isCompleted) return 1;
    final t = (_motion.value * _motion.duration!.inMilliseconds / 220).clamp(
      0.0,
      1.0,
    );
    final peak = widget.value ? 1.18 : .88;
    return t < .4
        ? _fromScale + (peak - _fromScale) * elementOut.transform(t / .4)
        : peak + (1 - peak) * elementOut.transform((t - .4) / .6);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate = elementMotionEnabled(context);
    if (!_animate) {
      _motion.stop();
      _motion.value = 1;
    }
  }

  @override
  void didUpdateWidget(SxxwCheckbox oldWidget) {
    // Sample the old target before the new controlled target takes over.
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      final elapsed = _motion.value * _motion.duration!.inMilliseconds;
      final delay = oldWidget.value && _fromMark == 0 ? 80 : 0;
      final t = ((elapsed - delay) / (oldWidget.value ? 160 : 120)).clamp(
        0.0,
        1.0,
      );
      _fromMark +=
          ((oldWidget.value ? 1 : 0) - _fromMark) *
          (oldWidget.value ? elementOut : Curves.easeIn).transform(t);
      // Preserve the current rendered scale on rapid reversal as well.
      final st = (elapsed / 220).clamp(0.0, 1.0);
      final peak = oldWidget.value ? 1.18 : .88;
      _fromScale = !_animate || _motion.isCompleted
          ? 1
          : st < .4
          ? _fromScale + (peak - _fromScale) * elementOut.transform(st / .4)
          : peak + (1 - peak) * elementOut.transform((st - .4) / .6);
      _motion.duration = Duration(milliseconds: widget.value ? 240 : 220);
      if (_animate) {
        _motion.forward(from: 0);
      } else {
        _motion.value = 1;
      }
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
    if (name == null || name.trim().isEmpty)
      throw ArgumentError('Checkbox requires a semantic name');
    final c = context.sxxwColors;
    final cc = context.sxxwComponents;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = widget.value
        ? cc[_hover
              ? SxxwComponentColorToken.checkboxHoverFill
              : SxxwComponentColorToken.checkboxFill]
        : cc[_hover
              ? SxxwComponentColorToken.checkboxHoverBackground
              : SxxwComponentColorToken.checkboxBackground];
    final line =
        cc[_focus
            ? SxxwComponentColorToken.checkboxFocusOutline
            : _hover
            ? SxxwComponentColorToken.checkboxHoverBorder
            : SxxwComponentColorToken.checkboxBorder];
    void activate() {
      if (widget.enabled) widget.onChanged?.call(!widget.value);
    }

    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: AnimatedBuilder(
            animation: _motion,
            builder: (context, _) => Transform.scale(
              key: const ValueKey('sxxw-checkbox-scale'),
              scale: _scale,
              child: ElementVisual(
                duration: _animate
                    ? const Duration(milliseconds: 120)
                    : Duration.zero,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(dark ? 4 : 2),
                  border: Border.all(color: line, width: _focus ? 2 : 1.6),
                ),
                child: CustomPaint(
                  key: const ValueKey('sxxw-checkbox-mark'),
                  painter: _CheckStroke(
                    cc[SxxwComponentColorToken.checkboxMark],
                    _mark,
                  ),
                  size: const Size(16, 16),
                ),
              ),
            ),
          ),
        ),
        if (widget.label != null) ...[
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              widget.label!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: context.sxxwFoundations.fontSize(SxxwTextSize.s12),
                color:
                    c[widget.enabled
                        ? SxxwColorToken.contentPrimary
                        : SxxwColorToken.contentDisabled],
              ),
            ),
          ),
        ],
      ],
    );
    return Semantics(
      label: name,
      checked: widget.value,
      enabled: widget.enabled,
      focusable: widget.enabled,
      focused: _focus,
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
              child: Opacity(opacity: widget.enabled ? 1 : .5, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckStroke extends CustomPainter {
  const _CheckStroke(this.color, this.progress);
  final Color color;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final path = Path()
      ..moveTo(size.width * .24, size.height * .5)
      ..lineTo(size.width * .44, size.height * .7)
      ..lineTo(size.width * .78, size.height * .32);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckStroke oldDelegate) =>
      color != oldDelegate.color || progress != oldDelegate.progress;
}

enum SxxwSwitchSize { small, medium }

class SxxwSwitch extends StatefulWidget {
  const SxxwSwitch({
    super.key,
    required this.value,
    required this.semanticLabel,
    this.onChanged,
    this.enabled = true,
    this.size = SxxwSwitchSize.medium,
    this.focusNode,
  });
  final bool value, enabled;
  final String semanticLabel;
  final ValueChanged<bool>? onChanged;
  final SxxwSwitchSize size;
  final FocusNode? focusNode;
  @override
  State<SxxwSwitch> createState() => _SxxwSwitchState();
}

class _SxxwSwitchState extends State<SxxwSwitch>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 220),
  );
  late double _fromPosition = widget.value ? 1 : 0;
  late double _target = _fromPosition;
  late double _fromWidth = _diameter;
  bool _animate = false, _started = false;
  bool _hover = false, _focus = false;
  double get _diameter => widget.size == SxxwSwitchSize.small ? 12 : 18;
  double get _position =>
      _fromPosition +
      (_target - _fromPosition) * elementSpring.transform(_motion.value);
  double get _thumbWidth {
    if (!_animate || _motion.isCompleted) return _diameter;
    final t = _motion.value;
    final peak = widget.size == SxxwSwitchSize.small ? 14.0 : 21.0;
    return t < .45
        ? _fromWidth + (peak - _fromWidth) * elementOut.transform(t / .45)
        : peak + (_diameter - peak) * elementOut.transform((t - .45) / .55);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate = elementMotionEnabled(context);
    if (!_started) {
      _started = true;
      if (_animate) _motion.forward(from: 0);
    }
    if (!_animate) {
      _motion.stop();
      _motion.value = 1;
    }
  }

  @override
  void didUpdateWidget(SxxwSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.size != widget.size) {
      _fromPosition = _target = widget.value ? 1 : 0;
      _fromWidth = _diameter;
      _motion.stop();
      _motion.value = 1;
    } else if (oldWidget.value != widget.value) {
      _fromPosition = _position;
      _fromWidth = _thumbWidth;
      _target = widget.value ? 1 : 0;
      if (_animate) {
        _motion.forward(from: 0);
      } else {
        _motion.value = 1;
      }
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.semanticLabel.trim().isEmpty)
      throw ArgumentError('Switch requires a semantic name');
    final cc = context.sxxwComponents;
    final small = widget.size == SxxwSwitchSize.small;
    final width = small ? 28.0 : 40.0, height = small ? 16.0 : 24.0;
    final thumb = small ? 12.0 : 18.0, inset = small ? 2.0 : 3.0;
    final duration = _animate
        ? const Duration(milliseconds: 120)
        : Duration.zero;
    final background =
        cc[widget.value
            ? _hover
                  ? SxxwComponentColorToken.switchOnHoverTrack
                  : SxxwComponentColorToken.switchOnTrack
            : SxxwComponentColorToken.switchOffTrack];
    final line =
        cc[_focus
            ? SxxwComponentColorToken.switchFocusOutline
            : widget.value
            ? SxxwComponentColorToken.switchOnOutline
            : _hover
            ? SxxwComponentColorToken.switchOffHoverOutline
            : SxxwComponentColorToken.switchOffOutline];
    void activate() {
      if (widget.enabled) widget.onChanged?.call(!widget.value);
    }

    return Semantics(
      label: widget.semanticLabel,
      toggled: widget.value,
      enabled: widget.enabled,
      focusable: widget.enabled,
      focused: _focus,
      onTap: widget.enabled ? activate : null,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            focusNode: widget.focusNode,
            canRequestFocus: widget.enabled,
            onTap: widget.enabled ? activate : null,
            onHover: (v) => setState(() => _hover = widget.enabled && v),
            onFocusChange: (v) => setState(() => _focus = v),
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Opacity(
                  opacity: widget.enabled ? 1 : .5,
                  child: SizedBox(
                    key: ValueKey(widget.size),
                    width: width,
                    height: height,
                    child: AnimatedBuilder(
                      animation: _motion,
                      builder: (context, _) => Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: ElementVisual(
                              duration: duration,
                              decoration: BoxDecoration(
                                color: background,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: line),
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                          Positioned(
                            key: const ValueKey('sxxw-switch-thumb'),
                            left:
                                inset + (width - thumb - 2 * inset) * _position,
                            top: inset,
                            width: _thumbWidth,
                            height: thumb,
                            child: ElementVisual(
                              duration: duration,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.all(
                                  Radius.elliptical(_thumbWidth / 2, thumb / 2),
                                ),
                                color:
                                    cc[widget.value
                                        ? SxxwComponentColorToken.switchOnThumb
                                        : _hover
                                        ? SxxwComponentColorToken
                                              .switchOffHoverThumb
                                        : SxxwComponentColorToken
                                              .switchOffThumb],
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum SxxwSegmentedVariant { brand, neutral, ghost }

enum SxxwSegmentedSize { small, medium }

class SxxwSegmented<T extends Object> extends StatefulWidget {
  SxxwSegmented({
    super.key,
    required List<SxxwOption<T>> options,
    required this.value,
    required this.onChanged,
    this.onReselect,
    this.enabled = true,
    this.variant = SxxwSegmentedVariant.brand,
    this.size = SxxwSegmentedSize.small,
    this.semanticLabel,
  }) : options = validatedOptions(options);

  final List<SxxwOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged, onReselect;
  final bool enabled;
  final SxxwSegmentedVariant variant;
  final SxxwSegmentedSize size;
  final String? semanticLabel;

  @override
  State<SxxwSegmented<T>> createState() => _SxxwSegmentedState<T>();
}

class _SxxwSegmentedState<T extends Object> extends State<SxxwSegmented<T>>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.options,
        value = widget.value,
        enabled = widget.enabled;
    final variant = widget.variant, size = widget.size;
    if (options.isEmpty) {
      _motion.stop();
      return const SizedBox.shrink();
    }
    final cc = context.sxxwComponents;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final style =
        Theme.of(context).textTheme.labelMedium?.copyWith(
          fontSize: context.sxxwFoundations.fontSize(SxxwTextSize.s12),
          fontWeight: FontWeight.w500,
        ) ??
        const TextStyle(fontSize: 12);
    final scaled = MediaQuery.textScalerOf(context).scale(style.fontSize!);
    final visualHeight = math.max(
      size == SxxwSegmentedSize.small ? 24.0 : 28.0,
      scaled * (style.height ?? 1) + 8,
    );
    final slotHeight =
        visualHeight + (variant == SxxwSegmentedVariant.ghost ? 0 : 4);
    final animate = elementMotionEnabled(context);
    final duration = animate
        ? const Duration(milliseconds: 120)
        : Duration.zero;
    final buttons = options.map((option) {
      final selected = option.value == value;
      final active = enabled && option.enabled;
      final foreground =
          cc[!active
              ? SxxwComponentColorToken.segmentedDisabled
              : !selected
              ? SxxwComponentColorToken.segmentedInactive
              : switch (variant) {
                  SxxwSegmentedVariant.brand =>
                    SxxwComponentColorToken.segmentedBrandForeground,
                  SxxwSegmentedVariant.neutral =>
                    SxxwComponentColorToken.segmentedNeutralForeground,
                  SxxwSegmentedVariant.ghost =>
                    SxxwComponentColorToken.segmentedGhostForeground,
                }];
      void activate() {
        if (!active) return;
        if (selected) {
          widget.onReselect?.call(option.value);
        } else {
          widget.onChanged?.call(option.value);
        }
      }

      return Semantics(
        key: ValueKey(option.value),
        onTap: active ? activate : null,
        focusable: active,
        selected: selected,
        enabled: active,
        label: option.label,
        button: true,
        child: ExcludeSemantics(
          child: _SegmentOptionVisual(
            label: option.label,
            active: active,
            selected: selected,
            variant: variant,
            size: size,
            duration: duration,
            style: style.copyWith(color: foreground),
            onPressed: activate,
          ),
        ),
      );
    }).toList();
    return Semantics(
      label: widget.semanticLabel,
      container: true,
      child: FocusTraversalGroup(
        child: LayoutBuilder(
          builder: (context, bounds) {
            if (size == SxxwSegmentedSize.medium && !bounds.hasBoundedWidth) {
              throw ArgumentError('Medium Segmented requires a bounded width');
            }
            final track = ElementSelectionTrack(
              key: const ValueKey('sxxw-segmented-selection'),
              motion: _motion,
              selected: options.indexWhere((option) => option.value == value),
              expanded: size == SxxwSegmentedSize.medium,
              direction: Directionality.of(context),
              animate: animate,
              height: visualHeight,
              fill:
                  cc[switch (variant) {
                    SxxwSegmentedVariant.brand =>
                      SxxwComponentColorToken.segmentedBrandFill,
                    SxxwSegmentedVariant.neutral =>
                      SxxwComponentColorToken.segmentedNeutralFill,
                    SxxwSegmentedVariant.ghost =>
                      SxxwComponentColorToken.segmentedGhostFill,
                  }],
              outline: variant == SxxwSegmentedVariant.brand
                  ? Colors.transparent
                  : cc[SxxwComponentColorToken.segmentedIndicatorOutline],
              children: buttons,
            );
            final row = size == SxxwSegmentedSize.small
                ? SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: track,
                  )
                : track;
            return Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  child: Container(
                    height: slotHeight,
                    decoration: BoxDecoration(
                      color: variant == SxxwSegmentedVariant.ghost
                          ? Colors.transparent
                          : cc[SxxwComponentColorToken.segmentedTrack],
                      borderRadius: BorderRadius.circular(dark ? 8 : 6),
                      border: variant == SxxwSegmentedVariant.ghost
                          ? null
                          : Border.all(
                              color:
                                  cc[SxxwComponentColorToken.segmentedOutline],
                            ),
                    ),
                  ),
                ),
                row,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SegmentOptionVisual extends StatefulWidget {
  const _SegmentOptionVisual({
    required this.label,
    required this.active,
    required this.selected,
    required this.variant,
    required this.size,
    required this.duration,
    required this.style,
    required this.onPressed,
  });
  final String label;
  final bool active, selected;
  final SxxwSegmentedVariant variant;
  final SxxwSegmentedSize size;
  final Duration duration;
  final TextStyle style;
  final VoidCallback onPressed;
  @override
  State<_SegmentOptionVisual> createState() => _SegmentOptionVisualState();
}

class _SegmentOptionVisualState extends State<_SegmentOptionVisual> {
  bool _hover = false, _focus = false;
  @override
  Widget build(BuildContext context) {
    final cc = context.sxxwComponents;
    final highlight = widget.active && !widget.selected && _hover;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        canRequestFocus: widget.active,
        onTap: widget.active ? widget.onPressed : null,
        onHover: (value) => setState(() => _hover = value),
        onFocusChange: (value) => setState(() => _focus = value),
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            child: ElementVisual(
              duration: widget.duration,
              textStyle: widget.style.copyWith(
                color: highlight
                    ? cc[widget.variant == SxxwSegmentedVariant.ghost
                          ? SxxwComponentColorToken
                                .segmentedGhostHoverForeground
                          : SxxwComponentColorToken.segmentedHoverForeground]
                    : widget.style.color,
              ),
              decoration: BoxDecoration(
                color: highlight
                    ? cc[SxxwComponentColorToken.segmentedHoverBackground]
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  width: 2,
                  color: _focus && widget.active
                      ? cc[SxxwComponentColorToken.segmentedFocusOutline]
                      : Colors.transparent,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  maxLines: widget.size == SxxwSegmentedSize.medium ? 2 : null,
                  overflow: widget.size == SxxwSegmentedSize.medium
                      ? TextOverflow.ellipsis
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
