import 'package:flutter/material.dart';

// Finite transitions stop at their current target when the subtree is muted.
bool elementMotionEnabled(BuildContext context) =>
    TickerMode.valuesOf(context).enabled &&
    !MediaQuery.disableAnimationsOf(context);

const elementOut = Cubic(.16, 1, .3, 1);
const elementSpring = Cubic(.34, 1.56, .64, 1);

/// One interpolation for the visual properties owned by a component. Unlike
/// stock implicit widgets, changing only duration to zero also ends the tween.
class ElementVisual extends ImplicitlyAnimatedWidget {
  const ElementVisual({
    super.key,
    required this.child,
    required super.duration,
    super.curve = Curves.fastOutSlowIn,
    this.decoration,
    this.textStyle,
    this.iconColor,
  });
  final Widget child;
  final BoxDecoration? decoration;
  final TextStyle? textStyle;
  final Color? iconColor;
  @override
  AnimatedWidgetBaseState<ElementVisual> createState() => _ElementVisualState();
}

class _ElementVisualState extends AnimatedWidgetBaseState<ElementVisual> {
  DecorationTween? _decoration;
  TextStyleTween? _text;
  ColorTween? _icon;
  @override
  void didUpdateWidget(ElementVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration == Duration.zero) controller.value = 1;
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
    _text =
        visitor(
              _text,
              widget.textStyle,
              (dynamic value) => TextStyleTween(begin: value as TextStyle),
            )
            as TextStyleTween?;
    _icon =
        visitor(
              _icon,
              widget.iconColor,
              (dynamic value) => ColorTween(begin: value as Color),
            )
            as ColorTween?;
  }

  @override
  Widget build(BuildContext context) {
    Widget result = widget.child;
    if (_icon != null)
      result = IconTheme.merge(
        data: IconThemeData(color: _icon!.evaluate(animation)),
        child: result,
      );
    if (_text != null)
      result = DefaultTextStyle.merge(
        style: _text!.evaluate(animation),
        child: result,
      );
    if (_decoration != null)
      result = DecoratedBox(
        decoration: _decoration!.evaluate(animation),
        child: result,
      );
    return result;
  }
}
