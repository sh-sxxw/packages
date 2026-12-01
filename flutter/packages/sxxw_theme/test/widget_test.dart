import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

void main() {
  testWidgets(
    'system brightness and theme updates preserve composition, focus and selection',
    (tester) async {
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.light;
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
      final controller = SxxwThemeController();
      final text = TextEditingController();
      final focus = FocusNode();
      var edits = 0;
      await tester.pumpWidget(
        _host(controller, text, focus, onChanged: (_) => edits++),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      const value = TextEditingValue(
        text: '中文a',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 2),
      );
      tester.testTextInput.updateEditingValue(value);
      await tester.pump();
      final count = edits;
      await controller.setMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(text.value, value);
      expect(focus.hasFocus, isTrue);
      expect(edits, count);
      expect(
        Theme.of(tester.element(find.byType(TextField))).brightness,
        Brightness.dark,
      );
      await controller.setMode(ThemeMode.system);
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(TextField))).brightness,
        Brightness.light,
      );
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(TextField))).brightness,
        Brightness.dark,
      );
      expect(text.value, value);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      text.dispose();
      focus.dispose();
    },
  );

  testWidgets(
    'native modal inherits local theme and host text scale and RTL remain intact',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = SxxwThemeController(
        initial: SxxwThemeSettings(mode: ThemeMode.light),
      );
      Brightness? dialogBrightness;
      await tester.pumpWidget(
        SxxwThemeScope(
          controller: controller,
          child: Builder(
            builder: (context) {
              final settings = SxxwThemeScope.of(context);
              return MaterialApp(
                theme: settings.lightTheme,
                darkTheme: settings.darkTheme,
                themeMode: settings.mode,
                home: MediaQuery(
                  data: const MediaQueryData(
                    size: Size(320, 720),
                    textScaler: TextScaler.linear(2),
                    disableAnimations: true,
                  ),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Theme(
                      data: SxxwTheme.darkTheme,
                      child: Builder(
                        builder: (context) => Scaffold(
                          body: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              const Text(
                                'طويل 中文 text',
                                key: ValueKey('scaled-label'),
                              ),
                              const TextField(
                                decoration: InputDecoration(
                                  labelText: 'عنوان طويل',
                                ),
                              ),
                              const SizedBox(height: 24),
                              FilledButton(
                                onPressed: () => showDialog<void>(
                                  context: context,
                                  builder: (context) {
                                    dialogBrightness = Theme.of(
                                      context,
                                    ).brightness;
                                    return AlertDialog(
                                      title: const Text('Local theme'),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(context).pop(),
                                          child: const Text('Close'),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                                child: const Text('Open'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final label = tester.element(find.byKey(const ValueKey('scaled-label')));
      expect(MediaQuery.textScalerOf(label).scale(14), 28);
      expect(MediaQuery.disableAnimationsOf(label), isTrue);
      expect(Directionality.of(label), TextDirection.rtl);
      expect(Theme.of(label).brightness, Brightness.dark);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(dialogBrightness, Brightness.dark);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Local theme'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );
}

Widget _host(
  SxxwThemeController controller,
  TextEditingController text,
  FocusNode focus, {
  ValueChanged<String>? onChanged,
}) => SxxwThemeScope(
  controller: controller,
  child: Builder(
    builder: (context) {
      final current = SxxwThemeScope.of(context);
      return MaterialApp(
        theme: current.lightTheme,
        darkTheme: current.darkTheme,
        themeMode: current.mode,
        home: Scaffold(
          body: TextField(
            controller: text,
            focusNode: focus,
            onChanged: onChanged,
          ),
        ),
      );
    },
  ),
);
