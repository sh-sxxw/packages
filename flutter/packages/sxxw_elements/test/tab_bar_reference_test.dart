import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

final _theme = SxxwTheme.lightTheme;
Widget _host(Widget child, {bool reduced = false, bool tickers = true}) =>
    MaterialApp(
      theme: _theme,
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: TickerMode(enabled: tickers, child: child),
        ),
      ),
    );
Finder _item(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first;
Border _underline(WidgetTester tester, String label) => tester
    .widgetList<DecoratedBox>(
      find.descendant(of: _item(label), matching: find.byType(DecoratedBox)),
    )
    .map((box) => box.decoration)
    .whereType<BoxDecoration>()
    .map((box) => box.border)
    .whereType<Border>()
    .firstWhere((border) => border.bottom.width == 2 && border.left.width == 0);

void main() {
  testWidgets(
    'focused unselected reveal stops at its target when motion is disabled mid-flight',
    (tester) async {
      for (final muteTicker in [false, true]) {
        for (final focused in [0, 7]) {
          final selected = focused == 0 ? 7 : 0;
          Widget tabs(bool stopMotion) => _host(
            SizedBox(
              width: 220,
              child: SxxwTabBar<int>(
                options: [
                  for (var i = 0; i < 8; i++)
                    SxxwOption(value: i, label: 'Option $i'),
                ],
                value: selected,
                onChanged: (_) {},
              ),
            ),
            reduced: stopMotion && !muteTicker,
            tickers: !(stopMotion && muteTicker),
          );
          await tester.pumpWidget(tabs(false));
          await tester.pumpAndSettle();
          final label = find.text('Option $focused');
          Focus.of(tester.element(label)).requestFocus();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 40));
          final scrollable = find.descendant(
            of: find.byType(SxxwTabBar<int>),
            matching: find.byType(Scrollable),
          );
          final position = tester.state<ScrollableState>(scrollable).position;
          expect(position.isScrollingNotifier.value, isTrue);
          await tester.pumpWidget(tabs(true));
          await tester.pump();
          final viewport = tester.getRect(scrollable),
              item = tester.getRect(_item('Option $focused'));
          expect(
            item.left,
            greaterThanOrEqualTo(viewport.left - .5),
            reason: 'focused=$focused mutedTicker=$muteTicker',
          );
          expect(
            item.right,
            lessThanOrEqualTo(viewport.right + .5),
            reason: 'focused=$focused mutedTicker=$muteTicker',
          );
          expect(position.isScrollingNotifier.value, isFalse);
          expect(
            tester.widget<SxxwTabBar<int>>(find.byType(SxxwTabBar<int>)).value,
            selected,
          );
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          expect(tester.binding.transientCallbackCount, 0);
        }
      }
    },
  );

  testWidgets(
    'reference underline spans the whole 48px item and disabled selection uses disabled role',
    (tester) async {
      await tester.pumpWidget(
        _host(
          SxxwTabBar<int>(
            options: const [
              SxxwOption(value: 0, label: 'A'),
              SxxwOption(value: 1, label: 'B', enabled: false),
            ],
            value: 1,
            onChanged: (_) {},
          ),
        ),
      );
      final visual = tester
          .widgetList<Container>(
            find.descendant(of: _item('B'), matching: find.byType(Container)),
          )
          .firstWhere((container) => container.decoration is BoxDecoration);
      final visualFinder = find.byWidget(visual);
      expect(tester.getSize(visualFinder).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(visualFinder).height, greaterThanOrEqualTo(48));
      expect(
        _underline(tester, 'B').bottom.color,
        _theme.extension<SxxwColors>()![SxxwColorToken.contentDisabled],
      );
      expect(_underline(tester, 'B').bottom.width, 2);
      expect(
        tester.getSize(visualFinder).width,
        greaterThan(tester.getSize(find.text('B')).width),
      );
    },
  );

  testWidgets(
    'selected visible tab preserves the user offset across rebuilds and theme inheritance',
    (tester) async {
      Widget tabs() => SizedBox(
        width: 240,
        child: SxxwTabBar<int>(
          options: [
            for (var i = 0; i < 8; i++)
              SxxwOption(value: i, label: 'Option $i'),
          ],
          value: 2,
          onChanged: (_) {},
        ),
      );
      await tester.pumpWidget(_host(tabs()));
      await tester.pumpAndSettle();
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      final target = tester.renderObject(find.text('Option 2'));
      final viewport = RenderAbstractViewport.of(target);
      final start = viewport.getOffsetToReveal(target, 0).offset;
      final end = viewport.getOffsetToReveal(target, 1).offset;
      final manual = ((start + end) / 2).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      position.jumpTo(manual);
      await tester.pump();
      await tester.pumpWidget(_host(tabs()));
      await tester.pumpAndSettle();
      expect(position.pixels, closeTo(manual, .1));
    },
  );

  testWidgets(
    'programmatic selected reveal never scrolls an ancestor page vertically',
    (tester) async {
      final vertical = ScrollController();
      var selected = 0;
      late StateSetter update;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return ListView(
                controller: vertical,
                children: [
                  const SizedBox(height: 800),
                  SxxwTabBar<int>(
                    options: [
                      for (var i = 0; i < 8; i++)
                        SxxwOption(value: i, label: 'Option $i'),
                    ],
                    value: selected,
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: 800),
                ],
              );
            },
          ),
        ),
      );
      vertical.jumpTo(300);
      await tester.pumpAndSettle();
      update(() => selected = 7);
      await tester.pumpAndSettle();
      expect(vertical.offset, 300);
      final horizontal = tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(SxxwTabBar<int>),
              matching: find.byType(Scrollable),
            ),
          )
          .position;
      expect(horizontal.pixels, greaterThan(0));
      await tester.pumpWidget(const SizedBox());
      vertical.dispose();
    },
  );

  testWidgets(
    'direction keys reveal focus, skip disabled items, and activation remains controlled',
    (tester) async {
      final selected = <int>[];
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 180,
            child: SxxwTabBar<int>(
              options: const [
                SxxwOption(value: 0, label: 'A'),
                SxxwOption(value: 1, label: 'Disabled', enabled: false),
                SxxwOption(value: 2, label: 'C'),
              ],
              value: 0,
              onChanged: selected.add,
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(selected, [2]);
      expect(
        tester.widget<SxxwTabBar<int>>(find.byType(SxxwTabBar<int>)).value,
        0,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'mid-transition Reduce Motion finishes underline immediately without replacing labels',
    (tester) async {
      final key = GlobalKey();
      Widget tabs(int selected, bool reduced) => _host(
        SxxwTabBar<int>(
          options: const [
            SxxwOption(value: 0, label: 'A'),
            SxxwOption(value: 1, label: 'B'),
          ],
          value: selected,
          onChanged: (_) {},
          key: key,
        ),
        reduced: reduced,
      );
      await tester.pumpWidget(tabs(0, false));
      final label = tester.element(find.text('B'));
      await tester.pumpWidget(tabs(1, false));
      await tester.pump(const Duration(milliseconds: 40));
      expect(
        _underline(tester, 'B').bottom.color.a,
        allOf(greaterThan(0), lessThan(1)),
      );
      await tester.pumpWidget(tabs(1, true));
      expect(_underline(tester, 'B').bottom.color.a, 1);
      expect(tester.element(find.text('B')), same(label));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );
}
