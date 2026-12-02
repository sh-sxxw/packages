import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'motion.dart';

/// Lays out each option once and paints one continuous selection behind it.
/// Geometry is measured during layout, so label/reorder/RTL changes retarget
/// from the last painted rectangle without a post-frame measurement jump.
class ElementSelectionTrack extends MultiChildRenderObjectWidget {
  const ElementSelectionTrack({
    super.key,
    required super.children,
    required this.motion,
    required this.selected,
    required this.expanded,
    required this.direction,
    required this.animate,
    required this.height,
    required this.fill,
    required this.outline,
  });
  final AnimationController motion;
  final int selected;
  final bool expanded, animate;
  final TextDirection direction;
  final double height;
  final Color fill, outline;
  @override
  RenderObject createRenderObject(BuildContext context) => _SelectionRow(motion)
    ..configure(selected, expanded, direction, animate, height, fill, outline);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant _SelectionRow renderObject,
  ) => renderObject.configure(
    selected,
    expanded,
    direction,
    animate,
    height,
    fill,
    outline,
  );
}

class _OptionData extends ContainerBoxParentData<RenderBox> {}

class _SelectionRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _OptionData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _OptionData> {
  _SelectionRow(this.motion);
  final AnimationController motion;
  int selected = -1;
  bool expanded = false, animate = false;
  TextDirection direction = TextDirection.ltr;
  double height = 24;
  Color fill = const Color(0), outline = const Color(0);
  Rect? _from, _target;
  Rect? get _rect {
    if (_target == null) return null;
    final rect = !animate || _from == null
        ? _target!
        : Rect.lerp(_from, _target, elementSpring.transform(motion.value))!;
    return Rect.fromLTWH(
      rect.left,
      rect.top,
      math.max(0, rect.width),
      math.max(0, rect.height),
    );
  }

  void configure(
    int index,
    bool stretch,
    TextDirection textDirection,
    bool enabled,
    double visualHeight,
    Color color,
    Color border,
  ) {
    selected = index;
    expanded = stretch;
    direction = textDirection;
    animate = enabled;
    height = visualHeight;
    fill = color;
    outline = border;
    if (!animate) {
      motion.stop();
      motion.value = 1;
    }
    markNeedsLayout();
    markNeedsPaint();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _OptionData) child.parentData = _OptionData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    motion.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    motion.removeListener(markNeedsPaint);
    motion.stop();
    super.detach();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    var width = 0.0, tallest = 48.0;
    final each = expanded && constraints.hasBoundedWidth && childCount > 0
        ? constraints.maxWidth / childCount
        : null;
    visitChildren((child) {
      final s = (child as RenderBox).getDryLayout(
        BoxConstraints(minWidth: each ?? 48, maxWidth: each ?? double.infinity),
      );
      width += s.width;
      tallest = math.max(tallest, s.height);
    });
    return constraints.constrain(Size(width, tallest));
  }

  @override
  void performLayout() {
    final each = expanded && constraints.hasBoundedWidth && childCount > 0
        ? constraints.maxWidth / childCount
        : null;
    var width = 0.0, tallest = 48.0;
    final children = <RenderBox>[];
    visitChildren((child) {
      final box = child as RenderBox;
      box.layout(
        BoxConstraints(
          minWidth: each ?? 48,
          maxWidth: each ?? double.infinity,
          minHeight: 48,
        ),
        parentUsesSize: true,
      );
      width += box.size.width;
      tallest = math.max(tallest, box.size.height);
      children.add(box);
    });
    size = constraints.constrain(Size(width, tallest));
    var cursor = direction == TextDirection.ltr ? 0.0 : size.width;
    Rect? next;
    for (var index = 0; index < children.length; index++) {
      final child = children[index];
      if (direction == TextDirection.rtl) cursor -= child.size.width;
      (child.parentData! as _OptionData).offset = Offset(
        cursor,
        (size.height - child.size.height) / 2,
      );
      if (index == selected)
        next = Rect.fromLTWH(
          cursor + 2,
          (size.height - height) / 2,
          math.max(0, child.size.width - 4),
          height,
        );
      if (direction == TextDirection.ltr) cursor += child.size.width;
    }
    if (next == null) {
      _from = _target = null;
      motion.stop();
    } else if (_target == null || !animate) {
      _from = _target = next;
      motion.stop();
      motion.value = 1;
    } else if (next != _target) {
      _from = _rect;
      _target = next;
      motion.forward(from: 0);
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final rect = _rect;
    if (rect != null && !rect.isEmpty) {
      final r = RRect.fromRectAndRadius(
        rect.shift(offset),
        const Radius.circular(6),
      );
      context.canvas.drawRRect(r, Paint()..color = fill);
      if (outline.a > 0)
        context.canvas.drawRRect(
          r.deflate(.5),
          Paint()
            ..color = outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
    }
    defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
