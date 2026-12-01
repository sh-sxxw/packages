import 'dart:ui' show ColorSpace;

import 'package:flutter/material.dart';

import 'generated/token_data.dart';

/// A complete, immutable set of the 66 shared basic color tokens.
@immutable
class SxxwColors extends ThemeExtension<SxxwColors> {
  SxxwColors(Map<SxxwColorToken, Color> values)
    : values = Map.unmodifiable(values) {
    if (values.length != SxxwColorToken.values.length ||
        SxxwColorToken.values.any((key) => !values.containsKey(key))) {
      throw ArgumentError('A complete basic color token set is required');
    }
    values.values.forEach(validateSxxwColor);
  }

  factory SxxwColors.standard(
    Brightness brightness, {
    Color? brand,
    Map<SxxwColorToken, Color> overrides = const {},
  }) {
    final data = brightness == Brightness.dark
        ? SxxwTokenData.darkColors
        : SxxwTokenData.lightColors;
    final colors = <SxxwColorToken, Color>{
      for (final token in SxxwColorToken.values)
        token: _rgba(data[token.name]!),
    };
    if (brand != null) {
      validateSxxwColor(brand, opaque: true);
      colors[SxxwColorToken.brandDefault] = brand;
    }
    colors.addAll(overrides);
    final derived = brightness == Brightness.dark
        ? SxxwTokenData.darkDerivedColors
        : SxxwTokenData.lightDerivedColors;
    for (final entry in derived.entries) {
      final token = SxxwColorToken.values.byName(entry.key);
      if (!overrides.containsKey(token)) {
        colors[token] = SxxwColors(colors).resolve(entry.value);
      }
    }
    return SxxwColors(colors);
  }

  final Map<SxxwColorToken, Color> values;
  Color operator [](SxxwColorToken token) => values[token]!;

  Color named(String name) {
    final token = SxxwColorToken.values.where((key) => key.name == name);
    if (token.isEmpty) throw ArgumentError.value(name, 'name', 'Unknown token');
    return this[token.first];
  }

  /// References a token, #RRGGBB/#RRGGBBAA, or token@alpha. Alpha replaces alpha.
  Color resolve(String expression) {
    if (expression.startsWith('#')) {
      final hex = expression.substring(1);
      if (!RegExp(r'^(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$').hasMatch(hex)) {
        throw FormatException('Invalid token color expression', expression);
      }
      final rgb = int.parse(hex.substring(0, 6), radix: 16);
      final alpha = hex.length == 8
          ? int.parse(hex.substring(6), radix: 16) / 255
          : 1.0;
      return Color.from(
        alpha: alpha,
        red: ((rgb >> 16) & 255) / 255,
        green: ((rgb >> 8) & 255) / 255,
        blue: (rgb & 255) / 255,
      );
    }
    final parts = expression.split('@');
    if (parts.length == 1) return named(expression);
    if (parts.length != 2) {
      throw FormatException('Invalid token expression', expression);
    }
    final alpha = double.tryParse(parts[1]);
    if (alpha == null || !alpha.isFinite || alpha < 0 || alpha > 1) {
      throw FormatException('Invalid token alpha', expression);
    }
    return named(parts.first).withValues(alpha: alpha);
  }

  @override
  SxxwColors copyWith({Map<SxxwColorToken, Color>? values}) =>
      SxxwColors({...this.values, ...?values});

  @override
  SxxwColors lerp(covariant SxxwColors? other, double t) => other == null
      ? this
      : SxxwColors({
          for (final key in SxxwColorToken.values)
            key: Color.lerp(this[key], other[key], t)!,
        });

  static SxxwColors of(BuildContext context) =>
      Theme.of(context).extension<SxxwColors>() ??
      SxxwColors.standard(Theme.of(context).brightness);
}

/// All shared component-role colors, independently overridable by the host.
@immutable
class SxxwComponentColors extends ThemeExtension<SxxwComponentColors> {
  SxxwComponentColors(Map<SxxwComponentColorToken, Color> values)
    : values = Map.unmodifiable(values) {
    if (values.length != SxxwComponentColorToken.values.length ||
        SxxwComponentColorToken.values.any((key) => !values.containsKey(key))) {
      throw ArgumentError('A complete component color set is required');
    }
    values.values.forEach(validateSxxwColor);
  }

  factory SxxwComponentColors.resolve(
    Brightness brightness,
    SxxwColors colors,
  ) {
    final expressions = brightness == Brightness.dark
        ? SxxwTokenData.darkComponentColors
        : SxxwTokenData.lightComponentColors;
    return SxxwComponentColors({
      for (final key in SxxwComponentColorToken.values)
        key: colors.resolve(expressions[key.name]!),
    });
  }

  final Map<SxxwComponentColorToken, Color> values;
  Color operator [](SxxwComponentColorToken token) => values[token]!;

  @override
  SxxwComponentColors copyWith({Map<SxxwComponentColorToken, Color>? values}) =>
      SxxwComponentColors({...this.values, ...?values});

  @override
  SxxwComponentColors lerp(covariant SxxwComponentColors? other, double t) =>
      other == null
      ? this
      : SxxwComponentColors({
          for (final key in SxxwComponentColorToken.values)
            key: Color.lerp(this[key], other[key], t)!,
        });

  static SxxwComponentColors of(BuildContext context) =>
      Theme.of(context).extension<SxxwComponentColors>() ??
      SxxwComponentColors.resolve(
        Theme.of(context).brightness,
        SxxwColors.of(context),
      );
}

/// The 27 shared semantic names. Additional business roles belong to the host.
@immutable
class SxxwSemanticColors extends ThemeExtension<SxxwSemanticColors> {
  SxxwSemanticColors(Map<String, Color> values)
    : values = Map.unmodifiable(values) {
    final required = SxxwTokenData.lightSemanticColors.keys.toSet();
    if (values.length != required.length ||
        !values.keys.toSet().containsAll(required)) {
      throw ArgumentError('A complete semantic color set is required');
    }
    values.values.forEach(validateSxxwColor);
  }

  factory SxxwSemanticColors.resolve(Brightness brightness, SxxwColors colors) {
    final expressions = brightness == Brightness.dark
        ? SxxwTokenData.darkSemanticColors
        : SxxwTokenData.lightSemanticColors;
    return SxxwSemanticColors({
      for (final entry in expressions.entries)
        entry.key: colors.resolve(entry.value),
    });
  }

  final Map<String, Color> values;
  Color operator [](String key) {
    final value = values[key];
    if (value == null)
      throw ArgumentError.value(key, 'key', 'Unknown semantic role');
    return value;
  }

  @override
  SxxwSemanticColors copyWith({Map<String, Color>? values}) =>
      SxxwSemanticColors({...this.values, ...?values});

  @override
  SxxwSemanticColors lerp(covariant SxxwSemanticColors? other, double t) =>
      other == null
      ? this
      : SxxwSemanticColors({
          for (final key in values.keys)
            key: Color.lerp(this[key], other[key], t)!,
        });

  static SxxwSemanticColors of(BuildContext context) =>
      Theme.of(context).extension<SxxwSemanticColors>() ??
      SxxwSemanticColors.resolve(
        Theme.of(context).brightness,
        SxxwColors.of(context),
      );
}

Color _rgba(List<double> components) => Color.from(
  red: components[0] / 255,
  green: components[1] / 255,
  blue: components[2] / 255,
  alpha: components[3],
);

/// Shared validation for host colors, including JSON round trips.
void validateSxxwColor(Color color, {bool opaque = false}) {
  if (color.colorSpace != ColorSpace.sRGB ||
      [
        color.a,
        color.r,
        color.g,
        color.b,
      ].any((c) => !c.isFinite || c < 0 || c > 1) ||
      (opaque && color.a != 1)) {
    throw ArgumentError.value(
      color,
      'color',
      'Expected ${opaque ? 'opaque ' : ''}sRGB channels in 0...1',
    );
  }
}
