#!/usr/bin/env python3
"""Compare canonical values with a_theme's actual public Flutter APIs."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
PROBE = r'''
import 'dart:convert';
import 'dart:io';
import 'package:a_theme/a_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<double> vector(Color c) => [c.r * 255, c.g * 255, c.b * 255, c.a];
void main() {
  test('Export actual reference standard through public APIs', () {
    final output = <String, Object?>{};
    for (final brightness in Brightness.values) {
      final theme = AThemeDefaults.build(brightness);
      final colors = theme.extension<AThemeColors>()!;
      final components = theme.extension<AComponentColors>()!;
      final palette = theme.extension<AColorPalette>()!;
      final typography = AThemeTypography.standard();
      final text = theme.textTheme;
      final roles = <String, TextStyle?>{
        'displayLarge': text.displayLarge, 'displayMedium': text.displayMedium,
        'displaySmall': text.displaySmall, 'headlineLarge': text.headlineLarge,
        'headlineMedium': text.headlineMedium, 'headlineSmall': text.headlineSmall,
        'titleLarge': text.titleLarge, 'titleMedium': text.titleMedium,
        'titleSmall': text.titleSmall, 'bodyLarge': text.bodyLarge,
        'bodyMedium': text.bodyMedium, 'bodySmall': text.bodySmall,
        'labelLarge': text.labelLarge, 'labelMedium': text.labelMedium,
        'labelSmall': text.labelSmall,
      };
      final scalars = <String, num>{
        for (final size in AThemeTextSize.standardValues) 'font.size.${size.name}': size.pixels,
        'font.weight.body': (typography.bodyWeight.index + 1) * 100,
        'font.weight.heading': (typography.headingWeight.index + 1) * 100,
        for (final h in AThemeLineHeight.values) 'font.lineHeight.${h.name}': h.multiplier,
        for (final entry in roles.entries) ...{
          'typography.${entry.key}.size': entry.value!.fontSize!,
          'typography.${entry.key}.weight': (entry.value!.fontWeight!.index + 1) * 100,
          'typography.${entry.key}.lineHeight': entry.value!.height!,
        },
        for (final s in AThemeSpacingToken.standardValues) 'spacing.${s.name}': s.pixels,
        for (final entry in theme.extension<AThemeSpacing>()!.values.entries) 'spacing.${entry.key.name}': entry.value,
        for (final r in AThemeRadiusToken.values) 'radius.${r.name}': r.pixels,
        for (final entry in theme.extension<AThemeRadii>()!.values.entries) 'radius.${entry.key.name}': entry.value,
        for (final b in AThemeBreakpoint.values) 'breakpoint.${b.name}': b.pixels,
        for (final z in AThemeLayer.values) 'layer.${z.name}': z.value,
        'motion.duration.quick': AThemeMotion.quick.inMilliseconds,
        'motion.duration.base': AThemeMotion.base.inMilliseconds,
        'motion.duration.emphasis': AThemeMotion.emphasis.inMilliseconds,
        'motion.duration.number': AThemeMotion.number.inMilliseconds,
        'motion.duration.stagger': AThemeMotion.stagger.inMilliseconds,
        for (final entry in <String, Cubic>{
          'easeOut': AThemeMotion.easeOut, 'easeIn': AThemeMotion.easeIn,
          'easeStandard': AThemeMotion.easeStandard, 'easeSpring': AThemeMotion.easeSpring,
        }.entries) ...{
          'motion.curve.${entry.key}.x1': entry.value.a,
          'motion.curve.${entry.key}.y1': entry.value.b,
          'motion.curve.${entry.key}.x2': entry.value.c,
          'motion.curve.${entry.key}.y2': entry.value.d,
        },
        'control.height': theme.extension<AThemeTokens>()!.controlHeight,
        'control.iconSize': theme.extension<AThemeTokens>()!.controlIconSize,
      };
      output[brightness.name] = {
        'colors': {for (final t in AThemeColorToken.values) t.name: vector(colors[t])},
        'cssNames': {for (final t in AThemeColorToken.values) t.name: t.cssName},
        'components': {for (final t in AComponentColor.values) t.name: vector(components[t]!)},
        'semantics': {for (final entry in palette.entries.entries) if (!entry.key.startsWith('trade.')) entry.key: vector(entry.value)},
        'scalars': scalars,
      };
    }
    File('reference-standard.json').writeAsStringSync(jsonEncode(output));
  });
}
'''


def resolve(manifest, expression, mode):
    if expression.startswith('#'):
        h = expression[1:]
        return [int(h[i:i + 2], 16) for i in (0, 2, 4)] + [int(h[6:8], 16) / 255 if len(h) == 8 else 1]
    key, _, alpha = expression.partition('@')
    value = list(manifest['colors'][key][mode])
    if alpha:
        value[3] = float(alpha)
    return value


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--reference', type=Path, required=True, help='Path to a_theme (read only)')
    parser.add_argument('--flutter', default=shutil.which('flutter'))
    parser.add_argument('--offline', action='store_true')
    args = parser.parse_args()
    reference = args.reference.resolve()
    if not args.flutter or not (reference / 'pubspec.yaml').is_file():
        parser.error('Flutter and a valid a_theme directory are required')
    raw = (ROOT / 'design/tokens/theme.json').read_bytes()
    manifest = json.loads(raw)
    scratch = ROOT / '.planning'
    scratch.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='reference-audit-', dir=scratch) as temp:
        temp = Path(temp)
        (temp / 'test').mkdir()
        (temp / 'pubspec.yaml').write_text(
            'name: sxxw_reference_audit\npublish_to: none\nenvironment:\n  sdk: ">=3.11.0 <4.0.0"\n'
            'dependencies:\n  flutter:\n    sdk: flutter\n  a_theme:\n    path: ' + json.dumps(str(reference)) + '\n'
            'dev_dependencies:\n  flutter_test:\n    sdk: flutter\n')
        (temp / 'test/reference_test.dart').write_text(PROBE)
        subprocess.run([args.flutter, 'pub', 'get'] + (['--offline'] if args.offline else []), cwd=temp, check=True)
        subprocess.run([args.flutter, 'test', '--no-pub', 'test/reference_test.dart'], cwd=temp, check=True)
        actual = json.loads((temp / 'reference-standard.json').read_text())
    vectors, scalars = 0, 0
    for mode in ('light', 'dark'):
        for group, source in [('colors', 'colors'), ('componentColors', 'components'), ('semanticColors', 'semantics')]:
            if set(manifest[group]) != set(actual[mode][source]):
                raise ValueError(f'Reference keys differ in {group}/{mode}')
            for key, entry in manifest[group].items():
                expected = entry[mode] if group == 'colors' else resolve(manifest, entry[mode], mode)
                if any(abs(a - b) > 1e-8 for a, b in zip(expected, actual[mode][source][key])):
                    raise ValueError(f'Reference color differs: {group}/{mode}/{key}')
                vectors += 1
        if {key: value['css'] for key, value in manifest['colors'].items()} != actual[mode]['cssNames']:
            raise ValueError('CSS names differ')
        if manifest['scalars'] != actual[mode]['scalars']:
            difference = {key for key in set(manifest['scalars']) | set(actual[mode]['scalars'])
                          if manifest['scalars'].get(key) != actual[mode]['scalars'].get(key)}
            raise ValueError(f'Scalar mismatch: {sorted(difference)}')
        scalars += len(manifest['scalars'])
    print(f'PASS: live reference APIs match {vectors} color vectors, {scalars} scalar values and all CSS names')
    print(f'Canonical SHA256: {hashlib.sha256(raw).hexdigest()}')


if __name__ == '__main__':
    main()
