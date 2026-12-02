import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
// The pinned dependency deliberately exposes this state for testing. This is
// test-only inspection of the indicator target, not a production dependency API.
// ignore: implementation_imports
import 'package:liquid_glass_widgets/src/widgets/surfaces/tab_bar_bottom_internal.dart'
    show TabIndicator, TabIndicatorState;
import 'package:sxxw_elements_glass/sxxw_elements_glass.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

const _tabs = [
  SxxwLiquidGlassTab(icon: Icon(Icons.home_outlined), label: 'Home'),
  SxxwLiquidGlassTab(icon: Icon(Icons.explore_outlined), label: 'Explore'),
  SxxwLiquidGlassTab(icon: Icon(Icons.mail_outline), label: 'Inbox'),
  SxxwLiquidGlassTab(icon: Icon(Icons.settings_outlined), label: 'Settings'),
];
Widget _host({
  int selected = 0,
  required ValueChanged<int> onSelected,
  bool dark = false,
  bool reduced = false,
  TextDirection direction = TextDirection.ltr,
}) => MaterialApp(
  theme: SxxwTheme.build(
    dark ? Brightness.dark : Brightness.light,
    settings: SxxwThemeSettings(brandColor: Colors.orange),
  ),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
    child: Directionality(textDirection: direction, child: child!),
  ),
  home: Scaffold(
    extendBody: true,
    body: const Center(child: Text('Backdrop content')),
    bottomNavigationBar: SxxwLiquidGlassTabBar(
      tabs: _tabs,
      selectedIndex: selected,
      onSelected: onSelected,
    ),
  ),
);

void main() {
  testWidgets(
    'a host-rejected drag returns the real indicator and selected semantics to the host index',
    (tester) async {
      final values = <int>[];
      final semantics = tester.ensureSemantics();
      await SxxwLiquidGlassTabBar.initialize();
      await tester.pumpWidget(_host(onSelected: values.add));
      await tester.pumpAndSettle();
      final indicator = tester.state<TabIndicatorState>(
        find.byType(TabIndicator),
      );
      final initialAlignment = indicator.tabXAlign;
      final home = find.byIcon(Icons.home_outlined).hitTestable().first;
      final inbox = find.byIcon(Icons.mail_outline).hitTestable().first;
      await tester.dragFrom(
        tester.getCenter(home),
        tester.getCenter(inbox) - tester.getCenter(home),
      );
      await tester.pumpAndSettle();
      expect(values, [2]);
      expect(indicator.tabXAlign, closeTo(initialAlignment, .001));
      expect(indicator.tabIndex, 0);
      final selectedHome = tester
          .getSemantics(find.bySemanticsLabel('Home'))
          .getSemanticsData();
      expect(selectedHome.flagsCollection.isSelected, ui.Tristate.isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
  testWidgets(
    'without a Theme the default material and glass brightness agree even on a dark system',
    (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await SxxwLiquidGlassTabBar.initialize();
      await tester.pumpWidget(
        WidgetsApp(
          color: Colors.black,
          localizationsDelegates: const [DefaultMaterialLocalizations.delegate],
          builder: (context, _) => SxxwLiquidGlassTabBar(
            tabs: _tabs,
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(GlassTabBar));
      expect(Theme.of(context).brightness, Brightness.light);
      expect(GlassTheme.of(context).data.style, GlassStyle.classic);
      expect(
        tester
            .widget<GlassTabBar>(find.byType(GlassTabBar))
            .settings!
            .lightIntensity,
        .3,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'runtime validates empty tabs, out-of-range selection and missing semantic labels',
    () {
      expect(
        () => SxxwLiquidGlassTabBar(
          tabs: const [],
          selectedIndex: 0,
          onSelected: (_) {},
        ),
        throwsArgumentError,
      );
      expect(
        () => SxxwLiquidGlassTabBar(
          tabs: _tabs,
          selectedIndex: 4,
          onSelected: (_) {},
        ),
        throwsRangeError,
      );
      expect(
        () => SxxwLiquidGlassTabBar(
          tabs: const [SxxwLiquidGlassTab(icon: Icon(Icons.home), label: ' ')],
          selectedIndex: 0,
          onSelected: (_) {},
        ),
        throwsArgumentError,
      );
    },
  );

  testWidgets(
    'pins the reference classic recipe and consumes host theme in both appearances',
    (tester) async {
      await SxxwLiquidGlassTabBar.initialize();
      for (final dark in [false, true]) {
        await tester.pumpWidget(_host(dark: dark, onSelected: (_) {}));
        await tester.pumpAndSettle();
        final bar = tester.widget<GlassTabBar>(find.byType(GlassTabBar));
        final colors = Theme.of(
          tester.element(find.byType(SxxwLiquidGlassTabBar)),
        ).colorScheme;
        expect(bar.barHeight, 64);
        expect(bar.horizontalPadding, 20);
        expect(bar.verticalPadding, 20);
        expect(bar.iconSize, 24);
        expect(bar.labelFontSize, 11);
        expect(bar.magnification, 1.15);
        expect(
          bar.indicatorExpansion.resolve(TextDirection.ltr),
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        );
        expect(bar.quality, GlassQuality.standard);
        expect(bar.settings!.blur, 3);
        expect(bar.settings!.thickness, 30);
        expect(bar.settings!.chromaticAberration, .3);
        expect(bar.settings!.refractiveIndex, 1.59);
        expect(bar.settings!.saturation, .7);
        expect(bar.selectedIconColor, colors.primary);
        expect(bar.selectedLabelColor, colors.primary);
        expect(
          bar.settings!.glassColor,
          colors.surface.withValues(alpha: dark ? .06 : .1),
        );
        expect(tester.layers.whereType<BackdropFilterLayer>(), isNotEmpty);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'selection and reselection notify without taking ownership of the host value',
    (tester) async {
      final values = <int>[];
      await SxxwLiquidGlassTabBar.initialize();
      await tester.pumpWidget(_host(onSelected: values.add));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.explore_outlined).hitTestable().first);
      await tester.pumpAndSettle();
      expect(values, [1]);
      expect(
        tester
            .widget<SxxwLiquidGlassTabBar>(find.byType(SxxwLiquidGlassTabBar))
            .selectedIndex,
        0,
      );
      await tester.pumpWidget(_host(selected: 2, onSelected: values.add));
      await tester.pumpAndSettle();
      expect(values, [1]);
      await tester.tap(find.byIcon(Icons.mail_outline).hitTestable().first);
      await tester.pumpAndSettle();
      expect(values, [1, 2]);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'narrow enlarged RTL remains interactive with reduced motion and releases on unmount',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      final values = <int>[];
      await SxxwLiquidGlassTabBar.initialize();
      await tester.pumpWidget(
        _host(
          selected: 1,
          reduced: true,
          direction: TextDirection.rtl,
          onSelected: values.add,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byIcon(Icons.settings_outlined).hitTestable().first,
      );
      await tester.pumpAndSettle();
      expect(values, [3]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );
}
