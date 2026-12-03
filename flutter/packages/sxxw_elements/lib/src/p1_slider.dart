import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'motion.dart';
import 'p1_models.dart';

/// Host-controlled single-value slider with reference geometry, not a percent API.
class SxxwSlider extends StatefulWidget {
  SxxwSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step,
    this.onChangeStart,
    this.onChangeEnd,
    this.onChangeCancel,
    this.enabled = true,
    this.isActive = true,
    this.focusNode,
    this.semanticLabel,
    this.labelBuilder,
    this.showTicks = true,
  }) {
    scale.normalize(value);
  }
  final double value, min, max;
  final double? step;
  final ValueChanged<double>? onChanged,
      onChangeStart,
      onChangeEnd,
      onChangeCancel;
  final bool enabled, isActive, showTicks;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final String Function(double value)? labelBuilder;
  SxxwSliderScale get scale => SxxwSliderScale(min: min, max: max, step: step);
  @override
  State<SxxwSlider> createState() => _SxxwSliderState();
}

class _SxxwSliderState extends State<SxxwSlider> with WidgetsBindingObserver {
  double? _preview;
  bool _dragging = false, _pressed = false, _hover = false, _focused = false;
  bool _applicationActive = true;
  int _generation = 0;
  int? _trackingPointer;
  double get _committed => widget.scale.normalize(widget.value);
  double get _value => _preview ?? _committed;
  bool get _enabled => widget.enabled && widget.isActive && _applicationActive;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (_applicationActive == active) return;
    setState(() {
      _applicationActive = active;
      if (!active) {
        _generation++;
        _trackingPointer = null;
        _dragging = false;
        _pressed = false;
        _preview = null;
      }
    });
  }

  @override
  void didUpdateWidget(SxxwSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled ||
        oldWidget.min != widget.min ||
        oldWidget.max != widget.max ||
        oldWidget.step != widget.step) {
      _generation++;
      _trackingPointer = null;
      _dragging = false;
      _pressed = false;
      _preview = null;
    }
  }

  void _begin() {
    if (!_enabled || _dragging) return;
    _generation++;
    setState(() {
      _dragging = true;
      _pressed = true;
      _preview = _committed;
    });
    widget.onChangeStart?.call(_committed);
  }

  void _at(double x, double width) {
    if (!_enabled || !_dragging) return;
    var fraction = ((x - 12) / (width - 24)).clamp(0.0, 1.0);
    if (Directionality.of(context) == TextDirection.rtl)
      fraction = 1 - fraction;
    final next = widget.scale.fromFraction(fraction);
    if (next == _value) return;
    setState(() => _preview = next);
    widget.onChanged?.call(next);
  }

  void _finish({bool cancelled = false}) {
    if (!_dragging) return;
    final target = _value;
    setState(() {
      _dragging = false;
      _pressed = false;
    });
    if (cancelled) {
      widget.onChangeCancel?.call(target);
    } else {
      widget.onChangeEnd?.call(target);
    }
    final generation = ++_generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && generation == _generation && !_dragging)
        setState(() => _preview = null);
    });
  }

  void _keyboardValue(double value) {
    if (!_enabled || _dragging) return;
    _begin();
    final next = widget.scale.normalize(value);
    if (_value != next) {
      setState(() => _preview = next);
      widget.onChanged?.call(next);
    }
    _finish();
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (!_enabled || event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.home)
      _keyboardValue(widget.min);
    else if (key == LogicalKeyboardKey.end)
      _keyboardValue(widget.max);
    else {
      var direction = 0;
      if (key == LogicalKeyboardKey.arrowUp) direction = 1;
      if (key == LogicalKeyboardKey.arrowDown) direction = -1;
      if (key == LogicalKeyboardKey.arrowRight)
        direction = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
      if (key == LogicalKeyboardKey.arrowLeft)
        direction = Directionality.of(context) == TextDirection.rtl ? 1 : -1;
      if (direction == 0) return KeyEventResult.ignored;
      _keyboardValue(widget.scale.adjacent(_committed, direction));
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      if (!bounds.hasBoundedWidth || bounds.maxWidth <= 24) {
        throw ArgumentError('Slider requires a bounded width greater than24');
      }
      final colors = context.sxxwColors;
      final motion =
          elementMotionEnabled(context) &&
          _applicationActive &&
          widget.isActive;
      final positionDuration = motion && !_dragging
          ? const Duration(milliseconds: 160)
          : Duration.zero;
      final label = widget.labelBuilder?.call(_value);
      final increased = widget.scale.adjacent(_committed, 1);
      final decreased = widget.scale.adjacent(_committed, -1);
      String describe(double value, String? customLabel) =>
          customLabel?.isNotEmpty == true
          ? customLabel!
          : value.toStringAsFixed(2);
      return Semantics(
        label: widget.semanticLabel,
        slider: true,
        value: describe(_value, label),
        increasedValue: _enabled
            ? describe(increased, widget.labelBuilder?.call(increased))
            : null,
        decreasedValue: _enabled
            ? describe(decreased, widget.labelBuilder?.call(decreased))
            : null,
        enabled: _enabled,
        onIncrease: _enabled ? () => _keyboardValue(increased) : null,
        onDecrease: _enabled ? () => _keyboardValue(decreased) : null,
        child: Focus(
          focusNode: widget.focusNode,
          canRequestFocus: _enabled,
          onFocusChange: (v) => setState(() => _focused = v),
          onKeyEvent: _key,
          child: MouseRegion(
            onEnter: (_) => setState(() => _hover = true),
            onExit: (_) => setState(() => _hover = false),
            child: Opacity(
              opacity: widget.enabled ? 1 : .5,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: _enabled
                        ? (_) => setState(() => _pressed = true)
                        : null,
                    onTapCancel: () => setState(() => _pressed = _dragging),
                    onTapUp: _enabled
                        ? (d) {
                            _begin();
                            _at(d.localPosition.dx, bounds.maxWidth);
                            _finish();
                          }
                        : null,
                    onHorizontalDragStart: _enabled
                        ? (d) {
                            _begin();
                            _at(d.localPosition.dx, bounds.maxWidth);
                          }
                        : null,
                    onHorizontalDragUpdate: _enabled
                        ? (d) => _at(d.localPosition.dx, bounds.maxWidth)
                        : null,
                    onHorizontalDragEnd: _enabled ? (_) => _finish() : null,
                    onHorizontalDragCancel: _enabled
                        ? () => _finish(cancelled: true)
                        : null,
                    // Raw cancellation arrives before the drag recognizer can
                    // turn an accepted PointerCancel into a normal drag end.
                    child: Listener(
                      onPointerDown: (event) {
                        if (_enabled) _trackingPointer ??= event.pointer;
                      },
                      onPointerUp: (event) {
                        if (_trackingPointer == event.pointer)
                          _trackingPointer = null;
                      },
                      onPointerCancel: (event) {
                        if (_trackingPointer == event.pointer) {
                          _trackingPointer = null;
                          _finish(cancelled: true);
                        }
                      },
                      child: SizedBox(
                        height: 40,
                        width: double.infinity,
                        child: TweenAnimationBuilder<double>(
                          key: ValueKey(positionDuration == Duration.zero),
                          duration: positionDuration,
                          curve: Curves.fastOutSlowIn,
                          tween: Tween(end: widget.scale.fraction(_value)),
                          builder: (context, fraction, _) =>
                              TweenAnimationBuilder<double>(
                                key: ValueKey(motion),
                                duration: motion
                                    ? const Duration(milliseconds: 120)
                                    : Duration.zero,
                                curve: Curves.fastOutSlowIn,
                                tween: Tween(
                                  end: !_enabled
                                      ? 1
                                      : _pressed
                                      ? 1.2
                                      : _hover
                                      ? 1.15
                                      : 1,
                                ),
                                builder: (context, scale, _) => CustomPaint(
                                  key: const ValueKey('sxxw-p1-slider-paint'),
                                  painter: _SliderPaint(
                                    fraction: fraction,
                                    thumbScale: scale,
                                    rtl:
                                        Directionality.of(context) ==
                                        TextDirection.rtl,
                                    showTicks: widget.showTicks,
                                    focused: _focused,
                                    track: colors[SxxwColorToken.borderTrack],
                                    low:
                                        colors[SxxwColorToken.contentSecondary],
                                    high: colors[SxxwColorToken.contentPrimary],
                                    thumb:
                                        colors[_hover
                                            ? SxxwColorToken.backgroundFloat
                                            : SxxwColorToken.backgroundWidget],
                                    focus: colors[SxxwColorToken.brandDefault],
                                  ),
                                ),
                              ),
                        ),
                      ),
                    ),
                  ),
                  if (label != null)
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _SliderPaint extends CustomPainter {
  const _SliderPaint({
    required this.fraction,
    required this.thumbScale,
    required this.rtl,
    required this.showTicks,
    required this.focused,
    required this.track,
    required this.low,
    required this.high,
    required this.thumb,
    required this.focus,
  });
  final double fraction, thumbScale;
  final bool rtl, showTicks, focused;
  final Color track, low, high, thumb, focus;
  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2, left = 12.0, right = size.width - 12;
    final progress = rtl ? 1 - fraction : fraction,
        x = left + (right - left) * progress;
    final paint = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(left, y), Offset(right, y), paint..color = track);
    final start = rtl ? right : left;
    paint.shader = LinearGradient(
      colors: [low, high],
      begin: rtl ? Alignment.centerRight : Alignment.centerLeft,
      end: rtl ? Alignment.centerLeft : Alignment.centerRight,
    ).createShader(Rect.fromLTRB(left, y - 1, right, y + 1));
    canvas.drawLine(Offset(start, y), Offset(x, y), paint);
    paint.shader = null;
    if (showTicks)
      for (var i = 0; i < 5; i++) {
        final t = i / 4, completed = rtl ? t >= progress : t <= progress;
        canvas.drawCircle(
          Offset(left + (right - left) * t, y),
          3,
          paint..color = completed ? high : track,
        );
      }
    canvas.drawCircle(
      Offset(x, y),
      7 * thumbScale,
      paint
        ..color = thumb
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      Offset(x, y),
      7 * thumbScale,
      paint
        ..color = focused ? focus : high
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      Offset(x, y),
      4 * thumbScale,
      paint
        ..color = high
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_SliderPaint old) =>
      fraction != old.fraction ||
      thumbScale != old.thumbScale ||
      rtl != old.rtl ||
      showTicks != old.showTicks ||
      focused != old.focused ||
      track != old.track ||
      low != old.low ||
      high != old.high ||
      thumb != old.thumb ||
      focus != old.focus;
}
