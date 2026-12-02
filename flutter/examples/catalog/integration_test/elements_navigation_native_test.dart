import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
// The exact third-party version exposes indicator state for tests; no app code
// imports this implementation library.
// ignore: implementation_imports, depend_on_referenced_packages
import 'package:liquid_glass_widgets/src/widgets/surfaces/tab_bar_bottom_internal.dart'
    show TabIndicator, TabIndicatorState;
// The fixture inspects the extension's pinned transitive renderer.
// ignore: depend_on_referenced_packages
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_elements_glass/sxxw_elements_glass.dart';
import 'package:sxxw_theme/sxxw_theme.dart';
import 'package:sxxw_theme_catalog/elements_catalog.dart';

const _labels = ['首页', '浏览', '消息', '设置'];
const _icons = [
  Icons.home_outlined,
  Icons.explore_outlined,
  Icons.mail_outline,
  Icons.settings_outlined,
];
const _firstFrameBackdrop = Color(0xff315d81);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final report = <String, dynamic>{};
  binding.reportData = report;
  var drawnFlutterFrames = 0;
  var lastDrawnEngineFrame = -1;
  binding.addPersistentFrameCallback((_) {
    drawnFlutterFrames++;
    lastDrawnEngineFrame = ui.PlatformDispatcher.instance.frameData.frameNumber;
  });

  testWidgets(
    'first native glass frame has a backdrop after shader initialization and renders Chinese',
    (tester) async {
      final key = GlobalKey<_GlassSceneState>();
      final semantics = tester.ensureSemantics();
      final previousPolicy = binding.framePolicy;
      binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;
      try {
        await SxxwLiquidGlassTabBar.initialize();
        final engineTimings = <int, ui.FrameTiming>{};
        final rasterized = Completer<ui.FrameTiming>();
        int? submittedEngineFrame;
        void onTimings(List<ui.FrameTiming> timings) {
          for (final timing in timings) {
            engineTimings[timing.frameNumber] = timing;
            if (timing.frameNumber == submittedEngineFrame &&
                !rasterized.isCompleted) {
              rasterized.complete(timing);
            }
          }
        }

        binding.addTimingsCallback(onTimings);
        addTearDown(() => binding.removeTimingsCallback(onTimings));
        // This is intentionally the first glass pump. No settle or second pump is
        // allowed before checking the first rendered Flutter layer tree.
        final framesBeforePump = drawnFlutterFrames;
        await tester.pumpWidget(_GlassScene(key: key, firstFrameProbe: true));
        final firstFrameNumber = drawnFlutterFrames;
        submittedEngineFrame = lastDrawnEngineFrame;
        expect(firstFrameNumber, framesBeforePump + 1);
        final backdrops = tester.layers
            .whereType<BackdropFilterLayer>()
            .toList();
        expect(backdrops, isNotEmpty);
        expect(ui.ImageFilter.isShaderFilterSupported, isTrue);
        expect(find.bySemanticsLabel('首页'), findsOneWidget);
        expect(tester.takeException(), isNull);
        final glassRect = tester.getRect(find.byType(GlassTabBar));
        final evidence = <String, dynamic>{
          'checkedImmediatelyAfterFirstGlassPump': true,
          'settledBeforeCheck': false,
          'shaderFilterSupported': ui.ImageFilter.isShaderFilterSupported,
          'backdropLayers': backdrops.length,
          'filters': backdrops.map((layer) => layer.filter.toString()).toList(),
          'runtime': Platform.operatingSystemVersion,
          'framePolicy': 'onlyPumps',
          'glassPumpOrdinal': 1,
          'drawnFramesBeforePump': framesBeforePump,
          'drawnFramesAfterPump': firstFrameNumber,
          'submittedEngineFrame': submittedEngineFrame,
        };
        report['nativeFirstFrame'] = evidence;
        // A completed WidgetTester.pump proves submission, not native raster or
        // presentation. The first attempt captured the test-start placeholder.
        // Wait for this exact submitted engine frame's raster timing, without
        // requesting another Flutter frame or substituting a settled scene.
        final knownTiming = engineTimings[submittedEngineFrame];
        if (knownTiming != null && !rasterized.isCompleted) {
          rasterized.complete(knownTiming);
        }
        final firstRaster = await rasterized.future.timeout(
          const Duration(seconds: 10),
        );
        expect(drawnFlutterFrames, firstFrameNumber);
        evidence['rasterizedEngineFrame'] = firstRaster.frameNumber;
        evidence['rasterFinishMicroseconds'] = firstRaster
            .timestampInMicroseconds(ui.FramePhase.rasterFinish);
        // iOS captureScreenshot uses drawViewHierarchy(afterScreenUpdates:YES)
        // without requesting a Dart frame. Keep onlyPumps until bytes and pixels
        // are checked, so this captures the first submitted glass scene rather
        // than a later settled scene. It is not a launch-screen/vsync recording.
        final screenshot = await binding.takeScreenshot(
          'navigation-glass-first-frame-held',
        );
        expect(drawnFlutterFrames, firstFrameNumber);
        final codec = await ui.instantiateImageCodec(
          // The native integration API returns List<int>, not Uint8List.
          // Copying bytes does not schedule a Flutter frame.
          Uint8List.fromList(screenshot),
        );
        addTearDown(codec.dispose);
        final image = (await codec.getNextFrame()).image;
        addTearDown(image.dispose);
        final rgba = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final logicalSize =
            tester.view.physicalSize / tester.view.devicePixelRatio;
        Map<String, dynamic> sample(Offset logicalPoint) {
          final x = (logicalPoint.dx * image.width / logicalSize.width).round();
          final y = (logicalPoint.dy * image.height / logicalSize.height)
              .round();
          final offset = (y * image.width + x) * 4;
          return {
            'logicalPoint': [logicalPoint.dx, logicalPoint.dy],
            'nativePixel': [x, y],
            'rgba': [for (var i = 0; i < 4; i++) rgba.getUint8(offset + i)],
          };
        }

        final background = sample(
          Offset(glassRect.center.dx, glassRect.top - 20),
        );
        final throughGlass = sample(
          Offset(
            glassRect.center.dx,
            glassRect.top +
                SxxwLiquidGlassTabBar.verticalPadding +
                SxxwLiquidGlassTabBar.height / 4,
          ),
        );
        final backgroundRGBA = background['rgba'] as List<int>;
        final glassRGBA = throughGlass['rgba'] as List<int>;
        evidence.addAll({
          'drawnFramesAfterNativeScreenshotAndPixelRead': drawnFlutterFrames,
          'nativeScreenshot': 'navigation-glass-first-frame-held',
          'nativePNGDimensions': [image.width, image.height],
          'backgroundPixel': background,
          'throughGlassPixel': throughGlass,
          'screenshotTiming':
              'Native window capture after exact submitted engine frame raster timing, held with no subsequent Flutter draw; not a launch-screen or first-display-vsync recording.',
        });
        for (var i = 0; i < 3; i++) {
          expect(backgroundRGBA[i], closeTo([49, 93, 129][i], 12));
        }
        expect(glassRGBA.take(3).every((channel) => channel >= 235), isFalse);
        expect(glassRGBA[3], 255);
        expect(drawnFlutterFrames, firstFrameNumber);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      } finally {
        // WidgetTester's end-of-test verification precedes addTearDown, so
        // semantics must be released before this test body returns or throws.
        semantics.dispose();
        binding.framePolicy = previousPolicy;
      }
    },
  );

  testWidgets(
    'native glass accepts and reselects, rejects drag, then keeps Chinese state through dark and RTL',
    (tester) async {
      final key = GlobalKey<_GlassSceneState>();
      final semantics = tester.ensureSemantics();
      await SxxwLiquidGlassTabBar.initialize();
      await tester.pumpWidget(_GlassScene(key: key));
      await tester.pumpAndSettle();
      Finder icon(int index) => find
          .descendant(
            of: find.byType(SxxwLiquidGlassTabBar),
            matching: find.byIcon(_icons[index]),
          )
          .hitTestable()
          .first;
      await tester.tap(icon(1));
      await tester.pumpAndSettle();
      expect(key.currentState!.selected, 1);
      await tester.tap(icon(1));
      await tester.pumpAndSettle();
      expect(key.currentState!.reselections, 1);
      key.currentState!.setSelection(0);
      key.currentState!.setReject(true);
      await tester.pumpAndSettle();
      final indicator = tester.state<TabIndicatorState>(
        find.byType(TabIndicator),
      );
      final initialAlignment = indicator.tabXAlign;
      await tester.dragFrom(
        tester.getCenter(icon(0)),
        tester.getCenter(icon(1)) - tester.getCenter(icon(0)),
      );
      await tester.pumpAndSettle();
      expect(key.currentState!.rejected, 1);
      expect(key.currentState!.selected, 0);
      expect(indicator.tabXAlign, closeTo(initialAlignment, .001));
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('首页'))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        ui.Tristate.isTrue,
      );
      await binding.takeScreenshot('navigation-glass-rejected');
      await key.currentState!.theme.setMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(SxxwLiquidGlassTabBar))).brightness,
        Brightness.dark,
      );
      key.currentState!.setPresentation(rtl: true, reduced: true);
      await tester.pumpAndSettle();
      key.currentState!.setReject(false);
      await tester.pump();
      await tester.tap(icon(3));
      await tester.pumpAndSettle();
      expect(key.currentState!.selected, 3);
      expect(key.currentState!.reselections, 1);
      expect(tester.takeException(), isNull);
      await binding.takeScreenshot('navigation-glass-dark-rtl');
      report['nativeGlassBehavior'] = {
        'accepted': 1,
        'reselected': 1,
        'rejectedDrag': 1,
        'actualIndicatorReturned': true,
        'selectedSemanticsReturned': true,
        'dark': true,
        'rtlReducedSelection': 3,
        'chineseLabels': _labels,
      };
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      semantics.dispose();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'native TabBar keeps typed controlled events and reveals only its local horizontal strip',
    (tester) async {
      final key = GlobalKey<_TabSceneState>();
      await tester.pumpWidget(_TabScene(key: key));
      await tester.pumpAndSettle();
      final tab = find.byType(SxxwTabBar<int>);
      final saved = find.descendant(of: tab, matching: find.text('收藏'));
      await tester.ensureVisible(saved);
      await tester.pumpAndSettle();
      await tester.tap(saved);
      await tester.pumpAndSettle();
      expect(key.currentState!.selected, 1);
      expect(key.currentState!.changes, 1);
      await tester.tap(saved);
      await tester.pumpAndSettle();
      expect(key.currentState!.reselections, 1);
      final disabled = find.descendant(of: tab, matching: find.text('不可用'));
      await tester.ensureVisible(disabled);
      await tester.pumpAndSettle();
      await tester.tap(disabled);
      await tester.pump();
      expect(key.currentState!.changes, 1);
      expect(key.currentState!.selected, 1);
      final verticalBefore = key.currentState!.vertical.offset;
      key.currentState!.select(5);
      await tester.pumpAndSettle();
      expect(key.currentState!.vertical.offset, closeTo(verticalBefore, .01));
      final horizontal = tester
          .state<ScrollableState>(
            find.descendant(of: tab, matching: find.byType(Scrollable)),
          )
          .position;
      expect(horizontal.pixels, greaterThan(0));
      expect(key.currentState!.changes, 1);
      await binding.takeScreenshot('navigation-tab-local-reveal');
      key.currentState!.setRTL(true);
      await key.currentState!.theme.setMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      key.currentState!.select(99);
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<Semantics>(
              find.descendant(of: tab, matching: find.byType(Semantics)),
            )
            .where((widget) => widget.properties.selected == true),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
      await binding.takeScreenshot('navigation-tab-dark-rtl-missing');
      report['nativeTabBehavior'] = {
        'changeEvents': 1,
        'reselectionEvents': 1,
        'disabledDoesNotActivate': true,
        'programmaticDoesNotEmit': true,
        'outerVerticalOffsetUnchanged': true,
        'horizontalRevealed': true,
        'missingValueHasNoSelection': true,
        'darkRTL': true,
      };
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets(
    'native no-Theme API fallback keeps one brightness and the UIKit reserved-region guard works',
    (tester) async {
      await SxxwLiquidGlassTabBar.initialize();
      await tester.pumpWidget(
        WidgetsApp(
          color: Colors.black,
          localizationsDelegates: const [DefaultMaterialLocalizations.delegate],
          builder: (context, _) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(platformBrightness: Brightness.dark),
            child: SxxwLiquidGlassTabBar(
              tabs: const [
                SxxwLiquidGlassTab(
                  icon: Icon(Icons.home_outlined),
                  label: 'Home',
                ),
                SxxwLiquidGlassTab(
                  icon: Icon(Icons.explore_outlined),
                  label: 'Browse',
                ),
              ],
              selectedIndex: 0,
              onSelected: (_) {},
            ),
          ),
        ),
      );
      expect(
        Theme.of(tester.element(find.byType(GlassTabBar))).brightness,
        Brightness.light,
      );
      await tester.pumpAndSettle();
      final reserved = await const MethodChannel(
        'liquid_glass_widgets/reserved_regions',
      ).invokeMethod<List<dynamic>>('observe');
      expect(reserved, isNotNull);
      report['nativeApiFallback'] = {
        'noThemeDefaultBrightness': 'light',
        'ambientMediaQueryBrightness': 'dark',
        'reservedRegionsPluginReturned': true,
        'regions': reserved,
        'runtime': Platform.operatingSystemVersion,
        'minimumIOS15RuntimeTested': false,
      };
      await binding.takeScreenshot('navigation-glass-api-fallback');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'native catalog opens the glass main bar and keeps its host state through theme and return',
    (tester) async {
      await SxxwLiquidGlassTabBar.initialize();
      await tester.pumpWidget(
        const ElementsCatalog(initialComponent: 'liquid-glass-tab-bar'),
      );
      await tester.pumpAndSettle();
      final trigger = find.byKey(const ValueKey('element-open-liquid-glass'));
      await SxxwThemeScope.of(tester.element(trigger)).setMode(ThemeMode.light);
      await tester.pumpAndSettle();
      await tester.ensureVisible(trigger);
      await tester.pumpAndSettle();
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      final explore = find
          .descendant(
            of: find.byType(SxxwLiquidGlassTabBar),
            matching: find.byIcon(Icons.explore_outlined),
          )
          .hitTestable()
          .first;
      await tester.tap(explore);
      await tester.pumpAndSettle();
      await tester.tap(explore);
      await tester.pumpAndSettle();
      expect(find.text('选中下标：1 · 再次选择：1 次'), findsOneWidget);
      await tester.tap(find.byTooltip('切换明暗'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(SxxwLiquidGlassTabBar))).brightness,
        Brightness.dark,
      );
      expect(find.text('选中下标：1 · 再次选择：1 次'), findsOneWidget);
      await binding.takeScreenshot('navigation-catalog-glass-dark');
      await tester.tap(find.byTooltip('返回底栏说明'));
      await tester.pumpAndSettle();
      expect(trigger, findsOneWidget);
      report['nativeCatalog'] = {
        'opened': true,
        'selectionAndReselection': true,
        'darkRetainedState': true,
        'returned': true,
      };
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}

class _GlassScene extends StatefulWidget {
  const _GlassScene({super.key, this.firstFrameProbe = false});
  final bool firstFrameProbe;
  @override
  State<_GlassScene> createState() => _GlassSceneState();
}

class _GlassSceneState extends State<_GlassScene> {
  final theme = SxxwThemeController(
    fontFamily: 'CatalogNotoSansSC',
    initial: SxxwThemeSettings(mode: ThemeMode.light),
  );
  int selected = 0, reselections = 0, rejected = 0;
  bool reject = false, rtl = false, reduced = false;
  void setSelection(int value) => setState(() => selected = value);
  void setReject(bool value) => setState(() => reject = value);
  void setPresentation({required bool rtl, required bool reduced}) =>
      setState(() {
        this.rtl = rtl;
        this.reduced = reduced;
      });
  @override
  void dispose() {
    theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SxxwThemeScope(
    controller: theme,
    child: AnimatedBuilder(
      animation: theme,
      builder: (context, _) => MaterialApp(
        theme: theme.lightTheme,
        darkTheme: theme.darkTheme,
        themeMode: theme.mode,
        builder: (context, child) => Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
        ),
        home: Scaffold(
          extendBody: true,
          appBar: AppBar(title: const Text('中文玻璃主底栏')),
          body: widget.firstFrameProbe
              ? const ColoredBox(
                  color: _firstFrameBackdrop,
                  child: Center(child: Text('首帧中文背景')),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 150),
                  children: [
                    Text(
                      '宿主页：${_labels[selected]}',
                      style: const TextStyle(fontSize: 24),
                    ),
                    Text('重选 $reselections · 拒绝 $rejected'),
                    const SizedBox(height: 20),
                    for (var i = 0; i < 9; i++)
                      Container(
                        height: 100,
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: (i.isEven ? Colors.orange : Colors.blue)
                              .withValues(alpha: .2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '中文内容 $i · 背景经过玻璃材质',
                          style: const TextStyle(fontSize: 18),
                        ),
                      ),
                  ],
                ),
          bottomNavigationBar: SxxwLiquidGlassTabBar(
            tabs: [
              for (var i = 0; i < _labels.length; i++)
                SxxwLiquidGlassTab(icon: Icon(_icons[i]), label: _labels[i]),
            ],
            selectedIndex: selected,
            onSelected: (value) => setState(() {
              if (reject && value == 1) {
                rejected++;
                return;
              }
              if (value == selected) reselections++;
              selected = value;
            }),
          ),
        ),
      ),
    ),
  );
}

class _TabScene extends StatefulWidget {
  const _TabScene({super.key});
  @override
  State<_TabScene> createState() => _TabSceneState();
}

class _TabSceneState extends State<_TabScene> {
  final theme = SxxwThemeController(
    fontFamily: 'CatalogNotoSansSC',
    initial: SxxwThemeSettings(mode: ThemeMode.light),
  );
  final vertical = ScrollController();
  int selected = 0, changes = 0, reselections = 0;
  bool rtl = false;
  void select(int value) => setState(() => selected = value);
  void setRTL(bool value) => setState(() => rtl = value);
  @override
  void dispose() {
    vertical.dispose();
    theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SxxwThemeScope(
    controller: theme,
    child: AnimatedBuilder(
      animation: theme,
      builder: (context, _) => MaterialApp(
        theme: theme.lightTheme,
        darkTheme: theme.darkTheme,
        themeMode: theme.mode,
        builder: (context, child) => Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: child!,
        ),
        home: Scaffold(
          appBar: AppBar(title: const Text('Tab 标签导航')),
          body: ListView(
            controller: vertical,
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 120),
              SxxwTabBar<int>(
                options: const [
                  SxxwOption(value: 0, label: '全部'),
                  SxxwOption(value: 1, label: '收藏'),
                  SxxwOption(value: 2, label: '不可用', enabled: false),
                  SxxwOption(value: 3, label: '较长的内容标签'),
                  SxxwOption(value: 4, label: '帮助'),
                  SxxwOption(value: 5, label: '偏好设置'),
                ],
                value: selected,
                onChanged: (value) => setState(() {
                  selected = value;
                  changes++;
                }),
                onReselect: (_) => setState(() => reselections++),
              ),
              const SizedBox(height: 20),
              Text('当前 $selected · 变化 $changes · 重选 $reselections'),
              const SizedBox(height: 900),
            ],
          ),
        ),
      ),
    ),
  );
}
