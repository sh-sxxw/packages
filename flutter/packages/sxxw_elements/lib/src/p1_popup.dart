// Adapted by authorization from a_elements@3c256f1dc2d470e3b9d7fe788f2d295528708e25.
// Original: Proprietary. All rights reserved. See THIRD_PARTY_NOTICES.md.
import 'dart:math' as math;

import 'dart:async';

import 'package:sxxw_theme/sxxw_theme.dart';

import 'presentation.dart';
import 'motion.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

enum SxxwPopupTrigger { tap, longPress, manual }

enum SxxwPopupPlacement { above, below }

enum SxxwPopupAnimation { none, date }

/// Optional host-owned handle; detached controllers are harmless no-ops.
class SxxwPopupController<T> {
  _SxxwPopupState<T>? _state;

  bool get isOpen => _state?._open ?? false;
  void open() => _state?._show();
  void close() => _state?._hide();
  void toggle() => isOpen ? close() : open();
  Future<SxxwDismissResult<T>> show() =>
      _state?._show() ??
      Future.value(
        SxxwDismissResult<T>.dismissed(SxxwDismissReason.hostRemoved),
      );
  Future<SxxwDismissResult<T>>? get result => _state?._completion?.future;
  bool confirm(T value) =>
      _state?._hide(result: SxxwDismissResult<T>.confirmed(value)) ?? false;
  bool dismiss([SxxwDismissReason reason = SxxwDismissReason.programmatic]) =>
      _state?._hide(result: SxxwDismissResult<T>.dismissed(reason)) ?? false;
}

/// Anchored bubble with natural Widget sizing and viewport-aware placement.
/// Supply exactly one of [content] and [popupBuilder].
class SxxwPopup<T> extends StatefulWidget {
  SxxwPopup({
    super.key,
    required this.child,
    this.content,
    this.popupBuilder,
    this.controller,
    this.trigger = SxxwPopupTrigger.tap,
    this.placement = SxxwPopupPlacement.above,
    this.anchorAlignment = AlignmentDirectional.centerStart,
    this.enabled = true,
    this.showArrow = true,
    this.scrollable = true,
    this.maxWidth = 280,
    this.maxHeight,
    this.gap = 4,
    this.padding = const EdgeInsets.all(12),
    this.viewportMargin = const EdgeInsets.all(12),
    this.backgroundColor,
    this.foregroundColor,
    this.radius,
    this.semanticLabel,
    this.animation = SxxwPopupAnimation.none,
    this.onDismissed,
  }) {
    final insets = padding.resolve(TextDirection.ltr);
    final coordinates = [
      insets.left,
      insets.top,
      insets.right,
      insets.bottom,
      viewportMargin.left,
      viewportMargin.top,
      viewportMargin.right,
      viewportMargin.bottom,
    ];
    if ((content == null) == (popupBuilder == null) ||
        !maxWidth.isFinite ||
        maxWidth <= 0 ||
        (maxHeight != null && (!maxHeight!.isFinite || maxHeight! <= 0)) ||
        !gap.isFinite ||
        gap < 0 ||
        (radius != null && (!radius!.isFinite || radius! < 0)) ||
        coordinates.any((value) => !value.isFinite || value < 0)) {
      throw ArgumentError('Invalid popup content or finite geometry');
    }
  }

  final Widget child;
  final Widget? content;
  final WidgetBuilder? popupBuilder;
  final SxxwPopupController<T>? controller;
  final SxxwPopupTrigger trigger;
  final SxxwPopupPlacement placement;

  /// Loosens a stretched parent's constraints around the actual trigger.
  /// Set null when the entire allocated area should be the anchor.
  final AlignmentGeometry? anchorAlignment;
  final bool enabled, showArrow, scrollable;
  final double maxWidth, gap;
  final double? maxHeight, radius;
  final EdgeInsetsGeometry padding;
  final EdgeInsets viewportMargin;
  final Color? backgroundColor, foregroundColor;
  final String? semanticLabel;
  final SxxwPopupAnimation animation;
  final ValueChanged<SxxwDismissResult<T>>? onDismissed;

  /// Available inside [popupBuilder] and the popup's content subtree.
  static SxxwPopupController<V> of<V>(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_PopupScope<V>>()?.controller ??
      (throw StateError('SxxwPopup.of requires a popup content context'));

  @override
  State<SxxwPopup<T>> createState() => _SxxwPopupState<T>();
}

class _SxxwPopupState<T> extends State<SxxwPopup<T>>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _portal = OverlayPortalController();
  final _ownedController = SxxwPopupController<T>();
  final _triggerFocus = FocusNode(debugLabel: 'Popup trigger');
  final _popupFocus = FocusScopeNode(debugLabel: 'Popup content');
  FocusNode? _previousFocus;
  LocalHistoryEntry? _history;
  bool _open = false;
  bool _closing = false;
  bool _foreground = true;
  Completer<SxxwDismissResult<T>>? _completion;
  SxxwDismissResult<T>? _locked;
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
    reverseDuration: const Duration(milliseconds: 120),
  );

  SxxwPopupController<T> get _controller =>
      widget.controller ?? _ownedController;

  void _attach() {
    if (_controller._state != null && _controller._state != this) {
      throw StateError(
        'An SxxwPopupController can only control one mounted popup',
      );
    }
    _controller._state = this;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _attach();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      if (_closing) {
        _remove();
      } else {
        _motion.stop();
        if (_open) _motion.value = 1;
      }
    }
  }

  @override
  void didUpdateWidget(covariant SxxwPopup<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _hide(
        result: SxxwDismissResult<T>.dismissed(SxxwDismissReason.hostRemoved),
      );
      (oldWidget.controller ?? _ownedController)._state = null;
      _attach();
    }
    if (!widget.enabled && _open) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !widget.enabled) _hide();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!elementMotionEnabled(context)) {
      if (_closing) {
        _remove();
      } else if (_open) {
        _motion.value = 1;
      }
    }
  }

  Future<SxxwDismissResult<T>> _show() {
    if (_open || _closing) return _completion!.future;
    if (!mounted || !widget.enabled)
      return Future.value(
        SxxwDismissResult<T>.dismissed(SxxwDismissReason.programmatic),
      );
    _completion = Completer<SxxwDismissResult<T>>();
    _locked = null;
    _previousFocus = FocusManager.instance.primaryFocus;
    setState(() => _open = true);
    _portal.show();
    if (widget.animation == SxxwPopupAnimation.date &&
        elementMotionEnabled(context) &&
        _foreground) {
      _motion.forward(from: 0);
    } else {
      _motion.value = 1;
    }
    final route = ModalRoute.of(context);
    if (route != null) {
      _history = LocalHistoryEntry(
        onRemove: () {
          _history = null;
          _hide(result: SxxwDismissResult<T>.dismissed(SxxwDismissReason.back));
        },
      );
      route.addLocalHistoryEntry(_history!);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open) _popupFocus.requestFocus();
    });
    return _completion!.future;
  }

  bool _hide({SxxwDismissResult<T>? result}) {
    if (!_open || _closing) return false;
    _open = false;
    _closing = true;
    _locked =
        result ??
        SxxwDismissResult<T>.dismissed(SxxwDismissReason.programmatic);
    // Disable the exiting content before another pointer or accessibility
    // activation can request work from it. The paint stays alive for exit.
    if (mounted) setState(() {});
    if (widget.animation == SxxwPopupAnimation.date &&
        elementMotionEnabled(context) &&
        _foreground) {
      _motion.reverse().whenCompleteOrCancel(_remove);
    } else {
      _remove();
    }
    return true;
  }

  void _remove() {
    if (!_closing) return;
    final binding = WidgetsBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      // OverlayPortalController cannot change visibility during build/layout.
      binding.addPostFrameCallback((_) => _remove());
      return;
    }
    _closing = false;
    _motion.stop();
    _portal.hide();
    final history = _history;
    _history = null;
    history?.remove();
    if (mounted) setState(() {});
    final previous = _previousFocus;
    _previousFocus = null;
    if (previous?.context != null && previous!.canRequestFocus) {
      previous.requestFocus();
    }
    final completion = _completion, result = _locked!;
    final callback = widget.onDismissed;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (completion != null && !completion.isCompleted) {
        completion.complete(result);
        callback?.call(result);
      }
    });
  }

  @override
  void dispose() {
    _open = false;
    _closing = false;
    WidgetsBinding.instance.removeObserver(this);
    _controller._state = null;
    _history?.remove();
    _triggerFocus.dispose();
    _popupFocus.dispose();
    _motion.dispose();
    final completion = _completion;
    if (completion != null && !completion.isCompleted) {
      final result =
          _locked ??
          SxxwDismissResult<T>.dismissed(SxxwDismissReason.hostRemoved);
      final callback = widget.onDismissed;
      scheduleMicrotask(() {
        if (!completion.isCompleted) {
          completion.complete(result);
          callback?.call(result);
        }
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final portal = OverlayPortal.overlayChildLayoutBuilder(
      controller: _portal,
      overlayLocation: OverlayChildLocation.rootOverlay,
      overlayChildBuilder: (context, info) {
        final cc = context.sxxwComponents;
        final media = MediaQuery.of(context);
        final anchor = MatrixUtils.transformRect(
          info.childPaintTransform,
          Offset.zero & info.childSize,
        );
        final margin = widget.viewportMargin;
        final avoid = EdgeInsets.fromLTRB(
          math.max(media.padding.left, media.viewInsets.left) + margin.left,
          math.max(media.padding.top, media.viewInsets.top) + margin.top,
          math.max(media.padding.right, media.viewInsets.right) + margin.right,
          math.max(media.padding.bottom, media.viewInsets.bottom) +
              margin.bottom,
        );
        final radius =
            widget.radius ??
            context.sxxwFoundations.componentRadius(SxxwComponentRadius.menu);
        Widget content = Builder(
          builder: widget.popupBuilder ?? (_) => widget.content!,
        );
        if (widget.scrollable) content = SingleChildScrollView(child: content);
        return AnimatedBuilder(
          animation: _motion,
          // Keep the barrier's BlockSemantics inside the overlay boundary;
          // otherwise it can also suppress the portal's actionable content.
          builder: (context, _) => Semantics(
            container: true,
            explicitChildNodes: true,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ModalBarrier(
                    color: Colors.transparent,
                    onDismiss: () => _hide(
                      result: SxxwDismissResult<T>.dismissed(
                        SxxwDismissReason.barrier,
                      ),
                    ),
                    semanticsLabel: MaterialLocalizations.of(
                      context,
                    ).modalBarrierDismissLabel,
                  ),
                ),
                _PopupPositioner(
                  anchor: anchor,
                  avoid: avoid,
                  placement: widget.placement,
                  maxWidth: widget.maxWidth,
                  maxHeight: widget.maxHeight,
                  gap: widget.gap,
                  arrow: widget.showArrow ? 7 : 0,
                  radius: radius,
                  progress: _closing
                      ? 1 - Curves.easeIn.transform(1 - _motion.value)
                      : Curves.easeOut.transform(_motion.value),
                  color:
                      widget.backgroundColor ??
                      cc[SxxwComponentColorToken.menuFill],
                  child: IgnorePointer(
                    ignoring: _closing,
                    child: ExcludeSemantics(
                      excluding: _closing,
                      child: ExcludeFocus(
                        excluding: _closing,
                        child: _PopupScope<T>(
                          controller: _controller,
                          child: FocusScope(
                            node: _popupFocus,
                            onKeyEvent: (_, event) {
                              if (event is KeyDownEvent &&
                                  event.logicalKey ==
                                      LogicalKeyboardKey.escape) {
                                _hide(
                                  result: SxxwDismissResult<T>.dismissed(
                                    SxxwDismissReason.cancelled,
                                  ),
                                );
                                return KeyEventResult.handled;
                              }
                              return KeyEventResult.ignored;
                            },
                            child: Material(
                              key: const ValueKey('sxxw-popup-surface'),
                              type: MaterialType.transparency,
                              borderRadius: BorderRadius.circular(radius),
                              clipBehavior: Clip.antiAlias,
                              child: DefaultTextStyle(
                                style:
                                    (Theme.of(context).textTheme.bodySmall ??
                                            const TextStyle())
                                        .copyWith(
                                          color:
                                              widget.foregroundColor ??
                                              context.sxxwColors[SxxwColorToken
                                                  .contentPrimary],
                                        ),
                                child: Padding(
                                  padding: widget.padding,
                                  child: content,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      child: FocusableActionDetector(
        focusNode: _triggerFocus,
        enabled: widget.enabled && widget.trigger != SxxwPopupTrigger.manual,
        mouseCursor: widget.enabled && widget.trigger != SxxwPopupTrigger.manual
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _controller.toggle();
              return null;
            },
          ),
        },
        child: Semantics(
          button: widget.trigger != SxxwPopupTrigger.manual,
          enabled: widget.trigger == SxxwPopupTrigger.manual
              ? null
              : widget.enabled,
          expanded: _open,
          label: widget.semanticLabel,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled && widget.trigger == SxxwPopupTrigger.tap
                ? _controller.toggle
                : null,
            onLongPress:
                widget.enabled && widget.trigger == SxxwPopupTrigger.longPress
                ? _controller.toggle
                : null,
            child: widget.child,
          ),
        ),
      ),
    );
    return widget.anchorAlignment == null
        ? portal
        : Align(
            alignment: widget.anchorAlignment!,
            widthFactor: 1,
            heightFactor: 1,
            child: portal,
          );
  }
}

class _PopupScope<T> extends InheritedWidget {
  const _PopupScope({required this.controller, required super.child});
  final SxxwPopupController<T> controller;
  @override
  bool updateShouldNotify(_PopupScope<T> oldWidget) =>
      controller != oldWidget.controller;
}

class _PopupPositioner extends SingleChildRenderObjectWidget {
  const _PopupPositioner({
    required this.anchor,
    required this.avoid,
    required this.placement,
    required this.maxWidth,
    required this.maxHeight,
    required this.gap,
    required this.arrow,
    required this.radius,
    required this.color,
    required this.progress,
    required super.child,
  });
  final Rect anchor;
  final EdgeInsets avoid;
  final SxxwPopupPlacement placement;
  final double maxWidth, gap, arrow, radius, progress;
  final double? maxHeight;
  final Color color;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPopup(this);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderPopup renderObject,
  ) {
    renderObject.config = this;
  }
}

class _RenderPopup extends RenderShiftedBox {
  _RenderPopup(this._config) : super(null);
  _PopupPositioner _config;
  Rect _body = Rect.zero;
  bool _above = true;

  set config(_PopupPositioner value) {
    _config = value;
    markNeedsLayout();
    markNeedsPaint();
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    final c = _config;
    final safe = Rect.fromLTRB(
      c.avoid.left.clamp(0, size.width),
      c.avoid.top.clamp(0, size.height),
      math.max(c.avoid.left, size.width - c.avoid.right).clamp(0, size.width),
      math.max(c.avoid.top, size.height - c.avoid.bottom).clamp(0, size.height),
    );
    final top = c.anchor.top.clamp(safe.top, safe.bottom);
    final bottom = c.anchor.bottom.clamp(safe.top, safe.bottom);
    final above = math.max(0.0, top - safe.top - c.gap - c.arrow);
    final below = math.max(0.0, safe.bottom - bottom - c.gap - c.arrow);
    child!.layout(
      BoxConstraints(
        maxWidth: math.min(c.maxWidth, safe.width),
        maxHeight: math.min(
          c.maxHeight ?? double.infinity,
          math.max(above, below),
        ),
      ),
      parentUsesSize: true,
    );
    final preferredAbove = c.placement == SxxwPopupPlacement.above;
    final preferred = preferredAbove ? above : below;
    final alternative = preferredAbove ? below : above;
    _above = child!.size.height <= preferred || preferred >= alternative
        ? preferredAbove
        : !preferredAbove;
    final left = (c.anchor.center.dx - child!.size.width / 2).clamp(
      safe.left,
      safe.right - child!.size.width,
    );
    final y =
        (_above
                ? top - c.gap - c.arrow - child!.size.height
                : bottom + c.gap + c.arrow)
            .clamp(safe.top, safe.bottom - child!.size.height);
    _body = Offset(left, y) & child!.size;
    (child!.parentData! as BoxParentData).offset = _body.topLeft;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final p = _config.progress;
    if (p >= 1) {
      _paintBody(context, offset);
      return;
    }
    final anchor = _body.topCenter;
    final scale = .96 + .04 * p;
    final transform = Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(
        anchor.dx * (1 - scale),
        anchor.dy * (1 - scale) - 4 * (1 - p),
        0,
      );
    context.pushOpacity(offset, (p * 255).round(), (context, offset) {
      context.pushTransform(needsCompositing, offset, transform, _paintBody);
    });
  }

  void _paintBody(PaintingContext context, Offset offset) {
    final c = _config;
    final body = _body.shift(offset);
    final radius = math.min(c.radius, math.min(body.width, body.height) / 2);
    var path = Path()
      ..addRRect(RRect.fromRectAndRadius(body, Radius.circular(radius)));
    final arrow = math.min(c.arrow, math.max(0.0, body.width / 2 - radius));
    if (arrow > 0) {
      final x = (offset.dx + c.anchor.center.dx).clamp(
        body.left + radius + arrow,
        body.right - radius - arrow,
      );
      final base = _above ? body.bottom - 1 : body.top + 1;
      path = Path.combine(
        PathOperation.union,
        path,
        Path()
          ..moveTo(x - arrow, base)
          ..lineTo(x, _above ? body.bottom + arrow : body.top - arrow)
          ..lineTo(x + arrow, base)
          ..close(),
      );
    }
    context.canvas.drawShadow(path, Colors.black, 6, true);
    context.canvas.drawPath(path, Paint()..color = c.color);
    super.paint(context, offset);
  }
}

/// The same anchored engine may hold interactive popover content.
typedef SxxwPopover<T> = SxxwPopup<T>;

class SxxwTooltip extends StatelessWidget {
  const SxxwTooltip({
    super.key,
    required this.message,
    required this.child,
    this.enabled = true,
    this.placement = SxxwPopupPlacement.above,
  });
  final String message;
  final Widget child;
  final bool enabled;
  final SxxwPopupPlacement placement;
  @override
  Widget build(BuildContext context) {
    if (message.trim().isEmpty)
      throw ArgumentError('Tooltip requires a readable message');
    final tooltip = Theme.of(context).tooltipTheme;
    return SxxwPopup<void>(
      enabled: enabled,
      placement: placement,
      semanticLabel: message,
      backgroundColor: tooltip.decoration is BoxDecoration
          ? (tooltip.decoration as BoxDecoration).color
          : null,
      foregroundColor: tooltip.textStyle?.color,
      content: Semantics(label: message, child: Text(message)),
      child: child,
    );
  }
}
