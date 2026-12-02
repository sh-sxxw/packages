import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

final _testTheme = SxxwTheme.lightTheme;

Widget frame(
  Widget child, {
  bool reduced = false,
  bool tickers = true,
  ThemeData? theme,
}) => MaterialApp(
  theme: theme ?? _testTheme,
  themeAnimationDuration: Duration.zero,
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: TickerMode(
        enabled: tickers,
        child: Center(child: child),
      ),
    ),
  ),
);

Future<(List<int>, Size)> raster(WidgetTester tester, GlobalKey key) async {
  final render =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await render.toImage(pixelRatio: 1);
    final data = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    image.dispose();
    return data!.buffer.asUint8List().toList();
  });
  return (bytes!, render.size);
}

int whitePixels(List<int> bytes) {
  var count = 0;
  for (var i = 0; i < bytes.length; i += 4) {
    if (bytes[i] > 240 &&
        bytes[i + 1] > 240 &&
        bytes[i + 2] > 240 &&
        bytes[i + 3] == 255)
      count++;
  }
  return count;
}

Rect magentaBounds((List<int>, Size) image) {
  final (bytes, size) = image;
  var left = size.width, right = -1.0, top = size.height, bottom = -1.0;
  for (var i = 0; i < bytes.length; i += 4) {
    if (bytes[i] == 255 &&
        bytes[i + 1] == 0 &&
        bytes[i + 2] == 255 &&
        bytes[i + 3] == 255) {
      final x = (i ~/ 4) % size.width.round(),
          y = (i ~/ 4) ~/ size.width.round();
      if (x < left) left = x.toDouble();
      if (x > right) right = x.toDouble();
      if (y < top) top = y.toDouble();
      if (y > bottom) bottom = y.toDouble();
    }
  }
  return right < 0
      ? Rect.zero
      : Rect.fromLTRB(left, top, right + 1, bottom + 1);
}

void main() {
  for (final scope in ['reduced motion', 'muted tickers']) {
    testWidgets(
      'grouped skeleton respects a child $scope scope while its peer keeps sweeping',
      (tester) async {
        final scoped = GlobalKey(), peer = GlobalKey(), block = GlobalKey();
        Widget group(bool restricted) => frame(
          SxxwSkeletonGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MediaQuery(
                  data: MediaQueryData(
                    disableAnimations: restricted && scope == 'reduced motion',
                  ),
                  child: TickerMode(
                    enabled: !(restricted && scope == 'muted tickers'),
                    child: RepaintBoundary(
                      key: scoped,
                      child: SxxwSkeleton(key: block, width: 220, height: 30),
                    ),
                  ),
                ),
                RepaintBoundary(
                  key: peer,
                  child: const SxxwSkeleton(width: 220, height: 30),
                ),
              ],
            ),
          ),
        );
        await tester.pumpWidget(group(false));
        final element = block.currentContext;
        final start = (await raster(tester, scoped)).$1;
        await tester.pump(const Duration(milliseconds: 350));
        expect((await raster(tester, scoped)).$1, isNot(start));
        await tester.pumpWidget(group(true));
        final frozenPixels = (await raster(tester, scoped)).$1;
        final active = (await raster(tester, peer)).$1;
        await tester.pump(const Duration(milliseconds: 350));
        expect((await raster(tester, scoped)).$1, frozenPixels);
        expect((await raster(tester, peer)).$1, isNot(active));
        expect(block.currentContext, same(element));
        expect(tester.binding.transientCallbackCount, 1);
        await tester.pumpWidget(group(false));
        final restored = (await raster(tester, scoped)).$1;
        await tester.pump(const Duration(milliseconds: 350));
        expect((await raster(tester, scoped)).$1, isNot(restored));
        expect(tester.binding.transientCallbackCount, 1);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        expect(tester.binding.transientCallbackCount, 0);
      },
    );
  }

  testWidgets(
    'grouped skeleton resumes sweeping after its host rebuilds in the background',
    (tester) async {
      final boundary = GlobalKey();
      Widget group() => frame(
        SxxwSkeletonGroup(
          child: RepaintBoundary(
            key: boundary,
            child: const SxxwSkeleton(width: 220, height: 30),
          ),
        ),
      );
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      await tester.pumpWidget(group());
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpWidget(group());
      expect(tester.binding.transientCallbackCount, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      final start = (await raster(tester, boundary)).$1;
      await tester.pump(const Duration(milliseconds: 350));
      expect((await raster(tester, boundary)).$1, isNot(start));
      expect(tester.binding.transientCallbackCount, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'standalone skeleton owns one sweep clock and shares or stops it across grouping, background and reduction',
    (tester) async {
      final boundary = GlobalKey(), block = GlobalKey();
      Widget skeleton({
        bool group = false,
        bool reduced = false,
        bool tickers = true,
      }) {
        final child = SxxwSkeleton(key: block, width: 220, height: 30);
        return frame(
          RepaintBoundary(
            key: boundary,
            child: group ? SxxwSkeletonGroup(child: child) : child,
          ),
          reduced: reduced,
          tickers: tickers,
        );
      }

      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      await tester.pumpWidget(skeleton());
      final element = block.currentContext;
      final start = (await raster(tester, boundary)).$1;
      await tester.pump(const Duration(milliseconds: 350));
      expect((await raster(tester, boundary)).$1, isNot(start));
      expect(tester.binding.transientCallbackCount, 1);
      await tester.pumpWidget(skeleton(group: true));
      expect(block.currentContext, same(element));
      expect(tester.binding.transientCallbackCount, 1);
      await tester.pumpWidget(skeleton());
      expect(block.currentContext, same(element));
      expect(tester.binding.transientCallbackCount, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 1);
      await tester.pumpWidget(skeleton(reduced: true));
      await tester.pump();
      final reducedPixels = (await raster(tester, boundary)).$1;
      await tester.pump(const Duration(milliseconds: 350));
      expect((await raster(tester, boundary)).$1, reducedPixels);
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(skeleton(tickers: false));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );
  testWidgets(
    'checkbox draws the mark after its delay, bounces, reverses and snaps on reduced motion',
    (tester) async {
      final key = GlobalKey();
      Widget box(bool value, {bool reduced = false, bool tickers = true}) =>
          frame(
            RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: Colors.green,
                child: SxxwCheckbox(value: value, semanticLabel: '选择'),
              ),
            ),
            reduced: reduced,
            tickers: tickers,
          );
      double scale() => tester
          .widget<Transform>(find.byKey(const ValueKey('sxxw-checkbox-scale')))
          .transform
          .storage[0];
      await tester.pumpWidget(box(false));
      await tester.pumpWidget(box(true));
      await tester.pump(const Duration(milliseconds: 60));
      expect(scale(), greaterThan(1));
      expect(whitePixels((await raster(tester, key)).$1), 0);
      await tester.pump(const Duration(milliseconds: 70));
      final partial = whitePixels((await raster(tester, key)).$1);
      expect(partial, greaterThan(0));
      final currentScale = scale();
      await tester.pumpWidget(box(false));
      expect(scale(), closeTo(currentScale, .0001));
      await tester.pump(const Duration(milliseconds: 60));
      expect(scale(), lessThan(1));
      await tester.pumpWidget(box(true, reduced: true));
      expect(scale(), 1);
      expect(whitePixels((await raster(tester, key)).$1), greaterThan(partial));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(box(false, tickers: false));
      expect(scale(), 1);
      await tester.pumpWidget(const SizedBox());
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'switch spring and squeeze retarget continuously and mute to the controlled endpoint',
    (tester) async {
      Widget toggle(bool value, {bool reduced = false, bool tickers = true}) =>
          frame(
            SxxwSwitch(value: value, semanticLabel: '切换'),
            reduced: reduced,
            tickers: tickers,
          );
      final thumb = find.byKey(const ValueKey('sxxw-switch-thumb'));
      await tester.pumpWidget(toggle(false));
      final off = tester.getTopLeft(thumb).dx;
      await tester.pumpWidget(toggle(true));
      await tester.pump(const Duration(milliseconds: 70));
      final moving = tester.getTopLeft(thumb).dx,
          wide = tester.getSize(thumb).width;
      expect(moving, greaterThan(off));
      expect(wide, greaterThan(18));
      await tester.pumpWidget(toggle(false));
      expect(tester.getTopLeft(thumb).dx, closeTo(moving, .0001));
      expect(tester.getSize(thumb).width, closeTo(wide, .0001));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pumpWidget(toggle(false, reduced: true));
      expect(tester.getTopLeft(thumb).dx, closeTo(off, .0001));
      expect(tester.getSize(thumb).width, 18);
      await tester.pumpWidget(toggle(true, tickers: false));
      expect(tester.getTopLeft(thumb).dx, closeTo(off + 16, .0001));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'segmented paints one measured spring indicator through selection, relabel, reorder, RTL and interruption',
    (tester) async {
      final key = GlobalKey();
      final theme = SxxwTheme.build(
        Brightness.light,
        settings: SxxwThemeSettings(
          lightComponents: {
            SxxwComponentColorToken.segmentedBrandFill: const Color(0xffff00ff),
            SxxwComponentColorToken.segmentedHoverForeground: Colors.green,
            SxxwComponentColorToken.segmentedHoverBackground: Colors.cyan,
          },
        ),
      );
      Widget segments(
        String? value, {
        bool reduced = false,
        bool rtl = false,
        bool reversed = false,
        bool long = false,
      }) => frame(
        Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: 340,
              child: SxxwSegmented<String>(
                options: [
                  for (final id in reversed ? ['c', 'b', 'a'] : ['a', 'b', 'c'])
                    SxxwOption(
                      value: id,
                      label: long && id == 'c' ? 'A longer option' : id,
                    ),
                ],
                value: value,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
        reduced: reduced,
        theme: theme,
      );
      await tester.pumpWidget(segments('a'));
      final first = magentaBounds(await raster(tester, key));
      expect(first.width, greaterThan(0));
      await tester.pumpWidget(segments('b'));
      await tester.pump(const Duration(milliseconds: 40));
      final middle = magentaBounds(await raster(tester, key));
      expect(middle.left, greaterThan(first.left));
      await tester.pumpWidget(segments('c', long: true));
      final redirected = magentaBounds(await raster(tester, key));
      expect(redirected.left, closeTo(middle.left, 1));
      await tester.pumpAndSettle();
      final last = magentaBounds(await raster(tester, key));
      expect(last.left, greaterThan(middle.left));
      expect(last.width, greaterThan(first.width));
      await tester.pumpWidget(segments('c', rtl: true, reversed: true));
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpWidget(
        segments('a', reduced: true, rtl: true, reversed: true),
      );
      final finalRect = magentaBounds(await raster(tester, key));
      expect(
        finalRect.left,
        greaterThan(100),
      ); // Reversed RTL puts 'a' at the physical right.
      await tester.pumpWidget(segments('a', rtl: true, reversed: true));
      final mouse = await tester.createGesture(
        kind: ui.PointerDeviceKind.mouse,
      );
      await mouse.addPointer();
      Color labelColor() =>
          DefaultTextStyle.of(tester.element(find.text('b'))).style.color!;
      final inactive = labelColor();
      await mouse.moveTo(tester.getCenter(find.text('b')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(labelColor(), isNot(inactive));
      expect(labelColor(), isNot(Colors.green));
      await tester.pump(const Duration(milliseconds: 120));
      expect(labelColor(), Colors.green);
      await mouse.moveTo(Offset.zero);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpWidget(
        segments('a', reduced: true, rtl: true, reversed: true),
      );
      expect(labelColor(), inactive);
      await mouse.removePointer();
      await tester.pumpWidget(segments('missing', reduced: true));
      expect(magentaBounds(await raster(tester, key)), Rect.zero);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'input focus border and clear icon interpolate for 120ms and reduce immediately',
    (tester) async {
      final focus = FocusNode(), controller = TextEditingController(text: '中文');
      Widget input({bool reduced = false}) => frame(
        SizedBox(
          width: 300,
          child: SxxwInput(
            controller: controller,
            focusNode: focus,
            clearable: true,
            clearLabel: '清除',
          ),
        ),
        reduced: reduced,
      );
      Color border() =>
          (tester
                      .widget<DecoratedBox>(
                        find.descendant(
                          of: find.byKey(const ValueKey('sxxw-input-surface')),
                          matching: find.byType(DecoratedBox),
                        ),
                      )
                      .decoration
                  as BoxDecoration)
              .border!
              .top
              .color;
      await tester.pumpWidget(input());
      final normal = border();
      focus.requestFocus();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final middle = border();
      expect(middle, isNot(normal));
      await tester.pump(const Duration(milliseconds: 120));
      final focused = border();
      expect(middle, isNot(focused));
      focus.unfocus();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpWidget(input(reduced: true));
      expect(border(), normal);
      await tester.pumpWidget(input());
      focus.requestFocus();
      await tester.pump(const Duration(milliseconds: 120));
      final mouse = await tester.createGesture(
        kind: ui.PointerDeviceKind.mouse,
      );
      await mouse.addPointer();
      Color iconColor() =>
          IconTheme.of(tester.element(find.byIcon(Icons.cancel))).color!;
      final iconBase = iconColor();
      await mouse.moveTo(tester.getCenter(find.byTooltip('清除')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final iconMiddle = iconColor();
      expect(iconMiddle, isNot(iconBase));
      await tester.pump(const Duration(milliseconds: 120));
      expect(iconColor(), isNot(iconMiddle));
      await mouse.moveTo(Offset.zero);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpWidget(input(reduced: true));
      expect(iconColor(), iconBase);
      final icon = find.widgetWithIcon(IconButton, Icons.cancel);
      expect(icon, findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await mouse.removePointer();
      focus.dispose();
      controller.dispose();
    },
  );

  testWidgets(
    'skeleton shares a 1400ms sweep, retains content through a 180ms fade and stops when hidden',
    (tester) async {
      final key = GlobalKey(), contentKey = GlobalKey();
      Widget loading(bool value, {bool reduced = false, bool tickers = true}) =>
          frame(
            RepaintBoundary(
              key: key,
              child: SizedBox(
                width: 240,
                child: SxxwSkeletonView(
                  loading: value,
                  skeleton: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SxxwSkeleton(height: 24),
                      SizedBox(height: 8),
                      SxxwSkeleton(height: 24),
                    ],
                  ),
                  child: TextField(key: contentKey),
                ),
              ),
            ),
            reduced: reduced,
            tickers: tickers,
          );
      await tester.pumpWidget(loading(true));
      final element = contentKey.currentContext;
      final start = (await raster(tester, key)).$1;
      await tester.pump(const Duration(milliseconds: 350));
      expect((await raster(tester, key)).$1, isNot(start));
      expect(tester.binding.transientCallbackCount, 1);
      await tester.pumpWidget(loading(false));
      await tester.pump(const Duration(milliseconds: 70));
      final opacity = tester
          .widget<Opacity>(
            find.byKey(const ValueKey('sxxw-skeleton-content-opacity')),
          )
          .opacity;
      expect(opacity, allOf(greaterThan(0), lessThan(1)));
      expect(contentKey.currentContext, same(element));
      await tester.pumpWidget(loading(false, reduced: true));
      expect(
        tester
            .widget<Opacity>(
              find.byKey(const ValueKey('sxxw-skeleton-content-opacity')),
            )
            .opacity,
        1,
      );
      await tester.pumpWidget(loading(true, tickers: false));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      expect(contentKey.currentContext, same(element));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'tabs animate label and underline and reveal a programmatic distant selection in 160ms',
    (tester) async {
      Widget tabs(int value, {bool reduced = false}) => frame(
        SizedBox(
          width: 220,
          child: SxxwTabBar<int>(
            options: [
              for (var i = 0; i < 8; i++)
                SxxwOption(value: i, label: 'Option $i'),
            ],
            value: value,
            onChanged: (_) {},
          ),
        ),
        reduced: reduced,
      );
      await tester.pumpWidget(tabs(0));
      await tester.pumpAndSettle();
      final scrollable = find.descendant(
        of: find.byType(SxxwTabBar<int>),
        matching: find.byType(Scrollable),
      );
      final scroll = tester.state<ScrollableState>(scrollable).position;
      expect(scroll.pixels, 0);
      await tester.pumpWidget(tabs(7));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(scroll.pixels, greaterThan(0));
      final middle = scroll.pixels;
      Color underline() {
        final item = find
            .ancestor(of: find.text('Option 7'), matching: find.byType(InkWell))
            .first;
        return tester
            .widgetList<DecoratedBox>(
              find.descendant(of: item, matching: find.byType(DecoratedBox)),
            )
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .map((decoration) => decoration.border)
            .whereType<Border>()
            .firstWhere(
              (border) => border.bottom.width == 2 && border.left.width == 0,
            )
            .bottom
            .color;
      }

      final lineMiddle = underline();
      expect(lineMiddle.a, allOf(greaterThan(0), lessThan(1)));
      await tester.pump(const Duration(milliseconds: 160));
      expect(underline().a, 1);
      expect(scroll.pixels, greaterThan(middle));
      await tester.pumpWidget(tabs(0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpWidget(tabs(0, reduced: true));
      await tester.pump();
      expect(scroll.pixels, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'menu reveals with staggered items, reverses from its current frame and cancels once',
    (tester) async {
      var cancels = 0, selections = 0;
      Widget menu({bool reduced = false}) => frame(
        SxxwMenu<int>(
          label: '菜单',
          semanticLabel: '打开菜单',
          options: const [
            SxxwOption(value: 1, label: 'One'),
            SxxwOption(value: 2, label: 'Two'),
            SxxwOption(value: 3, label: 'Three'),
          ],
          onSelected: (_) => selections++,
          onCancelled: () => cancels++,
        ),
        reduced: reduced,
      );
      await tester.pumpWidget(menu());
      await tester.tap(find.text('菜单'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final reveal = find.byKey(const ValueKey('sxxw-menu-reveal'));
      final clip = tester
          .widget<ClipRect>(reveal)
          .clipper!
          .getClip(tester.getSize(reveal));
      expect(
        clip.height,
        allOf(greaterThan(0), lessThan(tester.getSize(reveal).height)),
      );
      final before = tester
          .widget<Opacity>(find.byKey(const ValueKey('sxxw-menu-opacity')))
          .opacity;
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(
        tester
            .widget<Opacity>(find.byKey(const ValueKey('sxxw-menu-opacity')))
            .opacity,
        closeTo(before, .0001),
      );
      await tester.pumpAndSettle();
      expect(cancels, 1);
      expect(selections, 0);
      await tester.tap(find.text('菜单'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pumpWidget(menu(reduced: true));
      expect(
        tester
            .widget<Opacity>(find.byKey(const ValueKey('sxxw-menu-opacity')))
            .opacity,
        1,
      );
      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();
      expect(selections, 1);
      expect(cancels, 1);
      await tester.pumpWidget(menu());
      await tester.tap(find.text('菜单'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(cancels, 1);
      expect(tester.takeException(), isNull);
    },
  );

  for (final kind in ['dialog', 'sheet', 'choice']) {
    testWidgets(
      '$kind uses its reference timing, interrupts safely, and delivers only after exit',
      (tester) async {
        final reduced = ValueNotifier(false);
        final handle = SxxwPresentationController<int>();
        Future<SxxwDismissResult<int>>? result;
        var disposed = false, delivered = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: SxxwTheme.lightTheme,
            builder: (context, child) => ValueListenableBuilder<bool>(
              valueListenable: reduced,
              builder: (_, value, _) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: value),
                child: child!,
              ),
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () {
                    final builder =
                        (BuildContext _, SxxwPresentationController<int> _) =>
                            SxxwSheet(
                              title: '呈现',
                              content: _Disposed(
                                onDispose: () => disposed = true,
                              ),
                            );
                    result = kind == 'dialog'
                        ? showSxxwDialog<int>(
                            context: context,
                            controller: handle,
                            builder: builder,
                          )
                        : kind == 'sheet'
                        ? showSxxwSheet<int>(
                            context: context,
                            controller: handle,
                            builder: builder,
                          )
                        : showSxxwChoiceSheet<int>(
                            context: context,
                            title: '呈现',
                            options: const [SxxwOption(value: 1, label: '选择')],
                          );
                    unawaited(
                      result!.then((_) {
                        delivered = true;
                      }),
                    );
                  },
                  child: const Text('打开'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('打开'));
        await tester.pump();
        final opacityFinder = find.byKey(
          const ValueKey('sxxw-presentation-opacity'),
        );
        await tester.pump(const Duration(milliseconds: 60));
        final opacity = tester.widget<Opacity>(opacityFinder).opacity;
        final offset = tester
            .widget<FractionalTranslation>(
              find.byKey(const ValueKey('sxxw-presentation-offset')),
            )
            .translation
            .dy;
        if (kind == 'dialog')
          expect(opacity, allOf(greaterThan(0), lessThan(1)));
        else
          expect(offset, allOf(greaterThan(0), lessThan(1)));
        final enter = kind == 'dialog'
            ? 150
            : kind == 'sheet'
            ? 220
            : 250;
        await tester.pump(Duration(milliseconds: enter - 60));
        expect(tester.widget<Opacity>(opacityFinder).opacity, 1);
        expect(
          tester
              .widget<FractionalTranslation>(
                find.byKey(const ValueKey('sxxw-presentation-offset')),
              )
              .translation
              .dy,
          closeTo(0, .0001),
        );
        if (kind == 'choice') {
          await tester.tap(find.text('选择'));
        } else {
          handle.confirm(1);
        }
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        expect(delivered, isFalse);
        if (kind != 'choice') expect(disposed, isFalse);
        reduced.value = true;
        await tester.pump();
        await tester.pumpAndSettle();
        expect(delivered, isTrue);
        if (kind != 'choice') expect(disposed, isTrue);
        expect((await result!).isConfirmed, isTrue);
        await tester.pumpWidget(const SizedBox());
        reduced.dispose();
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'an entering panel reverses continuously and cancels once after disposal',
    (tester) async {
      final handle = SxxwPresentationController<int>();
      Future<SxxwDismissResult<int>>? result;
      var deliveries = 0, disposed = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: _testTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  result = showSxxwSheet<int>(
                    context: context,
                    controller: handle,
                    builder: (_, _) => SxxwSheet(
                      title: '内容',
                      content: _Disposed(onDispose: () => disposed = true),
                    ),
                  );
                  unawaited(result!.then((_) => deliveries++));
                },
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final offset = tester
          .widget<FractionalTranslation>(
            find.byKey(const ValueKey('sxxw-presentation-offset')),
          )
          .translation
          .dy;
      final alpha = tester
          .widget<Opacity>(
            find.byKey(const ValueKey('sxxw-presentation-opacity')),
          )
          .opacity;
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(
        tester
            .widget<FractionalTranslation>(
              find.byKey(const ValueKey('sxxw-presentation-offset')),
            )
            .translation
            .dy,
        closeTo(offset, .0001),
      );
      expect(
        tester
            .widget<Opacity>(
              find.byKey(const ValueKey('sxxw-presentation-opacity')),
            )
            .opacity,
        closeTo(alpha, .0001),
      );
      expect(deliveries, 0);
      expect(disposed, isFalse);
      await tester.pumpAndSettle();
      expect((await result!).reason, SxxwDismissReason.back);
      expect(deliveries, 1);
      expect(disposed, isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'Reduce Motion during entry snaps visible and Navigator removal delivers hostRemoved once',
    (tester) async {
      final reduced = ValueNotifier(false);
      final handle = SxxwPresentationController<void>();
      var deliveries = 0;
      Future<SxxwDismissResult<void>>? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: _testTheme,
          builder: (context, child) => ValueListenableBuilder<bool>(
            valueListenable: reduced,
            builder: (_, value, _) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: value),
              child: child!,
            ),
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  result = showSxxwDialog<void>(
                    context: context,
                    controller: handle,
                    builder: (_, _) =>
                        const SxxwDialog(title: '内容', content: Text('正文')),
                  );
                  unawaited(result!.then((_) => deliveries++));
                },
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      reduced.value = true;
      await tester.pump();
      expect(
        tester
            .widget<Opacity>(
              find.byKey(const ValueKey('sxxw-presentation-opacity')),
            )
            .opacity,
        1,
      );
      expect(deliveries, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect((await result!).reason, SxxwDismissReason.hostRemoved);
      expect(deliveries, 1);
      expect(tester.binding.transientCallbackCount, 0);
      reduced.dispose();
    },
  );
}

class _Disposed extends StatefulWidget {
  const _Disposed({required this.onDispose});
  final VoidCallback onDispose;
  @override
  State<_Disposed> createState() => _DisposedState();
}

class _DisposedState extends State<_Disposed> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Text('正文');
}
