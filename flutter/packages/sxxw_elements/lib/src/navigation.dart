import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'style.dart';
import 'motion.dart';

class SxxwMenu<T extends Object> extends StatefulWidget {
  SxxwMenu({
    super.key,
    required List<SxxwOption<T>> options,
    required this.onSelected,
    required this.semanticLabel,
    this.value,
    this.label,
    this.enabled = true,
    this.onCancelled,
    this.constraints,
    this.position = PopupMenuPosition.under,
  }) : options = validatedOptions(options);
  final List<SxxwOption<T>> options;
  final T? value;
  final ValueChanged<T> onSelected;
  final VoidCallback? onCancelled;
  final String semanticLabel;
  final String? label;
  final bool enabled;
  final BoxConstraints? constraints;
  final PopupMenuPosition position;
  @override
  State<SxxwMenu<T>> createState() => _SxxwMenuState<T>();
}

class _SxxwMenuState<T extends Object> extends State<SxxwMenu<T>>
    with SingleTickerProviderStateMixin {
  final _controller = MenuController();
  final _focus = FocusNode();
  late final _motion =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
        reverseDuration: const Duration(milliseconds: 300),
      )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed) {
          final hide = _pendingHide;
          _pendingHide = null;
          hide?.call();
        }
      });
  VoidCallback? _pendingHide;
  bool _animate = false, _closing = false;
  double _closeStart = 1, _closeFrom = 1;
  double get _progress => !_animate
      ? (_closing ? 0 : 1)
      : !_closing
      ? _motion.value
      : _closeFrom *
            (1 -
                const Interval(1 / 3, 1).transform(
                  _closeStart == 0
                      ? 1
                      : (1 - _motion.value / _closeStart).clamp(0.0, 1.0),
                ));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate = elementMotionEnabled(context);
    if (!_animate) {
      _motion.stop();
      if (_closing) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_animate && _closing) {
            final hide = _pendingHide;
            _pendingHide = null;
            _motion.value = 0;
            hide?.call();
          }
        });
      } else if (_controller.isOpen) {
        _motion.value = 1;
      }
    }
  }

  void _requestOpen(Offset? position, VoidCallback show) {
    _pendingHide = null;
    _closing = false;
    show();
    if (_animate) {
      _motion.forward();
    } else {
      _motion.value = 1;
    }
  }

  void _requestClose(VoidCallback hide) {
    if (_pendingHide != null) return;
    _closeFrom = _progress;
    _closeStart = _motion.value;
    _closing = true;
    if (!_animate || _disposing || _motion.value == 0) {
      _motion.stop();
      hide();
    } else {
      _pendingHide = hide;
      _motion.reverse();
    }
  }

  LocalHistoryEntry? _history;
  bool _chosen = false, _disposing = false, _silent = false;
  bool get _active =>
      widget.enabled && widget.options.any((item) => item.enabled);
  void _opened() {
    if (_history != null) return;
    _chosen = false;
    _history = LocalHistoryEntry(
      onRemove: () {
        if (_controller.isOpen) _controller.close();
      },
    );
    ModalRoute.of(context)?.addLocalHistoryEntry(_history!);
  }

  void _closed() {
    final history = _history;
    _history = null;
    history?.remove();
    if (!_disposing && mounted) {
      if (_focus.canRequestFocus) _focus.requestFocus();
      if (!_chosen && !_silent) widget.onCancelled?.call();
    }
    _silent = false;
  }

  @override
  void didUpdateWidget(covariant SxxwMenu<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_active && _controller.isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_active && _controller.isOpen) {
          _silent = true;
          _controller.close();
        }
      });
    }
  }

  @override
  void dispose() {
    _disposing = true;
    _controller.close();
    _history?.remove();
    _pendingHide = null;
    _motion.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.semanticLabel.trim().isEmpty)
      throw ArgumentError('Menu requires a semantic name');
    final cc = context.sxxwComponents;
    final bounds = widget.constraints;
    return RawMenuAnchor(
      controller: _controller,
      childFocusNode: _focus,
      consumeOutsideTaps: true,
      onOpen: _opened,
      onClose: _closed,
      onOpenRequested: _requestOpen,
      onCloseRequested: _requestClose,
      overlayBuilder: (context, info) {
        final n = widget.options.length;
        final unit = 1 / (n + 1.5);
        return CustomSingleChildLayout(
          delegate: _MenuPlacement(
            info.anchorRect,
            info.overlaySize,
            bounds,
            widget.position,
            Directionality.of(context),
          ),
          child: TapRegion(
            groupId: info.tapRegionGroupId,
            consumeOutsideTaps: true,
            onTapOutside: (_) => _controller.close(),
            child: Shortcuts(
              shortcuts: const {
                SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
                SingleActivator(LogicalKeyboardKey.arrowDown):
                    NextFocusIntent(),
                SingleActivator(LogicalKeyboardKey.arrowUp):
                    PreviousFocusIntent(),
              },
              child: Actions(
                actions: {
                  DismissIntent: CallbackAction<DismissIntent>(
                    onInvoke: (_) {
                      _controller.close();
                      return null;
                    },
                  ),
                },
                child: FocusScope(
                  child: FocusTraversalGroup(
                    policy: WidgetOrderTraversalPolicy(),
                    child: AnimatedBuilder(
                      animation: _motion,
                      builder: (context, _) {
                        final p = _progress;
                        return IgnorePointer(
                          ignoring: _closing,
                          child: Opacity(
                            key: const ValueKey('sxxw-menu-opacity'),
                            opacity: const Interval(0, 1 / 3).transform(p),
                            child: ClipRect(
                              child: _MenuViewport(
                                direction: Directionality.of(context),
                                widthFactor: Interval(0, unit).transform(p),
                                heightFactor: Interval(
                                  0,
                                  unit * n,
                                ).transform(p),
                                child: Material(
                                  key: const ValueKey('sxxw-menu-panel'),
                                  elevation: 8,
                                  color: cc[SxxwComponentColorToken.menuFill],
                                  surfaceTintColor: Colors.transparent,
                                  borderRadius: BorderRadius.circular(
                                    context.sxxwFoundations.componentRadius(
                                      SxxwComponentRadius.menu,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: IntrinsicWidth(
                                    child: SingleChildScrollView(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          for (
                                            var i = 0;
                                            i < widget.options.length;
                                            i++
                                          )
                                            Opacity(
                                              opacity: Interval(
                                                (i + 1) * unit,
                                                math.min(1, (i + 2.5) * unit),
                                              ).transform(p),
                                              child: Semantics(
                                                selected:
                                                    widget.options[i].value ==
                                                    widget.value,
                                                child: MenuItemButton(
                                                  autofocus:
                                                      i ==
                                                      widget.options.indexWhere(
                                                        (option) =>
                                                            option.enabled,
                                                      ),
                                                  closeOnActivate: false,
                                                  leadingIcon:
                                                      widget.options[i].icon ==
                                                          null
                                                      ? null
                                                      : Icon(
                                                          widget
                                                              .options[i]
                                                              .icon,
                                                          size: 20,
                                                        ),
                                                  trailingIcon:
                                                      widget.options[i].value ==
                                                          widget.value
                                                      ? const Icon(
                                                          Icons.check,
                                                          size: 18,
                                                        )
                                                      : null,
                                                  style:
                                                      widget.options[i].value !=
                                                          widget.value
                                                      ? null
                                                      : ButtonStyle(
                                                          backgroundColor:
                                                              WidgetStatePropertyAll(
                                                                cc[SxxwComponentColorToken
                                                                    .menuSelected],
                                                              ),
                                                          foregroundColor:
                                                              WidgetStatePropertyAll(
                                                                cc[SxxwComponentColorToken
                                                                    .menuSelectedForeground],
                                                              ),
                                                        ),
                                                  onPressed:
                                                      !widget
                                                              .options[i]
                                                              .enabled ||
                                                          _closing
                                                      ? null
                                                      : () {
                                                          _chosen = true;
                                                          final selected =
                                                              widget
                                                                  .options[i]
                                                                  .value;
                                                          _controller.close();
                                                          widget.onSelected(
                                                            selected,
                                                          );
                                                        },
                                                  child: Text(
                                                    widget.options[i].label,
                                                  ),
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
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      builder: (context, menu, _) {
        void toggle() {
          if (menu.isOpen) {
            menu.close();
          } else if (_active) {
            menu.open();
          }
        }

        if (widget.label == null)
          return IconButton(
            tooltip: widget.semanticLabel,
            focusNode: _focus,
            onPressed: _active ? toggle : null,
            icon: const Icon(Icons.more_vert),
          );
        return Tooltip(
          message: widget.semanticLabel,
          child: TextButton(
            focusNode: _focus,
            onPressed: _active ? toggle : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(widget.label!)),
                const Icon(Icons.expand_more),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MenuViewport extends StatelessWidget {
  const _MenuViewport({
    required this.widthFactor,
    required this.heightFactor,
    required this.direction,
    required this.child,
  });
  final double widthFactor, heightFactor;
  final TextDirection direction;
  final Widget child;
  @override
  Widget build(BuildContext context) => ClipRect(
    key: const ValueKey('sxxw-menu-reveal'),
    clipper: _MenuClip(widthFactor, heightFactor, direction),
    child: child,
  );
}

class _MenuClip extends CustomClipper<Rect> {
  const _MenuClip(this.width, this.height, this.direction);
  final double width, height;
  final TextDirection direction;
  @override
  Rect getClip(Size size) => Rect.fromLTWH(
    direction == TextDirection.ltr ? 0 : size.width * (1 - width),
    0,
    size.width * width,
    size.height * height,
  );
  @override
  bool shouldReclip(_MenuClip old) =>
      width != old.width || height != old.height || direction != old.direction;
}

class _MenuPlacement extends SingleChildLayoutDelegate {
  const _MenuPlacement(
    this.anchor,
    this.viewport,
    this.bounds,
    this.position,
    this.direction,
  );
  final Rect anchor;
  final Size viewport;
  final BoxConstraints? bounds;
  final PopupMenuPosition position;
  final TextDirection direction;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final maxWidth = math.max(
      0.0,
      math.min(viewport.width - 16, bounds?.maxWidth ?? 280),
    );
    final maxHeight = math.max(
      0.0,
      math.min(viewport.height - 16, bounds?.maxHeight ?? double.infinity),
    );
    return BoxConstraints(
      minWidth: math.min(maxWidth, bounds?.minWidth ?? 112),
      maxWidth: maxWidth,
      minHeight: math.min(maxHeight, bounds?.minHeight ?? 0),
      maxHeight: maxHeight,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    var x = direction == TextDirection.ltr
        ? anchor.left
        : anchor.right - childSize.width;
    var y = position == PopupMenuPosition.under ? anchor.bottom : anchor.top;
    if (y + childSize.height > size.height - 8 &&
        anchor.top - childSize.height >= 8)
      y = anchor.top - childSize.height;
    x = x.clamp(8.0, math.max(8.0, size.width - childSize.width - 8));
    y = y.clamp(8.0, math.max(8.0, size.height - childSize.height - 8));
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_MenuPlacement old) =>
      anchor != old.anchor ||
      viewport != old.viewport ||
      bounds != old.bounds ||
      position != old.position ||
      direction != old.direction;
}

@immutable
class SxxwMenuAction {
  const SxxwMenuAction({
    required this.id,
    required this.label,
    required this.onPressed,
    this.enabled = true,
    this.icon,
  });
  final String id, label;
  final VoidCallback onPressed;
  final bool enabled;
  final IconData? icon;
}

/// Action menu has no selected state; it executes exactly the selected action.
class SxxwActionMenu extends StatelessWidget {
  SxxwActionMenu({
    super.key,
    required List<SxxwMenuAction> actions,
    required this.semanticLabel,
    this.label,
    this.enabled = true,
  }) : actions = List.unmodifiable(actions) {
    if (actions.map((a) => a.id).toSet().length != actions.length)
      throw ArgumentError('Duplicate action id');
  }
  final List<SxxwMenuAction> actions;
  final String semanticLabel;
  final String? label;
  final bool enabled;
  @override
  Widget build(BuildContext context) => SxxwMenu<String>(
    options: [
      for (final a in actions)
        SxxwOption(
          value: a.id,
          label: a.label,
          icon: a.icon,
          enabled: a.enabled,
        ),
    ],
    semanticLabel: semanticLabel,
    label: label,
    enabled: enabled,
    onSelected: (id) =>
        actions.firstWhere((action) => action.id == id).onPressed(),
  );
}

/// A visual header; leading only invokes the supplied host action.
class SxxwAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SxxwAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
    this.bottom,
  });
  final Widget title;
  final Widget? leading;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));
  @override
  Widget build(BuildContext context) => AppBar(
    title: title,
    leading: leading,
    actions: actions,
    bottom: bottom,
    automaticallyImplyLeading: false,
  );
}
