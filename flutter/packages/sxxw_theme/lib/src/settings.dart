import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'colors.dart';
import 'foundations.dart';
import 'generated/token_data.dart';

/// Immutable host preferences. Overrides are deltas; removing a key restores
/// inheritance from the shared standard recipe, rather than copying old values.
@immutable
class SxxwThemeSettings {
  SxxwThemeSettings({
    this.mode = ThemeMode.system,
    this.brandColor,
    Map<SxxwColorToken, Color> lightColors = const {},
    Map<SxxwColorToken, Color> darkColors = const {},
    Map<SxxwComponentColorToken, Color> lightComponents = const {},
    Map<SxxwComponentColorToken, Color> darkComponents = const {},
    Map<String, Color> lightSemantic = const {},
    Map<String, Color> darkSemantic = const {},
    Map<String, double> scalars = const {},
  }) : lightColors = Map.unmodifiable(lightColors),
       darkColors = Map.unmodifiable(darkColors),
       lightComponents = Map.unmodifiable(lightComponents),
       darkComponents = Map.unmodifiable(darkComponents),
       lightSemantic = Map.unmodifiable(lightSemantic),
       darkSemantic = Map.unmodifiable(darkSemantic),
       scalars = Map.unmodifiable(scalars) {
    if (brandColor != null) validateSxxwColor(brandColor!, opaque: true);
    for (final map in [
      lightColors,
      darkColors,
      lightComponents,
      darkComponents,
      lightSemantic,
      darkSemantic,
    ]) {
      map.values.forEach(validateSxxwColor);
    }
    for (final key in {...lightSemantic.keys, ...darkSemantic.keys}) {
      if (!SxxwTokenData.lightSemanticColors.containsKey(key)) {
        throw ArgumentError.value(key, 'semantic', 'Unknown semantic role');
      }
    }
    SxxwFoundations.validateOverrides(scalars);
  }

  final ThemeMode mode;
  final Color? brandColor;
  final Map<SxxwColorToken, Color> lightColors, darkColors;
  final Map<SxxwComponentColorToken, Color> lightComponents, darkComponents;
  final Map<String, Color> lightSemantic, darkSemantic;
  final Map<String, double> scalars;

  SxxwThemeSettings copyWith({
    ThemeMode? mode,
    Color? brandColor,
    bool clearBrandColor = false,
    Map<SxxwColorToken, Color>? lightColors,
    Map<SxxwColorToken, Color>? darkColors,
    Map<SxxwComponentColorToken, Color>? lightComponents,
    Map<SxxwComponentColorToken, Color>? darkComponents,
    Map<String, Color>? lightSemantic,
    Map<String, Color>? darkSemantic,
    Map<String, double>? scalars,
  }) => SxxwThemeSettings(
    mode: mode ?? this.mode,
    brandColor: clearBrandColor ? null : brandColor ?? this.brandColor,
    lightColors: lightColors ?? this.lightColors,
    darkColors: darkColors ?? this.darkColors,
    lightComponents: lightComponents ?? this.lightComponents,
    darkComponents: darkComponents ?? this.darkComponents,
    lightSemantic: lightSemantic ?? this.lightSemantic,
    darkSemantic: darkSemantic ?? this.darkSemantic,
    scalars: scalars ?? this.scalars,
  );

  /// Flutter storage schema v1, normalized sRGB [r,g,b,a] doubles. The storage
  /// adapter supplies its own key and encoding; this is not an ARGB byte format.
  Map<String, Object?> toJson() => {
    'version': 1,
    'mode': mode.name,
    'brand': brandColor == null ? null : _encodeColor(brandColor!),
    'lightColors': _encodeEnumMap(lightColors),
    'darkColors': _encodeEnumMap(darkColors),
    'lightComponents': _encodeEnumMap(lightComponents),
    'darkComponents': _encodeEnumMap(darkComponents),
    'lightSemantic': {
      for (final e in lightSemantic.entries) e.key: _encodeColor(e.value),
    },
    'darkSemantic': {
      for (final e in darkSemantic.entries) e.key: _encodeColor(e.value),
    },
    'scalars': {...scalars},
  };

  factory SxxwThemeSettings.fromJson(Map<String, Object?> json) {
    try {
      if (json['version'] is! int || json['version'] != 1) {
        throw const FormatException('Unsupported theme preference version');
      }
      final modeName = json['mode'];
      if (modeName is! String ||
          !ThemeMode.values.any((m) => m.name == modeName)) {
        throw const FormatException('Invalid theme mode');
      }
      final scalarMap = _objectMap(json['scalars']);
      final scalars = <String, double>{};
      for (final entry in scalarMap.entries) {
        if (entry.value is! num) throw const FormatException('Invalid scalar');
        scalars[entry.key] = (entry.value as num).toDouble();
      }
      return SxxwThemeSettings(
        mode: ThemeMode.values.byName(modeName),
        brandColor: json['brand'] == null ? null : _decodeColor(json['brand']),
        lightColors: _decodeEnumMap(json['lightColors'], SxxwColorToken.values),
        darkColors: _decodeEnumMap(json['darkColors'], SxxwColorToken.values),
        lightComponents: _decodeEnumMap(
          json['lightComponents'],
          SxxwComponentColorToken.values,
        ),
        darkComponents: _decodeEnumMap(
          json['darkComponents'],
          SxxwComponentColorToken.values,
        ),
        lightSemantic: _decodeStringMap(json['lightSemantic']),
        darkSemantic: _decodeStringMap(json['darkSemantic']),
        scalars: scalars,
      );
    } on FormatException {
      rethrow;
    } on ArgumentError catch (error) {
      throw FormatException('Invalid theme preferences: ${error.message}');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is SxxwThemeSettings &&
      mode == other.mode &&
      brandColor == other.brandColor &&
      mapEquals(lightColors, other.lightColors) &&
      mapEquals(darkColors, other.darkColors) &&
      mapEquals(lightComponents, other.lightComponents) &&
      mapEquals(darkComponents, other.darkComponents) &&
      mapEquals(lightSemantic, other.lightSemantic) &&
      mapEquals(darkSemantic, other.darkSemantic) &&
      mapEquals(scalars, other.scalars);

  @override
  int get hashCode => Object.hash(
    mode,
    brandColor,
    _mapHash(lightColors),
    _mapHash(darkColors),
    _mapHash(lightComponents),
    _mapHash(darkComponents),
    _mapHash(lightSemantic),
    _mapHash(darkSemantic),
    _mapHash(scalars),
  );
}

int _mapHash(Map<Object?, Object?> values) => Object.hashAllUnordered(
  values.entries.map((e) => Object.hash(e.key, e.value)),
);

List<double> _encodeColor(Color color) => [color.r, color.g, color.b, color.a];
Map<String, Object?> _encodeEnumMap<T extends Enum>(Map<T, Color> map) => {
  for (final e in map.entries) e.key.name: _encodeColor(e.value),
};

Map<String, Object?> _objectMap(Object? value) {
  if (value == null) return {};
  if (value is! Map || value.keys.any((key) => key is! String)) {
    throw const FormatException('Expected a named map');
  }
  return Map<String, Object?>.from(value);
}

Color _decodeColor(Object? value) {
  if (value is! List || value.length != 4 || value.any((v) => v is! num)) {
    throw const FormatException('Expected [r,g,b,a] channels');
  }
  final channels = value.cast<num>().map((v) => v.toDouble()).toList();
  if (channels.any((v) => !v.isFinite || v < 0 || v > 1)) {
    throw const FormatException('sRGB channels must be finite and in 0...1');
  }
  return Color.from(
    red: channels[0],
    green: channels[1],
    blue: channels[2],
    alpha: channels[3],
  );
}

Map<T, Color> _decodeEnumMap<T extends Enum>(Object? value, List<T> keys) => {
  for (final entry in _objectMap(value).entries)
    keys.byName(entry.key): _decodeColor(entry.value),
};

Map<String, Color> _decodeStringMap(Object? value) => {
  for (final entry in _objectMap(value).entries)
    entry.key: _decodeColor(entry.value),
};
