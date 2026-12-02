// Adapted with the user's authorization from a_elements at
// 3c256f1dc2d470e3b9d7fe788f2d295528708e25, navigation/tab_bar.dart.
// Upstream notice: Proprietary. All rights reserved. See THIRD_PARTY_NOTICES.md.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'motion.dart';
import 'style.dart';

/// 受控顶部标签栏，统一文字、间距、下划线和主题颜色。
///
/// [isScrollable] 为 true 时按内容宽度水平滚动，为 false 时等宽排列。
/// 宿主持有 [value]，组件只通知 [onChanged]，不保存选中值或创建页面。
/// 空列表收起，未匹配的值不选中任何标签；每个选项的值必须唯一。
class SxxwTabBar<T extends Object> extends StatefulWidget {
  SxxwTabBar({
    super.key,
    required this.value,
    required List<SxxwOption<T>> options,
    this.onChanged,
    this.onReselect,
    this.isScrollable = true,
    this.showDivider = true,
    this.semanticLabel,
  }) : options = validatedOptions(options);

  final T? value;
  final List<SxxwOption<T>> options;

  /// null 时整组禁用。宿主接受新值后应通过 value 重建。
  final ValueChanged<T>? onChanged;

  /// 再次激活当前项时调用，不会同时调用 onChanged。
  final ValueChanged<T>? onReselect;
  final bool isScrollable;
  final bool showDivider;
  final String? semanticLabel;

  static const minHeight = 48.0;
  static const indicatorWidth = 2.0;

  @override
  State<SxxwTabBar<T>> createState() => _SxxwTabBarState<T>();
}

class _SxxwTabBarState<T extends Object> extends State<SxxwTabBar<T>> {
  T? _focusValue;
  bool _focusOwnsReveal = false;

  @override
  void didUpdateWidget(SxxwTabBar<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value ||
        widget.onChanged == null ||
        !widget.options.any(
          (option) => option.value == _focusValue && option.enabled,
        )) {
      _focusOwnsReveal = false;
      _focusValue = null;
    }
  }

  void _focusChanged(T value, bool focused) {
    if (focused) {
      _focusValue = value;
      _focusOwnsReveal = true;
    } else if (_focusValue == value) {
      _focusValue = null;
      _focusOwnsReveal = false;
    }
  }

  bool _canReveal(T value) =>
      _focusOwnsReveal ? value == _focusValue : value == widget.value;

  @override
  Widget build(BuildContext context) {
    final options = widget.options,
        value = widget.value,
        onChanged = widget.onChanged,
        onReselect = widget.onReselect;
    final isScrollable = widget.isScrollable, showDivider = widget.showDivider;
    if (options.isEmpty) return const SizedBox.shrink();

    final colors = context.sxxwColors;
    final reduced = !elementMotionEnabled(context);
    Widget item(SxxwOption<T> option) => _TabItem<T>(
      key: ValueKey(option.value),
      option: option,
      selected: option.value == value,
      enabled: onChanged != null && option.enabled,
      scrollable: isScrollable,
      reduced: reduced,
      canReveal: () => _canReveal(option.value),
      focusChanged: (focused) => _focusChanged(option.value, focused),
      activate: () {
        if (option.value == value) {
          onReselect?.call(option.value);
        } else {
          onChanged?.call(option.value);
        }
      },
    );

    final row = Semantics(
      container: true,
      explicitChildNodes: true,
      role: ui.SemanticsRole.tabBar,
      label: widget.semanticLabel,
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: isScrollable ? MainAxisSize.min : MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final option in options)
              if (isScrollable)
                item(option)
              else
                Expanded(key: ValueKey(option.value), child: item(option)),
          ],
        ),
      ),
    );
    return FocusTraversalGroup(
      child: Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(
            TraversalDirection.left,
          ),
          SingleActivator(LogicalKeyboardKey.arrowRight):
              DirectionalFocusIntent(TraversalDirection.right),
        },
        child: Material(
          type: MaterialType.transparency,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: showDivider
                  ? Border(
                      bottom: BorderSide(
                        color: colors[SxxwColorToken.borderSecondary],
                      ),
                    )
                  : null,
            ),
            child: isScrollable
                ? SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: row,
                  )
                : row,
          ),
        ),
      ),
    );
  }
}

class _TabItem<T extends Object> extends StatefulWidget {
  const _TabItem({
    super.key,
    required this.option,
    required this.selected,
    required this.enabled,
    required this.scrollable,
    required this.reduced,
    required this.canReveal,
    required this.focusChanged,
    required this.activate,
  });

  final SxxwOption<T> option;
  final bool selected, enabled, scrollable, reduced;
  final VoidCallback activate;
  final bool Function() canReveal;
  final ValueChanged<bool> focusChanged;

  @override
  State<_TabItem<T>> createState() => _TabItemState<T>();
}

class _TabItemState<T extends Object> extends State<_TabItem<T>> {
  bool focused = false;
  bool revealScheduled = false;
  bool revealInProgress = false;
  int revealGeneration = 0;
  double? revealTarget;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.selected || focused) _scheduleReveal();
  }

  @override
  void didUpdateWidget(covariant _TabItem<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The same selected value may move after reordering or a count/label update.
    if (widget.selected || focused) _scheduleReveal();
  }

  void _scheduleReveal() {
    if (!widget.scrollable || revealScheduled) return;
    revealScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      revealScheduled = false;
      if (!mounted || (!widget.selected && !focused) || !widget.canReveal())
        return;
      final scrollable = Scrollable.maybeOf(context, axis: Axis.horizontal);
      final target = context.findRenderObject();
      if (scrollable == null || target == null || !target.attached) return;
      final viewport = RenderAbstractViewport.maybeOf(target);
      if (viewport != null) {
        final start = viewport.getOffsetToReveal(target, 0).offset;
        final end = viewport.getOffsetToReveal(target, 1).offset;
        final pixels = scrollable.position.pixels;
        // Preserve the user's scroll position when the selected tab is visible.
        if (!(widget.reduced && revealInProgress) &&
            pixels >= math.min(start, end) - .5 &&
            pixels <= math.max(start, end) + .5) {
          return;
        }
      }
      final targetOffset = viewport
          ?.getOffsetToReveal(target, .5)
          .offset
          .clamp(
            scrollable.position.minScrollExtent,
            scrollable.position.maxScrollExtent,
          );
      if (!widget.reduced &&
          revealInProgress &&
          targetOffset != null &&
          revealTarget != null &&
          (targetOffset - revealTarget!).abs() < .5)
        return;
      revealTarget = targetOffset;
      // Only reveal inside the tab strip, without moving a parent page vertically.
      final generation = ++revealGeneration;
      revealInProgress = !widget.reduced;
      unawaited(
        scrollable.position
            .ensureVisible(
              target,
              alignment: .5,
              duration: widget.reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              curve: Curves.easeOut,
            )
            .whenComplete(() {
              if (mounted && generation == revealGeneration) {
                revealInProgress = false;
              }
            }),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sxxwColors;
    final color = !widget.enabled
        ? colors[SxxwColorToken.contentDisabled]
        : widget.selected
        ? colors[SxxwColorToken.contentPrimary]
        : colors[SxxwColorToken.contentSecondary];
    final duration = widget.reduced
        ? Duration.zero
        : const Duration(milliseconds: 120);
    final Widget label = widget.option.icon == null
        ? Text(widget.option.label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.option.icon),
              const SizedBox(width: 8),
              Flexible(child: Text(widget.option.label)),
            ],
          );
    final tooltip = widget.option.label;
    Widget content = _TabVisuals(
      duration: duration,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: SxxwTabBar.indicatorWidth,
            color: widget.selected
                ? widget.enabled
                      ? colors[SxxwColorToken.brandDefault]
                      : colors[SxxwColorToken.contentDisabled]
                : Colors.transparent,
          ),
        ),
      ),
      foregroundDecoration: BoxDecoration(
        border: focused && widget.enabled
            ? Border.all(color: colors[SxxwColorToken.brandDefault], width: 2)
            : null,
      ),
      textStyle: (Theme.of(context).textTheme.labelLarge ?? const TextStyle())
          .copyWith(color: color),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: IconTheme.merge(
            data: IconThemeData(
              color: color,
              size: context.sxxwFoundations.controlIconSize,
            ),
            child: label,
          ),
        ),
      ),
    );
    content = Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: content,
    );
    return MergeSemantics(
      child: Semantics(
        container: true,
        role: ui.SemanticsRole.tab,
        selected: widget.selected,
        enabled: widget.enabled,
        focusable: widget.enabled,
        focused: widget.enabled ? focused : null,
        inMutuallyExclusiveGroup: true,
        label: widget.option.label,
        excludeSemantics: true,
        onTap: widget.enabled ? widget.activate : null,
        child: InkWell(
          excludeFromSemantics: true,
          canRequestFocus: widget.enabled,
          onTap: widget.enabled ? widget.activate : null,
          onFocusChange: (value) {
            setState(() => focused = value);
            widget.focusChanged(value);
            if (value) _scheduleReveal();
          },
          child: content,
        ),
      ),
    );
  }
}

/// Owns the transitions so reduced motion can finish them without replacing
/// the caller's label subtree.
class _TabVisuals extends ImplicitlyAnimatedWidget {
  const _TabVisuals({
    required super.duration,
    required this.decoration,
    required this.foregroundDecoration,
    required this.textStyle,
    required this.child,
  }) : super(curve: Curves.easeOut);

  final BoxDecoration decoration, foregroundDecoration;
  final TextStyle textStyle;
  final Widget child;

  @override
  AnimatedWidgetBaseState<_TabVisuals> createState() => _TabVisualsState();
}

class _TabVisualsState extends AnimatedWidgetBaseState<_TabVisuals> {
  DecorationTween? _decoration, _foregroundDecoration;
  TextStyleTween? _textStyle;

  @override
  void didUpdateWidget(covariant _TabVisuals oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A duration update alone does not end an already-running implicit tween.
    if (widget.duration == Duration.zero && controller.isAnimating) {
      controller.value = 1;
    }
  }

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _decoration =
        visitor(
              _decoration,
              widget.decoration,
              (dynamic value) => DecorationTween(begin: value as Decoration),
            )
            as DecorationTween?;
    _foregroundDecoration =
        visitor(
              _foregroundDecoration,
              widget.foregroundDecoration,
              (dynamic value) => DecorationTween(begin: value as Decoration),
            )
            as DecorationTween?;
    _textStyle =
        visitor(
              _textStyle,
              widget.textStyle,
              (dynamic value) => TextStyleTween(begin: value as TextStyle),
            )
            as TextStyleTween?;
  }

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(
      minHeight: SxxwTabBar.minHeight,
      minWidth: SxxwTabBar.minHeight,
    ),
    decoration: _decoration?.evaluate(animation),
    foregroundDecoration: _foregroundDecoration?.evaluate(animation),
    child: DefaultTextStyle(
      style: _textStyle!.evaluate(animation),
      textAlign: TextAlign.center,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      child: widget.child,
    ),
  );
}
