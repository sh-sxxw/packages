import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'feedback.dart';
import 'motion.dart';

class SxxwLinearProgress extends StatelessWidget {
  const SxxwLinearProgress({
    super.key,
    this.value,
    this.semanticLabel,
    this.height = 4,
    this.isActive = true,
  });
  final double? value;
  final String? semanticLabel;
  final double height;
  final bool isActive;
  @override
  Widget build(BuildContext context) => _P1Progress(
    value: value,
    semanticLabel: semanticLabel,
    extent: height,
    circular: false,
    isActive: isActive,
  );
}

class SxxwCircularProgress extends StatelessWidget {
  const SxxwCircularProgress({
    super.key,
    this.value,
    this.semanticLabel,
    this.size = 24,
    this.isActive = true,
  });
  final double? value;
  final String? semanticLabel;
  final double size;
  final bool isActive;
  @override
  Widget build(BuildContext context) => _P1Progress(
    value: value,
    semanticLabel: semanticLabel,
    extent: size,
    circular: true,
    isActive: isActive,
  );
}

class _P1Progress extends StatefulWidget {
  _P1Progress({
    required this.value,
    required this.semanticLabel,
    required this.extent,
    required this.circular,
    required this.isActive,
  }) {
    if ((value != null && !value!.isFinite) ||
        !extent.isFinite ||
        extent <= 0) {
      throw ArgumentError('Progress requires finite value and positive extent');
    }
  }
  final double? value;
  final String? semanticLabel;
  final double extent;
  final bool circular, isActive;
  @override
  State<_P1Progress> createState() => _P1ProgressState();
}

class _P1ProgressState extends State<_P1Progress>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _motion = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 160),
  );
  late double _from = (widget.value ?? 0).clamp(0.0, 1.0);
  late double _target = _from;
  bool _foreground = true, _animate = false;
  double get _presented =>
      _from + (_target - _from) * Curves.fastOutSlowIn.transform(_motion.value);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _configure();
  }

  @override
  void didUpdateWidget(_P1Progress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _from = oldWidget.value == null
          ? (widget.value ?? 0).clamp(0.0, 1.0)
          : _presented;
      _target = (widget.value ?? 0).clamp(0.0, 1.0);
      _configure(restart: true);
    } else if (oldWidget.isActive != widget.isActive ||
        oldWidget.circular != widget.circular) {
      _configure();
    }
  }

  void _configure({bool restart = false}) {
    _animate = elementMotionEnabled(context) && _foreground && widget.isActive;
    if (widget.value == null) {
      if (!widget.circular && _animate) {
        if (!_motion.isAnimating || restart)
          _motion.repeat(period: const Duration(milliseconds: 1400));
      } else {
        _motion.stop();
        _motion.value = 1;
      }
    } else if (!_animate) {
      _motion.stop();
      _motion.value = 1;
    } else if (restart) {
      _motion.duration = const Duration(milliseconds: 160);
      _motion.forward(from: 0);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (mounted) {
      setState(_configure);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.sxxwColors[SxxwColorToken.brandDefault];
    final track = context.sxxwColors[SxxwColorToken.borderTrack];
    Widget image;
    if (widget.circular && widget.value == null) {
      image = TickerMode(
        enabled: _animate,
        child: SxxwProgress(size: widget.extent, color: color),
      );
    } else {
      image = AnimatedBuilder(
        animation: _motion,
        builder: (context, _) => CustomPaint(
          key: const ValueKey('sxxw-p1-progress-paint'),
          painter: _ProgressPaint(
            value: widget.value == null ? null : _presented,
            phase: _animate ? _motion.value : .5,
            circular: widget.circular,
            color: color,
            track: track,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
          child: SizedBox(
            width: widget.circular ? widget.extent : double.infinity,
            height: widget.extent,
          ),
        ),
      );
    }
    return Semantics(
      label: widget.semanticLabel,
      value: widget.value == null ? null : '${(_target * 100).round()}%',
      child: ExcludeSemantics(child: image),
    );
  }
}

class _ProgressPaint extends CustomPainter {
  const _ProgressPaint({
    required this.value,
    required this.phase,
    required this.circular,
    required this.color,
    required this.track,
    required this.rtl,
  });
  final double? value;
  final double phase;
  final bool circular, rtl;
  final Color color, track;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = track;
    if (circular) {
      final width = math.min(2.0, size.shortestSide / 4);
      final rect = (Offset.zero & size).deflate(width / 2);
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, p);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value!,
        false,
        p..color = color,
      );
    } else {
      final radius = Radius.circular(size.height / 2);
      canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, radius), p);
      final start = value == null ? (phase * 1.35 - .35).clamp(0.0, 1.0) : 0.0;
      final end = value ?? (phase * 1.35).clamp(0.0, 1.0);
      final left = rtl ? 1 - end : start, right = rtl ? 1 - start : end;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(left * size.width, 0, right * size.width, size.height),
          radius,
        ),
        p..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_ProgressPaint old) =>
      value != old.value ||
      phase != old.phase ||
      circular != old.circular ||
      color != old.color ||
      track != old.track ||
      rtl != old.rtl;
}

/// A count or dot decoration; unlike the P0 status badge it carries no tone.
class SxxwCountBadge extends StatelessWidget {
  SxxwCountBadge({
    super.key,
    required int count,
    this.cap = 99,
    this.showZero = false,
    this.semanticLabel,
    this.child,
  }) : count = count,
       isDot = false {
    _validate();
  }
  SxxwCountBadge.dot({super.key, required String semanticLabel, this.child})
    : semanticLabel = semanticLabel,
      count = 0,
      cap = 99,
      showZero = false,
      isDot = true {
    _validate();
  }
  final int count, cap;
  final bool showZero, isDot;
  final String? semanticLabel;
  final Widget? child;
  void _validate() {
    if (count < 0 ||
        cap <= 0 ||
        (isDot && (semanticLabel == null || semanticLabel!.trim().isEmpty))) {
      throw ArgumentError(
        'Expected nonnegative count, positive cap, and a dot semantic name',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = isDot || count > 0 || showZero;
    final text = count > cap ? '$cap+' : '$count';
    final badge = visible
        ? Semantics(
            label: semanticLabel ?? '$count',
            child: ExcludeSemantics(
              child: Container(
                key: const ValueKey('sxxw-count-badge'),
                constraints: isDot
                    ? const BoxConstraints.tightFor(width: 6, height: 6)
                    : const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: isDot
                    ? EdgeInsets.zero
                    : const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: context.sxxwColors[SxxwColorToken.brandDefault],
                  borderRadius: BorderRadius.circular(999),
                ),
                child: isDot
                    ? null
                    : Text(
                        text,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color:
                              context.sxxwColors[SxxwColorToken.contentInverse],
                        ),
                      ),
              ),
            ),
          )
        : const SizedBox.shrink();
    if (child == null) return badge;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child!,
        PositionedDirectional(
          top: -3,
          end: -3,
          child: IgnorePointer(child: badge),
        ),
      ],
    );
  }
}
