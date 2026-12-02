import 'package:flutter/material.dart';
import 'dart:ui' show CheckedState, SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

Widget host(
  Widget child, {
  ThemeData? theme,
  double scale = 1,
  TextDirection direction = TextDirection.ltr,
}) => MaterialApp(
  theme: theme ?? SxxwTheme.lightTheme,
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
    child: Directionality(
      textDirection: direction,
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

void main() {
  testWidgets(
    'button size nominal font grade chooses body or heading with explicit weight precedence',
    (tester) async {
      Widget buttons() => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final size in SxxwControlSize.values)
            SxxwButton(size: size, onPressed: () {}, child: Text(size.name)),
        ],
      );
      await tester.pumpWidget(host(buttons()));
      var styles = tester
          .widgetList<FilledButton>(find.byType(FilledButton))
          .map((b) => b.style!.textStyle!.resolve({})!)
          .toList();
      expect(styles.map((s) => s.fontWeight), [
        FontWeight.w400,
        FontWeight.w400,
        FontWeight.w400,
        FontWeight.w400,
        FontWeight.w500,
      ]);

      final custom = SxxwTheme.build(
        Brightness.light,
        settings: SxxwThemeSettings(
          scalars: {
            'font.weight.body': 600,
            'font.weight.heading': 800,
            'font.size.s12': 19,
          },
        ),
      );
      await tester.pumpWidget(host(buttons(), theme: custom));
      await tester.pumpAndSettle();
      styles = tester
          .widgetList<FilledButton>(find.byType(FilledButton))
          .map((b) => b.style!.textStyle!.resolve({})!)
          .toList();
      expect(styles.map((s) => s.fontWeight), [
        FontWeight.w600,
        FontWeight.w600,
        FontWeight.w600,
        FontWeight.w600,
        FontWeight.w800,
      ]);
      expect(
        styles.first.fontSize,
        19,
      ); // Grade is nominal 12, not overridden size 19.

      final scoped = custom.copyWith(
        extensions: [
          ...custom.extensions.values,
          const SxxwElementsTheme(
            filledButton: ButtonStyle(
              textStyle: WidgetStatePropertyAll(
                TextStyle(fontWeight: FontWeight.w300),
              ),
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        host(
          SxxwButton(
            size: SxxwControlSize.extraLarge,
            onPressed: () {},
            child: const Text('scope'),
          ),
          theme: scoped,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byType(FilledButton))
            .style!
            .textStyle!
            .resolve({})!
            .fontWeight,
        FontWeight.w300,
      );
      await tester.pumpWidget(
        host(
          SxxwButton(
            size: SxxwControlSize.extraLarge,
            onPressed: () {},
            style: const ButtonStyle(
              textStyle: WidgetStatePropertyAll(
                TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            child: const Text('local'),
          ),
          theme: scoped,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byType(FilledButton))
            .style!
            .textStyle!
            .resolve({})!
            .fontWeight,
        FontWeight.w900,
      );

      final native = custom.copyWith(
        filledButtonTheme: const FilledButtonThemeData(
          style: ButtonStyle(
            textStyle: WidgetStatePropertyAll(
              TextStyle(fontWeight: FontWeight.w200),
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        host(
          SxxwButton(onPressed: () {}, child: const Text('no size')),
          theme: native,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byType(FilledButton))
            .style!
            .textStyle!
            .resolve({})!
            .fontWeight,
        FontWeight.w200,
      );
    },
  );
  testWidgets(
    'disabled input blocks editing and clear while retaining the host value',
    (tester) async {
      final controller = TextEditingController(text: '保持内容');
      var changes = 0;
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 280,
            child: SxxwInput(
              controller: controller,
              label: '禁用输入',
              enabled: false,
              clearable: true,
              onChanged: (_) => changes++,
            ),
          ),
        ),
      );
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.enabled, isFalse);
      expect(find.byType(IconButton), findsNothing);
      expect(
        tester
            .widget<Opacity>(
              find
                  .descendant(
                    of: find.byType(SxxwInput),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        .5,
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(controller.text, '保持内容');
      expect(changes, 0);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );
  testWidgets(
    'explicit size consumes overridden theme font and spacing tokens',
    (tester) async {
      final theme = SxxwTheme.build(
        Brightness.light,
        settings: SxxwThemeSettings(
          scalars: {'font.size.s12': 19, 'spacing.s8': 23},
        ),
      );
      await tester.pumpWidget(
        host(
          SxxwButton(
            size: SxxwControlSize.xs,
            onPressed: () {},
            child: const Text('覆盖配方'),
          ),
          theme: theme,
        ),
      );
      final style = tester
          .widget<FilledButton>(find.byType(FilledButton))
          .style!;
      expect(style.textStyle!.resolve({})!.fontSize, 19);
      expect(style.padding!.resolve({})!.resolve(TextDirection.ltr).left, 23);
      expect(
        tester.getSize(find.byType(SxxwButton)).height,
        greaterThanOrEqualTo(48),
      );
    },
  );

  testWidgets(
    'input label belongs to its editable semantics; segmented exposes activation',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 280,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SxxwInput(label: '内容名称', hint: '提示'),
                SxxwSegmented<int>(
                  options: const [SxxwOption(value: 1, label: '选项一')],
                  value: 1,
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(TextField)).label,
        contains('内容名称'),
      );
      final segment = find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == '选项一',
      );
      expect(
        tester
            .getSemantics(segment)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      semantics.dispose();
    },
  );

  testWidgets('skeleton group shares one clock and reduced motion stops it', (
    tester,
  ) async {
    Widget group(bool reduced) => host(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: const SxxwSkeletonGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SxxwSkeleton(width: 100),
              SxxwSkeleton(width: 120),
              SxxwSkeleton(width: 140),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(group(false));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.binding.transientCallbackCount, 1);
    await tester.pumpWidget(group(true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.binding.transientCallbackCount, 0);
  });
  testWidgets(
    'button loading keeps label and geometry and blocks user action',
    (tester) async {
      var count = 0;
      Widget button(bool loading, bool enabled) => SxxwButton(
        loading: loading,
        enabled: enabled,
        onPressed: () => count++,
        child: const Text('保存内容'),
      );
      await tester.pumpWidget(host(button(false, true)));
      final before = tester.getSize(find.byType(FilledButton));
      await tester.tap(find.text('保存内容'));
      expect(count, 1);
      await tester.pumpWidget(host(button(true, true)));
      await tester.pump();
      expect(tester.getSize(find.byType(FilledButton)), before);
      expect(
        tester.getSemantics(find.byType(FilledButton)).label,
        contains('保存内容'),
      );
      await tester.tap(find.byType(FilledButton));
      await tester.pumpWidget(host(button(false, false)));
      await tester.tap(find.byType(FilledButton));
      expect(count, 1);
    },
  );

  testWidgets('tonal uses its role; local style then size then scope wins', (
    tester,
  ) async {
    final scope = SxxwTheme.lightTheme.copyWith(
      extensions: [
        ...SxxwTheme.lightTheme.extensions.values,
        const SxxwElementsTheme(
          tonalButton: ButtonStyle(
            foregroundColor: WidgetStatePropertyAll(Colors.green),
            minimumSize: WidgetStatePropertyAll(Size(88, 70)),
            textStyle: WidgetStatePropertyAll(
              TextStyle(
                fontFamily: 'ScopeFont',
                fontWeight: FontWeight.w700,
                fontSize: 30,
              ),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      host(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SxxwButton(onPressed: () {}, child: const Text('filled')),
            SxxwButton(
              onPressed: () {},
              variant: SxxwButtonVariant.tonal,
              size: SxxwControlSize.small,
              child: const Text('tonal'),
            ),
          ],
        ),
        theme: scope,
      ),
    );
    final buttons = tester
        .widgetList<FilledButton>(find.byType(FilledButton))
        .toList();
    expect(
      buttons[0].style!.backgroundColor!.resolve({}),
      isNot(buttons[1].style!.backgroundColor!.resolve({})),
    );
    expect(buttons[1].style!.minimumSize!.resolve({})!.height, 32);
    expect(buttons[1].style!.foregroundColor!.resolve({}), Colors.green);
    expect(buttons[1].style!.textStyle!.resolve({})!.fontFamily, 'ScopeFont');
    expect(
      buttons[1].style!.textStyle!.resolve({})!.fontWeight,
      FontWeight.w700,
    );
    expect(buttons[1].style!.textStyle!.resolve({})!.fontSize, 12);
    await tester.pumpWidget(
      host(
        SxxwButton(
          onPressed: () {},
          variant: SxxwButtonVariant.tonal,
          size: SxxwControlSize.small,
          style: const ButtonStyle(
            minimumSize: WidgetStatePropertyAll(Size(90, 65)),
            textStyle: WidgetStatePropertyAll(
              TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          child: const Text('local'),
        ),
        theme: scope,
      ),
    );
    expect(
      tester
          .widget<FilledButton>(find.byType(FilledButton))
          .style!
          .minimumSize!
          .resolve({})!
          .height,
      65,
    );
    final local = tester
        .widget<FilledButton>(find.byType(FilledButton))
        .style!
        .textStyle!
        .resolve({})!;
    expect(local.fontSize, 16);
    expect(local.fontWeight, FontWeight.w800);
    expect(local.fontFamily, 'ScopeFont');
  });

  testWidgets(
    'input preserves composing selection and host ownership across theme updates',
    (tester) async {
      final controller = TextEditingController();
      final focus = FocusNode();
      var events = 0;
      Widget input() => SizedBox(
        width: 280,
        child: SxxwInput(
          controller: controller,
          focusNode: focus,
          label: '输入',
          onChanged: (_) => events++,
        ),
      );
      await tester.pumpWidget(host(input()));
      await tester.tap(find.byType(TextField));
      final value = const TextEditingValue(
        text: '中文主题',
        selection: TextSelection(baseOffset: 1, extentOffset: 3),
        composing: TextRange(start: 0, end: 2),
      );
      controller.value = value;
      await tester.pumpWidget(host(input(), theme: SxxwTheme.darkTheme));
      await tester.pump();
      expect(controller.value, value);
      expect(focus.hasFocus, isTrue);
      expect(events, 0);
      expect(
        tester.getSize(find.byKey(const ValueKey('sxxw-input-surface'))).height,
        40,
      );
      await tester.pumpWidget(const SizedBox());
      controller.text = 'host still owns this';
      focus.requestFocus();
      controller.dispose();
      focus.dispose();
    },
  );

  testWidgets(
    'input replacement adopts new controller and clear reports once',
    (tester) async {
      final first = TextEditingController(text: '甲');
      final second = TextEditingController(text: '乙');
      var changes = 0, clears = 0;
      Widget input(TextEditingController c, {bool readOnly = false}) =>
          SizedBox(
            width: 280,
            child: SxxwInput(
              controller: c,
              readOnly: readOnly,
              clearable: true,
              clearLabel: '清除',
              onChanged: (_) => changes++,
              onCleared: () => clears++,
            ),
          );
      await tester.pumpWidget(host(input(first)));
      await tester.pumpWidget(host(input(second)));
      expect(find.text('乙'), findsOneWidget);
      expect(find.byTooltip('清除'), findsNothing);
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.tap(find.byTooltip('清除'));
      await tester.pump();
      expect(second.text, '');
      expect(first.text, '甲');
      expect(changes, 1);
      expect(clears, 1);
      second.text = '只读';
      await tester.pumpWidget(host(input(second, readOnly: true)));
      expect(find.byTooltip('清除'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      first.dispose();
      second.dispose();
    },
  );

  testWidgets(
    'secure controlled visibility retains editing value, focus and blocks readonly',
    (tester) async {
      final controller = TextEditingController(text: '安全中文');
      final focus = FocusNode();
      var obscured = true, textEvents = 0, visibilityEvents = 0;
      var readOnly = false;
      late StateSetter update;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return SizedBox(
                width: 280,
                child: SxxwSecureInput(
                  controller: controller,
                  focusNode: focus,
                  showTextLabel: '显示内容',
                  hideTextLabel: '隐藏内容',
                  obscured: obscured,
                  readOnly: readOnly,
                  onChanged: (_) => textEvents++,
                  onObscuredChanged: (next) {
                    visibilityEvents++;
                    setState(() => obscured = next);
                  },
                ),
              );
            },
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      controller.selection = const TextSelection(
        baseOffset: 1,
        extentOffset: 3,
      );
      final value = controller.value;
      await tester.tap(find.byTooltip('显示内容'));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isFalse,
      );
      expect(controller.value, value);
      expect(focus.hasFocus, isTrue);
      expect(textEvents, 0);
      expect(visibilityEvents, 1);
      update(() => readOnly = true);
      await tester.pump();
      await tester.tap(find.byTooltip('隐藏内容'));
      expect(visibilityEvents, 1);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      focus.dispose();
    },
  );

  testWidgets('search submits raw untrimmed text only on explicit submit', (
    tester,
  ) async {
    final values = <String>[];
    await tester.pumpWidget(
      host(
        SizedBox(width: 280, child: SxxwSearchInput(onSubmitted: values.add)),
      ),
    );
    await tester.enterText(find.byType(TextField), '  中文  ');
    expect(values, isEmpty);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(values, ['  中文  ']);
  });

  testWidgets(
    'checkbox label, keyboard and semantics send one controlled event',
    (tester) async {
      var calls = 0;
      final focus = FocusNode();
      await tester.pumpWidget(
        host(
          SxxwCheckbox(
            value: false,
            label: '允许提醒',
            focusNode: focus,
            onChanged: (_) => calls++,
          ),
        ),
      );
      await tester.tap(find.text('允许提醒'));
      await tester.pump();
      expect(calls, 1);
      expect(
        tester
            .getSemantics(find.byType(SxxwCheckbox))
            .getSemanticsData()
            .flagsCollection
            .isChecked,
        CheckedState.isFalse,
      );
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(calls, 2);
      await tester.pumpWidget(
        host(
          SxxwCheckbox(
            value: false,
            label: '允许提醒',
            enabled: false,
            onChanged: (_) => calls++,
          ),
        ),
      );
      await tester.tap(find.text('允许提醒'));
      expect(calls, 2);
      await tester.pumpWidget(const SizedBox());
      focus.dispose();
    },
  );

  testWidgets(
    'switch has independent 48 target, two visual geometries and controlled value',
    (tester) async {
      var calls = 0;
      for (final size in SxxwSwitchSize.values) {
        await tester.pumpWidget(
          host(
            SxxwSwitch(
              value: true,
              size: size,
              semanticLabel: '提醒',
              onChanged: (_) => calls++,
            ),
          ),
        );
        expect(tester.getSize(find.byType(SxxwSwitch)), const Size(48, 48));
        expect(
          tester.getSize(find.byKey(ValueKey(size))).width,
          size == SxxwSwitchSize.small ? 28 : 40,
        );
        await tester.tap(find.byType(SxxwSwitch));
        await tester.pump();
        expect(
          tester.widget<SxxwSwitch>(find.byType(SxxwSwitch)).value,
          isTrue,
        );
      }
      expect(calls, 2);
      await tester.pumpWidget(
        host(
          SxxwSwitch(
            value: false,
            enabled: false,
            semanticLabel: '提醒',
            onChanged: (_) => calls++,
          ),
        ),
      );
      await tester.tap(find.byType(SxxwSwitch));
      expect(calls, 2);
    },
  );

  test(
    'option values remain typed and duplicate values are rejected in public constructors',
    () {
      const options = [
        SxxwOption(value: 1, label: '一'),
        SxxwOption(value: 1, label: '重复'),
      ];
      expect(
        () => SxxwSegmented<int>(options: options, value: 1, onChanged: (_) {}),
        throwsArgumentError,
      );
      expect(
        () => SxxwTabBar<int>(options: options, value: 1, onChanged: (_) {}),
        throwsArgumentError,
      );
      expect(
        () => SxxwMenu<int>(
          options: options,
          semanticLabel: '菜单',
          onSelected: (_) {},
        ),
        throwsArgumentError,
      );
      expect(
        () => SxxwDismissResult<int>.dismissed(SxxwDismissReason.confirmed),
        throwsArgumentError,
      );
    },
  );

  testWidgets(
    'segmented distinguishes selection/reselection and never repairs missing values',
    (tester) async {
      final changes = <int>[], reselects = <int>[];
      final options = [
        const SxxwOption(value: 1, label: '一'),
        const SxxwOption(value: 2, label: '二'),
        const SxxwOption(value: 3, label: '禁用', enabled: false),
      ];
      await tester.pumpWidget(
        host(
          SxxwSegmented<int>(
            options: options,
            value: 1,
            onChanged: changes.add,
            onReselect: reselects.add,
          ),
        ),
      );
      await tester.tap(find.text('一'));
      await tester.tap(find.text('二'));
      await tester.tap(find.text('禁用'));
      expect(changes, [2]);
      expect(reselects, [1]);
      await tester.pumpWidget(
        host(
          SxxwSegmented<int>(
            options: options,
            value: 99,
            onChanged: changes.add,
          ),
        ),
      );
      expect(
        tester
            .widgetList<Semantics>(find.byType(Semantics))
            .where((s) => s.properties.selected == true),
        isEmpty,
      );
      expect(changes, [2]);
      await tester.pumpWidget(
        host(SxxwSegmented<int>(options: [], value: 1, onChanged: changes.add)),
      );
      expect(tester.getSize(find.byType(SxxwSegmented<int>)), Size.zero);
    },
  );

  testWidgets(
    'tab bar has no implicit first value; changes and reselects remain separate',
    (tester) async {
      var changed = 0, reselected = 0;
      final options = [
        const SxxwOption(value: 1, label: '全部'),
        const SxxwOption(value: 2, label: '收藏'),
      ];
      Widget tabs(int? value) => SxxwTabBar<int>(
        options: options,
        value: value,
        onChanged: (_) => changed++,
        onReselect: (_) => reselected++,
      );
      await tester.pumpWidget(host(tabs(1)));
      await tester.tap(find.text('全部'));
      await tester.tap(find.text('收藏'));
      expect(changed, 1);
      expect(reselected, 1);
      await tester.pumpWidget(host(tabs(null)));
      expect(
        tester
            .widgetList<Semantics>(find.byType(Semantics))
            .where((s) => s.properties.selected == true),
        isEmpty,
      );
      expect(changed, 1);
    },
  );

  testWidgets(
    'menu cannot open empty/all-disabled lists; cancel does not select',
    (tester) async {
      var selections = 0, cancellations = 0;
      Widget menu(List<SxxwOption<int>> options) => SxxwMenu<int>(
        options: options,
        semanticLabel: '更多',
        onSelected: (_) => selections++,
        onCancelled: () => cancellations++,
      );
      await tester.pumpWidget(host(menu([])));
      await tester.tap(find.byTooltip('更多'));
      await tester.pump();
      expect(find.byType(MenuItemButton), findsNothing);
      await tester.pumpWidget(
        host(menu([const SxxwOption(value: 1, label: '禁用', enabled: false)])),
      );
      await tester.tap(find.byTooltip('更多'));
      await tester.pump();
      expect(find.byType(MenuItemButton), findsNothing);
      await tester.pumpWidget(
        host(menu([const SxxwOption(value: 1, label: '选择')])),
      );
      await tester.tap(find.byTooltip('更多'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(selections, 0);
      expect(cancellations, 1);
    },
  );

  testWidgets(
    'skeleton retains content State and isolates hit, semantics and focus',
    (tester) async {
      var loading = false;
      var count = 0;
      late StateSetter update;
      final key = GlobalKey();
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return SxxwSkeletonView(
                loading: loading,
                skeleton: const SizedBox(
                  width: 120,
                  height: 48,
                  child: SxxwSkeleton(),
                ),
                child: StatefulBuilder(
                  key: key,
                  builder: (context, local) => TextButton(
                    onPressed: () => local(() => count++),
                    child: Text('内容 $count'),
                  ),
                ),
              );
            },
          ),
        ),
      );
      final element = key.currentContext;
      await tester.tap(find.text('内容 0'));
      await tester.pump();
      expect(count, 1);
      update(() => loading = true);
      await tester.pump();
      await tester.tapAt(tester.getCenter(find.byType(SxxwSkeletonView)));
      await tester.pump();
      expect(count, 1);
      expect(find.text('内容 1'), findsNothing);
      expect(
        tester.getSemantics(find.byType(SxxwSkeletonView)).label,
        isNot(contains('内容')),
      );
      update(() => loading = false);
      await tester.pump();
      expect(key.currentContext, same(element));
      expect(find.text('内容 1'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets(
    'reduced motion progress is static; card divider and all status tones layout',
    (tester) async {
      await tester.pumpWidget(
        host(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: SxxwCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SxxwProgress(semanticLabel: '正在加载'),
                  const SxxwDivider(),
                  for (final tone in SxxwStatusTone.values)
                    SxxwBadge(label: tone.name, tone: tone),
                  const SxxwEmpty(title: '暂无内容', description: '内容由宿主提供'),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'overlay does not dismiss itself and foreground is a separate hit target',
    (tester) async {
      var background = 0, foreground = 0;
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 200,
            height: 200,
            child: SxxwLayerStack(
              fit: StackFit.expand,
              children: [
                const SxxwLayerChild(
                  layer: SxxwLayer.base,
                  child: ColoredBox(color: Colors.white),
                ),
                SxxwLayerChild(
                  layer: SxxwLayer.overlay,
                  child: SxxwOverlay(
                    onBackgroundTap: () => background++,
                    backgroundLabel: '背景请求',
                  ),
                ),
                SxxwLayerChild(
                  layer: SxxwLayer.modal,
                  child: Center(
                    child: SxxwCard(
                      child: TextButton(
                        onPressed: () => foreground++,
                        child: const Text('前景'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('前景'));
      expect(foreground, 1);
      expect(background, 0);
      final area = tester.getRect(find.byType(SxxwLayerStack));
      await tester.tapAt(area.topLeft + const Offset(5, 5));
      expect(background, 1);
      expect(find.byType(SxxwOverlay), findsOneWidget);
    },
  );

  testWidgets('320 width, large text and RTL keep controls usable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      host(
        SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                const SxxwInput(label: '很长的输入名称', helper: '说明可以自然换行'),
                SxxwCheckbox(
                  value: true,
                  label: '很长的可访问标签不会把方框挤出屏幕',
                  onChanged: (_) {},
                ),
                SxxwSegmented<int>(
                  size: SxxwSegmentedSize.medium,
                  options: const [
                    SxxwOption(value: 1, label: '全部内容'),
                    SxxwOption(value: 2, label: '已保存内容'),
                  ],
                  value: 1,
                  onChanged: (_) {},
                ),
                SxxwTabBar<int>(
                  isScrollable: false,
                  options: const [
                    SxxwOption(value: 1, label: '全部内容'),
                    SxxwOption(value: 2, label: '已保存内容'),
                  ],
                  value: 1,
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        ),
        scale: 2,
        direction: TextDirection.rtl,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
