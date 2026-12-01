import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

void main() {
  test(
    'standard themes retain shared surfaces, alpha and Material typography',
    () {
      final light = SxxwTheme.lightTheme;
      final dark = SxxwTheme.darkTheme;
      expect(light.scaffoldBackgroundColor, const Color(0xfff4f5f8));
      expect(dark.scaffoldBackgroundColor, const Color(0xff08080b));
      expect(light.colorScheme.surface, const Color(0xffffffff));
      expect(dark.colorScheme.surface, const Color(0xff0a0a0e));
      expect(light.extension<SxxwColors>()!.values.length, 66);
      expect(light.extension<SxxwComponentColors>()!.values.length, 112);
      expect(light.extension<SxxwSemanticColors>()!.values.length, 27);
      expect(light.extension<SxxwFoundations>()!.values.length, 133);
      expect(light.colorScheme.primaryContainer.a, closeTo(.18, 1e-12));
      expect(dark.colorScheme.primaryContainer.a, closeTo(.14, 1e-12));
      expect(light.textTheme.displayMedium!.fontSize, 32);
      expect(light.textTheme.labelSmall!.fontSize, 12);
      expect(light.textTheme.bodyLarge!.fontWeight, FontWeight.w400);
      expect(light.textTheme.titleSmall!.fontWeight, FontWeight.w500);
      expect(light.colorScheme.brightness, light.brightness);
      expect(dark.colorScheme.brightness, dark.brightness);
      expect(light.textTheme.bodyMedium!.height, 1);
    },
  );

  test(
    'brand and token deltas recompute derived alpha; explicit deltas win',
    () {
      final settings = SxxwThemeSettings(
        brandColor: const Color(0xff7755dd),
        lightColors: {SxxwColorToken.brandDefault: const Color(0xff229955)},
        darkColors: {
          SxxwColorToken.brandDefaultOpacity: const Color.from(
            alpha: .23,
            red: 1,
            green: 0,
            blue: 0,
          ),
        },
        lightComponents: {
          SxxwComponentColorToken.inputFill: const Color(0xffeeeeaa),
        },
      );
      final light = SxxwTheme.build(Brightness.light, settings: settings);
      final c = light.extension<SxxwColors>()!;
      final cc = light.extension<SxxwComponentColors>()!;
      expect(c[SxxwColorToken.brandDefault], const Color(0xff229955));
      expect(
        c[SxxwColorToken.brandDefaultOpacity].g,
        c[SxxwColorToken.brandDefault].g,
      );
      expect(c[SxxwColorToken.brandDefaultOpacity].a, closeTo(.18, 1e-12));
      expect(c[SxxwColorToken.brandRangeOpacity].a, closeTo(.14, 1e-12));
      expect(
        cc[SxxwComponentColorToken.datePickerEndpoint],
        c[SxxwColorToken.brandDefault],
      );
      expect(light.inputDecorationTheme.fillColor, const Color(0xffeeeeaa));
      expect(
        SxxwTheme.build(
          Brightness.dark,
          settings: settings,
        ).colorScheme.primaryContainer.a,
        closeTo(.23, 1e-12),
      );
      expect(
        c[SxxwColorToken.brandDefaultDim],
        SxxwColors.standard(Brightness.light)[SxxwColorToken.brandDefaultDim],
      );
      expect(c.resolve('#12345680').a, closeTo(128 / 255, 1e-12));
      expect(c.resolve('brandDefault@0.125').a, .125);
      expect(() => c.resolve('brandDefault@1.1'), throwsFormatException);
    },
  );

  test(
    'every extension interpolates every field and copies immutable data',
    () {
      final light = SxxwTheme.lightTheme;
      final dark = SxxwTheme.darkTheme;
      final a = light.extension<SxxwColors>()!,
          b = dark.extension<SxxwColors>()!;
      final mixed = a.lerp(b, .25);
      for (final key in SxxwColorToken.values) {
        expect(mixed[key], Color.lerp(a[key], b[key], .25));
      }
      final ca = light.extension<SxxwComponentColors>()!,
          cb = dark.extension<SxxwComponentColors>()!;
      for (final key in SxxwComponentColorToken.values) {
        expect(ca.lerp(cb, .25)[key], Color.lerp(ca[key], cb[key], .25));
      }
      final sa = light.extension<SxxwSemanticColors>()!,
          sb = dark.extension<SxxwSemanticColors>()!;
      for (final key in sa.values.keys) {
        expect(sa.lerp(sb, .25)[key], Color.lerp(sa[key], sb[key], .25));
      }
      final f1 = SxxwFoundations();
      final f2 = f1
          .withValue('spacing.base', 24)
          .withValue('font.size.s14', 18);
      final fm = f1.lerp(f2, .5);
      expect(fm['spacing.base'], 20);
      expect(fm['typography.bodyMedium.size'], 16);
      expect(fm.copyWith().values, fm.values);
      expect(() => a.values.clear(), throwsUnsupportedError);
      expect(() => ca.values.clear(), throwsUnsupportedError);
      expect(() => f1.values.clear(), throwsUnsupportedError);
    },
  );

  test(
    'foundations expose inclusive breakpoints, proportional circle and valid curves',
    () {
      final f = SxxwFoundations();
      expect(f.classify(768), SxxwBreakpoint.mobile);
      expect(f.classify(768.01), SxxwBreakpoint.tablet);
      expect(f.classify(1024), SxxwBreakpoint.tablet);
      expect(f.classify(1280), SxxwBreakpoint.desktop);
      expect(f.classify(1280.1), SxxwBreakpoint.wide);
      expect(f.radius(SxxwRadiusToken.circle, side: 32), 16);
      expect(() => f.radius(SxxwRadiusToken.circle), throwsArgumentError);
      expect(
        f.duration(SxxwMotionDuration.emphasis),
        const Duration(milliseconds: 220),
      );
      expect(
        f.withValue(
          'motion.curve.easeSpring.y1',
          -.6,
        )['motion.curve.easeSpring.y1'],
        -.6,
      );
      for (final invalid in <String, double>{
        'motion.curve.easeSpring.x1': -.1,
        'motion.curve.easeSpring.x2': 1.1,
        'control.height': 0,
        'font.size.s14': double.nan,
        'radius.circle': .6,
        'font.weight.body': 99,
        'spacing.base': -1,
        'breakpoint.mobile': 1024,
      }.entries) {
        expect(
          () => f.withValue(invalid.key, invalid.value),
          throwsArgumentError,
          reason: invalid.key,
        );
      }
      final font = f
          .withValue('font.size.s14', 19)
          .withValue('font.weight.body', 650);
      expect(font.textStyle(SxxwTextRole.bodyMedium).fontSize, 19);
      expect(
        font.textStyle(SxxwTextRole.bodyMedium).fontWeight,
        FontWeight.w700,
      );
      expect(
        font
            .withValue('font.size.s14', null)
            .textStyle(SxxwTextRole.bodyMedium)
            .fontSize,
        14,
      );
    },
  );

  test(
    'storage preserves floating alpha and rejects malformed preferences',
    () {
      final source = SxxwThemeSettings(
        mode: ThemeMode.dark,
        brandColor: const Color(0xff8855bb),
        lightColors: {
          SxxwColorToken.overlayHover: const Color.from(
            alpha: .123456789,
            red: .11,
            green: .22,
            blue: .33,
          ),
        },
        scalars: {'motion.curve.easeSpring.y1': -.5},
      );
      final restored = SxxwThemeSettings.fromJson(
        Map<String, Object?>.from(
          jsonDecode(jsonEncode(source.toJson())) as Map,
        ),
      );
      expect(restored, source);
      expect(restored.lightColors[SxxwColorToken.overlayHover]!.a, .123456789);
      for (final bad in <Map<String, Object?>>[
        {'version': 2, 'mode': 'system'},
        {'version': 1, 'mode': 'automatic'},
        {
          'version': 1,
          'mode': 'light',
          'brand': [0, 0, 1, .5],
        },
        {
          'version': 1,
          'mode': 'light',
          'lightColors': {
            'missing': [0, 0, 1, 1],
          },
        },
        {
          'version': 1,
          'mode': 'light',
          'lightSemantic': {
            'trade.long': [0, 1, 0, 1],
          },
        },
      ]) {
        expect(() => SxxwThemeSettings.fromJson(bad), throwsFormatException);
      }
    },
  );

  test(
    'host builder preserves fonts, unrelated extensions and explicit native styles',
    () {
      final host = ThemeData(
        fontFamily: 'HostFont',
        extensions: const [HostMarker(4)],
      );
      final themed = SxxwTheme.applyTo(
        host,
        builder: (base) => base.copyWith(
          filledButtonTheme: const FilledButtonThemeData(
            style: ButtonStyle(
              minimumSize: WidgetStatePropertyAll(Size(120, 64)),
            ),
          ),
        ),
      );
      expect(themed.textTheme.bodyMedium!.fontFamily, 'HostFont');
      expect(themed.extension<HostMarker>()!.value, 4);
      expect(
        themed.filledButtonTheme.style!.minimumSize!.resolve({}),
        const Size(120, 64),
      );
      expect(
        () => SxxwTheme.applyTo(host, builder: (_) => ThemeData.dark()),
        throwsStateError,
      );
    },
  );
}

class HostMarker extends ThemeExtension<HostMarker> {
  const HostMarker(this.value);
  final double value;
  @override
  HostMarker copyWith({double? value}) => HostMarker(value ?? this.value);
  @override
  HostMarker lerp(covariant HostMarker? other, double t) =>
      HostMarker(value + ((other?.value ?? value) - value) * t);
}
