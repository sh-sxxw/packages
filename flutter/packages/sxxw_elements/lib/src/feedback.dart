import 'package:flutter/material.dart';
import 'package:sxxw_theme/sxxw_theme.dart';
import 'motion.dart';

enum SxxwStateKind { empty, loading, error }

class SxxwProgress extends StatelessWidget {
  const SxxwProgress({
    super.key,
    this.size = 24,
    this.semanticLabel,
    this.color,
  });
  final double size;
  final String? semanticLabel;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    if (!size.isFinite || size <= 0) throw ArgumentError.value(size, 'size');
    final foreground = color ?? context.sxxwColors[SxxwColorToken.brandDefault];
    if (MediaQuery.disableAnimationsOf(context)) {
      return Semantics(
        label: semanticLabel,
        liveRegion: semanticLabel != null,
        child: ExcludeSemantics(
          child: SizedBox.square(
            dimension: size,
            child: Icon(Icons.hourglass_empty, size: size, color: foreground),
          ),
        ),
      );
    }
    return SizedBox.square(
      dimension: size,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: foreground,
        semanticsLabel: semanticLabel,
      ),
    );
  }
}

class SxxwStateView extends StatelessWidget {
  const SxxwStateView({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.action,
    this.kind = SxxwStateKind.empty,
  });
  final String title;
  final String? description;
  final Widget? icon, action;
  final SxxwStateKind kind;
  @override
  Widget build(BuildContext context) {
    final f = context.sxxwFoundations;
    final foreground =
        context.sxxwComponents[SxxwComponentColorToken.emptyForeground];
    return Padding(
      padding: EdgeInsets.all(f.space(SxxwSpace.base)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon ??
              (kind == SxxwStateKind.loading
                  ? SxxwProgress(semanticLabel: title)
                  : ExcludeSemantics(
                      child: Icon(
                        kind == SxxwStateKind.error
                            ? Icons.error_outline
                            : Icons.inbox_outlined,
                        size: 32,
                        color: kind == SxxwStateKind.error
                            ? Theme.of(context).colorScheme.error
                            : foreground,
                      ),
                    )),
          SizedBox(height: f.space(SxxwSpace.itemGap)),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: foreground),
          ),
          if (description != null) ...[
            SizedBox(height: f.spacing(SxxwSpacingToken.s4)),
            Text(
              description!,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: foreground),
            ),
          ],
          if (action != null) ...[
            SizedBox(height: f.space(SxxwSpace.itemGap)),
            action!,
          ],
        ],
      ),
    );
  }
}

class SxxwEmpty extends StatelessWidget {
  const SxxwEmpty({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.action,
  });
  final String title;
  final String? description;
  final Widget? icon, action;
  @override
  Widget build(BuildContext context) => SxxwStateView(
    title: title,
    description: description,
    icon: icon,
    action: action,
  );
}

/// One clock per explicit group. Descendant blocks consume it instead of creating local clocks.
class SxxwSkeletonGroup extends StatefulWidget {
  const SxxwSkeletonGroup({
    super.key,
    required this.child,
    this.animate = true,
  });
  final Widget child;
  final bool animate;
  @override
  State<SxxwSkeletonGroup> createState() => _SxxwSkeletonGroupState();
}

class _SxxwSkeletonGroupState extends State<SxxwSkeletonGroup>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _foreground = true, _active = false;
  @override
  void initState() {
    super.initState();
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant SxxwSkeletonGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (mounted) setState(_sync);
  }

  void _sync() {
    final active =
        widget.animate &&
        _foreground &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    _active = active;
    if (active && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!active) {
      _clock.stop();
      _clock.value = 0;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _SkeletonClock(clock: _active ? _clock : null, child: widget.child);
}

class _SkeletonClock extends InheritedWidget {
  const _SkeletonClock({required this.clock, required super.child});
  final Animation<double>? clock;
  @override
  bool updateShouldNotify(_SkeletonClock oldWidget) => oldWidget.clock != clock;
}

class SxxwSkeleton extends StatefulWidget {
  const SxxwSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius,
  });
  final double? width;
  final double height;
  final BorderRadiusGeometry? borderRadius;
  @override
  State<SxxwSkeleton> createState() => _SxxwSkeletonState();
}

class _SxxwSkeletonState extends State<SxxwSkeleton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  AnimationController? _localClock;
  Animation<double>? _phase;
  _SkeletonClock? _group;
  bool _foreground = true, _permitted = false;
  @override
  void initState() {
    super.initState();
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _group = context.dependOnInheritedWidgetOfExactType<_SkeletonClock>();
    _permitted = elementMotionEnabled(context);
    _syncClock();
  }

  void _syncClock() {
    if (_group != null) {
      _localClock?.stop();
      _phase = _permitted && _foreground ? _group!.clock : null;
    } else if (_permitted && _foreground) {
      final clock = _localClock ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400),
      );
      _phase = clock;
      if (!clock.isAnimating) clock.repeat();
    } else {
      _localClock?.stop();
      _phase = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (mounted) setState(_syncClock);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _localClock?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.height,
        width = widget.width,
        borderRadius = widget.borderRadius;
    if (!height.isFinite ||
        height <= 0 ||
        (width != null && (!width.isFinite || width <= 0))) {
      throw ArgumentError('Skeleton dimensions must be positive and finite');
    }
    final clock = _phase;
    final base = context.sxxwColors[SxxwColorToken.backgroundControl];
    final shine = Colors.white.withValues(
      alpha: Theme.of(context).brightness == Brightness.dark ? .07 : .7,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (width == null && !constraints.hasBoundedWidth)
          throw FlutterError(
            'Skeleton needs an explicit width or a bounded container',
          );
        return ExcludeFocus(
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: borderRadius ?? BorderRadius.circular(4),
                child: SizedBox(
                  width: width ?? constraints.maxWidth,
                  height: height,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: const ValueKey('sxxw-skeleton-shimmer'),
                      painter: _ShimmerPaint(base, shine, clock),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ShimmerPaint extends CustomPainter {
  _ShimmerPaint(this.base, this.shine, this.phase) : super(repaint: phase);
  final Color base, shine;
  final Animation<double>? phase;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    if (phase == null || size.isEmpty) return;
    final x = size.width * (phase!.value * 2 - 1);
    final band = Rect.fromLTWH(x, 0, size.width, size.height);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          colors: [
            shine.withValues(alpha: 0),
            shine,
            shine.withValues(alpha: 0),
          ],
        ).createShader(band),
    );
  }

  @override
  bool shouldRepaint(_ShimmerPaint old) =>
      base != old.base || shine != old.shine || phase != old.phase;
}

/// Retains the same content instance; loading immediately isolates its input,
/// focus, semantics and tickers. Readiness crossfades without remounting it.
class SxxwSkeletonView extends StatefulWidget {
  const SxxwSkeletonView({
    super.key,
    required this.loading,
    required this.skeleton,
    required this.child,
  });
  final bool loading;
  final Widget skeleton, child;
  @override
  State<SxxwSkeletonView> createState() => _SxxwSkeletonViewState();
}

class _SxxwSkeletonViewState extends State<SxxwSkeletonView>
    with SingleTickerProviderStateMixin {
  late final _opacity = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    value: widget.loading ? 0 : 1,
  );
  bool _animate = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate = elementMotionEnabled(context);
    if (!_animate) {
      _opacity.stop();
      _opacity.value = widget.loading ? 0 : 1;
    }
  }

  @override
  void didUpdateWidget(SxxwSkeletonView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loading != widget.loading) {
      if (!_animate || widget.loading) {
        _opacity.stop();
        _opacity.value = widget.loading ? 0 : 1;
      } else {
        _opacity.forward();
      }
    }
  }

  @override
  void dispose() {
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _opacity,
    builder: (context, _) => Stack(
      children: [
        Visibility(
          visible: !widget.loading,
          maintainState: true,
          child: TickerMode(
            enabled: !widget.loading,
            child: ExcludeFocus(
              excluding: widget.loading,
              child: ExcludeSemantics(
                excluding: widget.loading,
                child: IgnorePointer(
                  ignoring: widget.loading,
                  child: Opacity(
                    key: const ValueKey('sxxw-skeleton-content-opacity'),
                    opacity: _opacity.value,
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.loading || _opacity.value < 1)
          Opacity(
            opacity: 1 - _opacity.value,
            child: SxxwSkeletonGroup(child: widget.skeleton),
          ),
      ],
    ),
  );
}
