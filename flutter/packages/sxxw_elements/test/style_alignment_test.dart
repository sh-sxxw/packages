import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

Widget _host(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? SxxwTheme.lightTheme,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets(
    'IconButton primary recipe overrides native secondary while scope and call-site styles win',
    (tester) async {
      final base =
          SxxwTheme.build(
            Brightness.light,
            settings: SxxwThemeSettings(
              lightColors: {
                SxxwColorToken.contentPrimary: Colors.red,
                SxxwColorToken.contentSecondary: Colors.green,
                SxxwColorToken.contentDisabled: Colors.grey,
              },
              scalars: {'spacing.s8': 10, 'control.iconSize': 26},
            ),
          ).copyWith(
            iconButtonTheme: const IconButtonThemeData(
              style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(Colors.green),
              ),
            ),
          );
      Widget button({ButtonStyle? style, bool enabled = true}) =>
          SxxwIconButton(
            icon: const Icon(Icons.close),
            semanticLabel: '关闭',
            enabled: enabled,
            style: style,
            onPressed: () {},
          );
      await tester.pumpWidget(_host(button(), theme: base));
      await tester.pumpAndSettle();
      var native = tester.widget<IconButton>(find.byType(IconButton));
      expect(
        IconTheme.of(tester.element(find.byIcon(Icons.close))).color,
        Colors.red,
      );
      expect(native.style!.padding!.resolve({}), const EdgeInsets.all(10));
      expect(native.style!.iconSize!.resolve({}), 26);
      expect(
        tester.getSize(find.byType(SxxwIconButton)).shortestSide,
        greaterThanOrEqualTo(48),
      );
      final scoped = base.copyWith(
        extensions: [
          ...base.extensions.values,
          const SxxwElementsTheme(
            iconButton: ButtonStyle(
              foregroundColor: WidgetStatePropertyAll(Colors.purple),
              padding: WidgetStatePropertyAll(EdgeInsets.all(14)),
              iconSize: WidgetStatePropertyAll(30),
            ),
          ),
        ],
      );
      await tester.pumpWidget(_host(button(), theme: scoped));
      await tester.pumpAndSettle();
      native = tester.widget<IconButton>(find.byType(IconButton));
      expect(native.style!.foregroundColor!.resolve({}), Colors.purple);
      expect(native.style!.padding!.resolve({}), const EdgeInsets.all(14));
      expect(native.style!.iconSize!.resolve({}), 30);
      await tester.pumpWidget(
        _host(
          button(
            style: const ButtonStyle(
              foregroundColor: WidgetStatePropertyAll(Colors.black),
              padding: WidgetStatePropertyAll(EdgeInsets.all(6)),
              iconSize: WidgetStatePropertyAll(18),
            ),
          ),
          theme: scoped,
        ),
      );
      await tester.pumpAndSettle();
      native = tester.widget<IconButton>(find.byType(IconButton));
      expect(native.style!.foregroundColor!.resolve({}), Colors.black);
      expect(native.style!.padding!.resolve({}), const EdgeInsets.all(6));
      expect(native.style!.iconSize!.resolve({}), 18);
      await tester.pumpWidget(_host(button(enabled: false), theme: base));
      await tester.pumpAndSettle();
      expect(
        IconTheme.of(tester.element(find.byIcon(Icons.close))).color,
        Colors.grey,
      );
    },
  );

  testWidgets(
    'Card stays borderless by default and preserves an explicit host border',
    (tester) async {
      Material cardMaterial() => tester.widget<Material>(
        find
            .descendant(
              of: find.byType(SxxwCard),
              matching: find.byType(Material),
            )
            .first,
      );
      await tester.pumpWidget(_host(const SxxwCard(child: Text('内容'))));
      expect(
        (cardMaterial().shape! as RoundedRectangleBorder).side,
        BorderSide.none,
      );
      const side = BorderSide(color: Colors.red, width: 2);
      await tester.pumpWidget(
        _host(const SxxwCard(border: side, child: Text('内容'))),
      );
      expect((cardMaterial().shape! as RoundedRectangleBorder).side, side);
    },
  );

  testWidgets(
    'clear action is present only for editable focused nonempty input and emits once',
    (tester) async {
      final controller = TextEditingController(text: '中文123'),
          focus = FocusNode();
      var changed = 0, cleared = 0;
      Widget input({bool enabled = true, bool readOnly = false}) => _host(
        SizedBox(
          width: 280,
          child: SxxwInput(
            controller: controller,
            focusNode: focus,
            clearable: true,
            clearLabel: '清除',
            enabled: enabled,
            readOnly: readOnly,
            onChanged: (_) => changed++,
            onCleared: () => cleared++,
          ),
        ),
      );
      await tester.pumpWidget(input());
      expect(find.byTooltip('清除'), findsNothing);
      focus.requestFocus();
      await tester.pump();
      expect(find.byTooltip('清除'), findsOneWidget);
      focus.unfocus();
      await tester.pump();
      expect(find.byTooltip('清除'), findsNothing);
      focus.requestFocus();
      await tester.pumpWidget(input(readOnly: true));
      expect(find.byTooltip('清除'), findsNothing);
      await tester.pumpWidget(input(enabled: false));
      expect(find.byTooltip('清除'), findsNothing);
      await tester.pumpWidget(input());
      focus.requestFocus();
      await tester.pump();
      expect(find.byTooltip('清除'), findsOneWidget);
      controller.clear();
      await tester.pump();
      expect(find.byTooltip('清除'), findsNothing);
      controller.text = '再次输入';
      await tester.pump();
      expect(find.byTooltip('清除'), findsOneWidget);
      expect(changed, 0);
      expect(cleared, 0);
      await tester.tap(find.byTooltip('清除'));
      await tester.pump();
      expect(controller.text, '');
      expect(changed, 1);
      expect(cleared, 1);
      expect(find.byTooltip('清除'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      focus.dispose();
    },
  );

  testWidgets(
    'Input visual gaps are 8, horizontal text padding 12 and surface 40 inside the independent 48 target',
    (tester) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 280,
            child: SxxwInput(initialValue: '内容', label: '名称', helper: '说明'),
          ),
        ),
      );
      final surface = tester.getRect(
        find.byKey(const ValueKey('sxxw-input-surface')),
      );
      final target = tester.getRect(find.byType(TextField));
      final label = tester.getRect(find.text('名称')),
          helper = tester.getRect(find.text('说明'));
      final editor = tester.getRect(find.byType(EditableText));
      expect(surface.height, 40);
      expect(target.height, 48);
      expect(surface.top - label.bottom, closeTo(8, .01));
      expect(helper.top - surface.bottom, closeTo(8, .01));
      expect(editor.left - surface.left, closeTo(12, .01));
      expect(surface.right - editor.right, closeTo(12, .01));
    },
  );

  testWidgets(
    'Segmented consumes outline and separate normal and ghost hover roles',
    (tester) async {
      final theme = SxxwTheme.build(
        Brightness.light,
        settings: SxxwThemeSettings(
          lightComponents: {
            SxxwComponentColorToken.segmentedOutline: Colors.red,
            SxxwComponentColorToken.segmentedHoverForeground: Colors.green,
            SxxwComponentColorToken.segmentedGhostHoverForeground: Colors.blue,
            SxxwComponentColorToken.segmentedHoverBackground: Colors.yellow,
          },
        ),
      );
      Widget segments() => _host(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final variant in [
              SxxwSegmentedVariant.brand,
              SxxwSegmentedVariant.ghost,
            ])
              SxxwSegmented<int>(
                key: ValueKey(variant),
                variant: variant,
                options: const [
                  SxxwOption(value: 0, label: 'A'),
                  SxxwOption(value: 1, label: 'B'),
                ],
                value: 0,
                onChanged: (_) {},
              ),
          ],
        ),
        theme: theme,
      );
      await tester.pumpWidget(segments());
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).border is Border &&
              ((widget.decoration! as BoxDecoration).border! as Border)
                      .top
                      .color ==
                  Colors.red,
        ),
        findsOneWidget,
      );
      final mouse = await tester.createGesture(
        kind: ui.PointerDeviceKind.mouse,
      );
      await mouse.addPointer();
      for (final variant in [
        SxxwSegmentedVariant.brand,
        SxxwSegmentedVariant.ghost,
      ]) {
        final label = find.descendant(
          of: find.byKey(ValueKey(variant)),
          matching: find.text('B'),
        );
        await mouse.moveTo(tester.getCenter(label));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          DefaultTextStyle.of(tester.element(label)).style.color,
          variant == SxxwSegmentedVariant.ghost ? Colors.blue : Colors.green,
        );
      }
      await mouse.removePointer();
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
