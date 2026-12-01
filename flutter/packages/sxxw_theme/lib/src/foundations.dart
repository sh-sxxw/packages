import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'generated/token_data.dart';

enum SxxwTextSize { s12, s14, s16, s18, s20, s24, s28, s32, s40 }

enum SxxwTextRole {
  displayLarge,
  displayMedium,
  displaySmall,
  headlineLarge,
  headlineMedium,
  headlineSmall,
  titleLarge,
  titleMedium,
  titleSmall,
  bodyLarge,
  bodyMedium,
  bodySmall,
  labelLarge,
  labelMedium,
  labelSmall,
}

enum SxxwSpacingToken {
  s2,
  s4,
  s6,
  s8,
  s10,
  s12,
  s14,
  s16,
  s18,
  s20,
  s24,
  s32,
  s40,
  s48,
  s64,
}

enum SxxwSpace { base, pageHorizontal, pageVertical, sectionGap, itemGap }

enum SxxwRadiusToken { r4, r6, r8, r10, r12, r16, r20, r24, full, circle }

enum SxxwComponentRadius {
  button,
  input,
  card,
  badge,
  menu,
  dialog,
  sheet,
  checkbox,
  iconButton,
}

enum SxxwBreakpoint { mobile, tablet, desktop, wide }

enum SxxwLayer {
  base,
  widgetActive,
  dropdown,
  sticky,
  drawer,
  overlay,
  modal,
  popover,
  toast,
  max,
}

enum SxxwMotionDuration { quick, base, emphasis, number, stagger }

enum SxxwMotionCurve { easeOut, easeIn, easeStandard, easeSpring }

enum SxxwLineHeight { tight, relaxed }

/// All numerical design values use logical pixels, font ratios or milliseconds.
/// Host overrides remain distinct from the complete, interpolatable values.
@immutable
class SxxwFoundations extends ThemeExtension<SxxwFoundations> {
  factory SxxwFoundations({Map<String, double> overrides = const {}}) {
    validateOverrides(overrides);
    final values = {...SxxwTokenData.scalars, ...overrides};
    for (final role in SxxwTextRole.values) {
      final prefix = 'typography.${role.name}';
      final sizeKey = '$prefix.size';
      final baseSize = SxxwTokenData.scalars[sizeKey]!;
      if (!overrides.containsKey(sizeKey)) {
        values[sizeKey] = values['font.size.s${baseSize.toInt()}']!;
      }
      final weightKey = '$prefix.weight';
      if (!overrides.containsKey(weightKey)) {
        final isBody =
            role.name.startsWith('body') || role.name.startsWith('label');
        values[weightKey] =
            values['font.weight.${isBody ? 'body' : 'heading'}']!;
      }
      if (!overrides.containsKey('$prefix.lineHeight')) {
        values['$prefix.lineHeight'] = values['font.lineHeight.tight']!;
      }
    }
    return SxxwFoundations._(values, overrides);
  }

  SxxwFoundations._(Map<String, double> values, Map<String, double> overrides)
    : values = Map.unmodifiable(values),
      overrides = Map.unmodifiable(overrides);

  final Map<String, double> values;
  final Map<String, double> overrides;

  static void validateOverrides(Map<String, double> overrides) {
    for (final entry in overrides.entries) {
      final key = entry.key;
      final value = entry.value;
      if (!SxxwTokenData.scalars.containsKey(key)) {
        throw ArgumentError.value(key, 'key', 'Unknown foundation token');
      }
      final curveY =
          key.startsWith('motion.curve.') &&
          (key.endsWith('.y1') || key.endsWith('.y2'));
      final curveX =
          key.startsWith('motion.curve.') &&
          (key.endsWith('.x1') || key.endsWith('.x2'));
      if (!value.isFinite ||
          (!curveY && value < 0) ||
          ((key.startsWith('font.') ||
                  key.startsWith('typography.') ||
                  key.startsWith('control.') ||
                  key.startsWith('breakpoint.')) &&
              value == 0) ||
          (curveX && value > 1)) {
        throw ArgumentError.value(value, key, 'Expected a valid finite scalar');
      }
      if (key.endsWith('weight') || key.startsWith('font.weight.')) {
        if (value < 100 || value > 900) {
          throw ArgumentError.value(
            value,
            key,
            'Font weight must be 100...900',
          );
        }
      }
      if (key == 'radius.circle' && value > .5) {
        throw ArgumentError.value(value, key, 'Circle ratio cannot exceed 0.5');
      }
    }
    final merged = {...SxxwTokenData.scalars, ...overrides};
    if (!(merged['breakpoint.mobile']! < merged['breakpoint.tablet']! &&
        merged['breakpoint.tablet']! < merged['breakpoint.desktop']!)) {
      throw ArgumentError('Breakpoints must increase strictly');
    }
  }

  double operator [](String key) {
    final value = values[key];
    if (value == null)
      throw ArgumentError.value(key, 'key', 'Unknown foundation');
    return value;
  }

  double fontSize(SxxwTextSize token) => this['font.size.${token.name}'];
  double spacing(SxxwSpacingToken token) => this['spacing.${token.name}'];
  double space(SxxwSpace token) => this['spacing.${token.name}'];
  double componentRadius(SxxwComponentRadius token) =>
      this['radius.${token.name}'];
  double lineHeight(SxxwLineHeight token) =>
      this['font.lineHeight.${token.name}'];
  double get controlHeight => this['control.height'];
  double get controlIconSize => this['control.iconSize'];
  double layer(SxxwLayer token) => this['layer.${token.name}'];

  double radius(SxxwRadiusToken token, {double? side}) {
    final value = this['radius.${token.name}'];
    if (token != SxxwRadiusToken.circle) return value;
    if (side == null || !side.isFinite || side < 0) {
      throw ArgumentError('Circle radius requires a finite non-negative side');
    }
    return side * value;
  }

  SxxwBreakpoint classify(double width) {
    if (!width.isFinite || width < 0) throw ArgumentError.value(width, 'width');
    for (final token in [
      SxxwBreakpoint.mobile,
      SxxwBreakpoint.tablet,
      SxxwBreakpoint.desktop,
    ]) {
      if (width <= this['breakpoint.${token.name}']) return token;
    }
    return SxxwBreakpoint.wide;
  }

  Duration duration(SxxwMotionDuration token) =>
      Duration(milliseconds: this['motion.duration.${token.name}'].round());

  Cubic curve(SxxwMotionCurve token) {
    final prefix = 'motion.curve.${token.name}';
    return Cubic(
      this['$prefix.x1'],
      this['$prefix.y1'],
      this['$prefix.x2'],
      this['$prefix.y2'],
    );
  }

  TextStyle textStyle(SxxwTextRole role, {TextStyle? base}) {
    final prefix = 'typography.${role.name}';
    return (base ?? const TextStyle()).copyWith(
      fontSize: this['$prefix.size'],
      fontWeight: FontWeight
          .values[(this['$prefix.weight'] / 100 - 1).round().clamp(0, 8)],
      height: this['$prefix.lineHeight'],
    );
  }

  SxxwFoundations withValue(String key, double? value) {
    final next = {...overrides};
    if (value == null) {
      next.remove(key);
    } else {
      next[key] = value;
    }
    if (!SxxwTokenData.scalars.containsKey(key))
      throw ArgumentError.value(key, 'key');
    return SxxwFoundations(overrides: next);
  }

  @override
  SxxwFoundations copyWith({Map<String, double>? overrides}) =>
      overrides == null
      ? SxxwFoundations._(values, this.overrides)
      : SxxwFoundations(overrides: overrides);

  @override
  SxxwFoundations lerp(covariant SxxwFoundations? other, double t) =>
      other == null
      ? this
      : SxxwFoundations._({
          for (final key in values.keys)
            key: lerpDouble(this[key], other[key], t)!,
        }, t < .5 ? overrides : other.overrides);

  static SxxwFoundations of(BuildContext context) =>
      Theme.of(context).extension<SxxwFoundations>() ?? SxxwFoundations();
}
