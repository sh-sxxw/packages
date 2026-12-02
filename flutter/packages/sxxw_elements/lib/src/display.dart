import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'style.dart';

class SxxwCard extends StatelessWidget {
  const SxxwCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.border,
    this.borderRadius,
    this.clipBehavior = Clip.none,
  });
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final BorderSide? border;
  final BorderRadiusGeometry? borderRadius;
  final Clip clipBehavior;
  @override
  Widget build(BuildContext context) => Material(
    color: color ?? context.sxxwSemantic['container.primary2'],
    shape: RoundedRectangleBorder(
      borderRadius:
          borderRadius ??
          BorderRadius.circular(
            context.sxxwFoundations.componentRadius(SxxwComponentRadius.card),
          ),
      side: border ?? BorderSide.none,
    ),
    clipBehavior: clipBehavior,
    child: Padding(
      padding:
          padding ??
          EdgeInsets.all(context.sxxwFoundations.space(SxxwSpace.base)),
      child: child,
    ),
  );
}

class SxxwBadge extends StatelessWidget {
  const SxxwBadge({
    super.key,
    required this.label,
    this.tone = SxxwStatusTone.info,
    this.icon,
  });
  final String label;
  final SxxwStatusTone tone;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final c = context.sxxwColors;
    final (foreground, background) = switch (tone) {
      SxxwStatusTone.info => (
        c[SxxwColorToken.brandDefault],
        c[SxxwColorToken.brandDefaultOpacity],
      ),
      SxxwStatusTone.success => (
        c[SxxwColorToken.upPositive],
        c[SxxwColorToken.upPositiveOpacity],
      ),
      SxxwStatusTone.warning => (
        Theme.of(context).brightness == Brightness.light
            ? c[SxxwColorToken.warningDefaultHover]
            : c[SxxwColorToken.warningDefault],
        c[SxxwColorToken.warningDefaultOpacity],
      ),
      SxxwStatusTone.error => (
        c[SxxwColorToken.downNegative],
        c[SxxwColorToken.downNegativeOpacity],
      ),
    };
    final f = context.sxxwFoundations;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(
          f.componentRadius(SxxwComponentRadius.badge),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: f.spacing(SxxwSpacingToken.s8),
          vertical: f.spacing(SxxwSpacingToken.s4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              ExcludeSemantics(child: Icon(icon, size: 14, color: foreground)),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SxxwDivider extends StatelessWidget {
  const SxxwDivider({
    super.key,
    this.axis = Axis.horizontal,
    this.thickness = 1,
    this.indent = 0,
    this.endIndent = 0,
    this.color,
  });
  final Axis axis;
  final double thickness, indent, endIndent;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    if (![thickness, indent, endIndent].every((v) => v.isFinite && v >= 0)) {
      throw ArgumentError('Divider dimensions must be finite and non-negative');
    }
    final line = color ?? context.sxxwColors[SxxwColorToken.borderPrimary];
    return ExcludeSemantics(
      child: axis == Axis.horizontal
          ? Divider(
              thickness: thickness,
              indent: indent,
              endIndent: endIndent,
              color: line,
            )
          : VerticalDivider(
              thickness: thickness,
              indent: indent,
              endIndent: endIndent,
              color: line,
            ),
    );
  }
}

/// A local pointer barrier; presentation, focus and dismissal remain host owned.
class SxxwOverlay extends StatelessWidget {
  const SxxwOverlay({
    super.key,
    this.blur = false,
    this.onBackgroundTap,
    this.backgroundLabel,
  });
  final bool blur;
  final VoidCallback? onBackgroundTap;
  final String? backgroundLabel;
  @override
  Widget build(BuildContext context) {
    if (onBackgroundTap != null &&
        (backgroundLabel == null || backgroundLabel!.trim().isEmpty)) {
      throw ArgumentError('An actionable overlay requires backgroundLabel');
    }
    Widget paint = ColoredBox(color: context.sxxwSemantic['scrim.scrim']);
    if (blur)
      paint = ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: paint,
        ),
      );
    return Semantics(
      label: backgroundLabel,
      button: onBackgroundTap != null,
      onTap: onBackgroundTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onBackgroundTap,
        excludeFromSemantics: true,
        child: SizedBox.expand(child: paint),
      ),
    );
  }
}

@immutable
class SxxwLayerChild {
  const SxxwLayerChild({required this.layer, required this.child});
  final SxxwLayer layer;
  final Widget child;
}

/// Stable order within equal local layers. Does not reorder Navigator/windows.
class SxxwLayerStack extends StatelessWidget {
  const SxxwLayerStack({
    super.key,
    required this.children,
    this.fit = StackFit.loose,
    this.alignment = AlignmentDirectional.topStart,
  });
  final List<SxxwLayerChild> children;
  final StackFit fit;
  final AlignmentGeometry alignment;
  @override
  Widget build(BuildContext context) {
    final f = context.sxxwFoundations;
    final indexed = children.indexed.toList()
      ..sort((a, b) {
        final result = f.layer(a.$2.layer).compareTo(f.layer(b.$2.layer));
        return result == 0 ? a.$1.compareTo(b.$1) : result;
      });
    return Stack(
      fit: fit,
      alignment: alignment,
      children: indexed.map((i) => i.$2.child).toList(),
    );
  }
}
