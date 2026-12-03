import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_elements_glass/sxxw_elements_glass.dart';
import 'package:sxxw_theme_catalog/elements_catalog.dart';

const components = [
  'button',
  'icon-button',
  'input',
  'search',
  'secure',
  'checkbox',
  'switch',
  'segmented',
  'card',
  'badge',
  'divider',
  'state',
  'skeleton',
  'progress',
  'dialog',
  'sheet',
  'menu',
  'app-bar',
  'tab-bar',
  'overlay',
];

void main() {
  testWidgets('all P1 pages contain real controls at narrow width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final component in [
      'p1-radio',
      'p1-mixed',
      'p1-slider',
      'p1-date',
      'p1-date-range',
      'p1-popup',
      'p1-tooltip',
      'p1-progress',
      'p1-count-badge',
      'p1-input-combinations',
    ]) {
      await tester.pumpWidget(
        ElementsCatalog(key: ValueKey(component), initialComponent: component),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        find.byKey(const ValueKey('elements-component-list')),
        findsOneWidget,
      );
      final scroll = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byKey(const ValueKey('elements-component-list')),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull, reason: component);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets(
    'P1 examples change host state and keep formatted input through theme',
    (tester) async {
      await tester.pumpWidget(
        const ElementsCatalog(initialComponent: 'p1-mixed'),
      );
      await tester.pumpAndSettle();
      final mixed = find.byType(SxxwMixedCheckbox);
      await tester.ensureVisible(mixed);
      await tester.tap(mixed);
      await tester.pumpAndSettle();
      expect(
        tester.widget<SxxwMixedCheckbox>(mixed).value,
        SxxwCheckState.unchecked,
      );
      await tester.pumpWidget(
        const ElementsCatalog(
          key: ValueKey('numeric'),
          initialComponent: 'p1-input-combinations',
        ),
      );
      await tester.pumpAndSettle();
      final input = find.descendant(
        of: find.byType(SxxwNumberInput),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(input);
      await tester.enterText(input, '12345.50');
      await tester.pumpAndSettle();
      final controller = tester.widget<TextField>(input).controller!;
      controller.selection = const TextSelection(
        baseOffset: 2,
        extentOffset: 6,
      );
      final before = controller.value;
      await tester.tap(find.byKey(const ValueKey('element-theme-toggle')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(input).controller, same(controller));
      expect(controller.value, before);
      expect(controller.text, '12,345.50');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'glass example opens from the catalog and keeps host selection, reselection and theme',
    (tester) async {
      await SxxwLiquidGlassTabBar.initialize();
      await tester.pumpWidget(
        const ElementsCatalog(initialComponent: 'liquid-glass-tab-bar'),
      );
      await tester.pumpAndSettle();
      final trigger = find.byKey(const ValueKey('element-open-liquid-glass'));
      await tester.ensureVisible(trigger);
      await tester.pumpAndSettle();
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(find.text('选中下标：0 · 再次选择：0 次'), findsOneWidget);
      final explore = find
          .descendant(
            of: find.byType(SxxwLiquidGlassTabBar),
            matching: find.byIcon(Icons.explore_outlined),
          )
          .hitTestable()
          .first;
      await tester.tap(explore);
      await tester.pumpAndSettle();
      expect(find.text('选中下标：1 · 再次选择：0 次'), findsOneWidget);
      await tester.tap(explore);
      await tester.pumpAndSettle();
      expect(find.text('选中下标：1 · 再次选择：1 次'), findsOneWidget);
      final next = find.text('程序化选择下一项');
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
      // ensureVisible moved the control to the top and recycled the earlier
      // result row; return to that row before asserting the visible host result.
      tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(ListView).last,
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text('选中下标：2 · 再次选择：1 次'), findsOneWidget);
      await tester.tap(find.byTooltip('切换明暗'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(SxxwLiquidGlassTabBar))).brightness,
        Brightness.dark,
      );
      expect(find.text('选中下标：2 · 再次选择：1 次'), findsOneWidget);
      await tester.tap(find.byTooltip('返回底栏说明'));
      await tester.pumpAndSettle();
      expect(trigger, findsOneWidget);
      expect(find.byType(SxxwLiquidGlassTabBar), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'motion preview applies its visible Reduce Motion control to both switch sizes',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const ElementsCatalog(initialComponent: 'switch'),
      );
      await tester.pumpAndSettle();
      expect(find.text('动效演示'), findsOneWidget);
      final medium = find.byKey(const ValueKey('element-switch-medium'));
      await tester.ensureVisible(medium);
      await tester.pump();
      await tester.tap(medium);
      await tester.pump(const Duration(milliseconds: 70));
      expect(tester.widget<SxxwSwitch>(medium).value, isTrue);
      expect(
        tester
            .widget<SxxwSwitch>(
              find.byKey(const ValueKey('element-switch-small')),
            )
            .value,
        isTrue,
      );
      final reduce = find.byWidgetPredicate(
        (widget) => widget is SxxwSwitch && widget.semanticLabel == '减弱动画',
      );
      await tester.ensureVisible(reduce);
      await tester.pump();
      await tester.tap(reduce);
      await tester.pump();
      expect(MediaQuery.disableAnimationsOf(tester.element(medium)), isTrue);
      expect(tester.widget<SxxwSwitch>(reduce).value, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'dialog preview reports readable Chinese cancel and confirmation separately',
    (tester) async {
      await tester.pumpWidget(
        const ElementsCatalog(initialComponent: 'dialog'),
      );
      await tester.pumpAndSettle();
      final trigger = find.byKey(const ValueKey('element-open-dialog'));
      await tester.ensureVisible(trigger);
      await tester.pumpAndSettle();
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('已取消'), findsOneWidget);
      expect(find.text('已确认'), findsNothing);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认'));
      await tester.pumpAndSettle();
      expect(find.text('已确认'), findsOneWidget);
      expect(find.text('已取消'), findsNothing);
    },
  );
  testWidgets('directory opens a real component page and returns to catalog', (
    tester,
  ) async {
    await tester.pumpWidget(const ElementsCatalog());
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('component-button')));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('elements-component-list')),
      findsOneWidget,
    );
    final action = find.byKey(const ValueKey('element-button-filled'));
    await tester.ensureVisible(action);
    await tester.pump();
    await tester.tap(action);
    await tester.pump();
    final list = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const ValueKey('elements-component-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    list.position.jumpTo(0);
    await tester.pump();
    expect(find.text('操作次数：1'), findsOneWidget);
    await tester.tap(find.byTooltip('返回组件目录'));
    await tester.pump();
    expect(find.byKey(const ValueKey('elements-directory')), findsOneWidget);
  });

  testWidgets('every P0 component page lays out with real previews', (
    tester,
  ) async {
    for (final component in components) {
      await tester.pumpWidget(
        ElementsCatalog(key: ValueKey(component), initialComponent: component),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const ValueKey('elements-component-list')),
        findsOneWidget,
      );
      final scroll = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byKey(const ValueKey('elements-component-list')),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: component);
    }
  });

  testWidgets('preview theme toggle retains input and renders a dark frame', (
    tester,
  ) async {
    await tester.pumpWidget(const ElementsCatalog(initialComponent: 'input'));
    await tester.pump();
    final input = find.descendant(
      of: find.byKey(const ValueKey('element-input')),
      matching: find.byType(TextField),
    );
    await tester.enterText(input, '中文内容保留');
    final controller = tester.widget<TextField>(input).controller!;
    controller.selection = const TextSelection(baseOffset: 1, extentOffset: 4);
    final before = controller.value;
    await tester.tap(find.byKey(const ValueKey('element-theme-toggle')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<TextField>(input).controller, same(controller));
    expect(controller.value, before);
    expect(Theme.of(tester.element(input)).brightness, Brightness.dark);
  });

  testWidgets('desktop has a 220 sidebar and component selection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ElementsCatalog());
    await tester.pump();
    expect(find.byType(Drawer), findsNothing);
    await tester.tap(find.text('Button 按钮').first);
    await tester.pump();
    expect(find.byKey(const ValueKey('element-button-filled')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
