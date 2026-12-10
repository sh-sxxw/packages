import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

void main() {
  for (final changeSeparators in [false, true]) {
    testWidgets(
      changeSeparators
          ? 'changing number separators can notify an ancestor controller listener'
          : 'initial number formatting can notify an ancestor controller listener',
      (tester) async {
        final controller = TextEditingController.fromValue(
          TextEditingValue(
            text: changeSeparators ? '1,234.56' : '1234.56',
            selection: TextSelection(
              baseOffset: changeSeparators ? 6 : 5,
              extentOffset: changeSeparators ? 2 : 1,
              isDirectional: true,
            ),
          ),
        );
        final format = ValueNotifier(SxxwInputNumberFormat());
        final requests = <String>[];
        addTearDown(controller.dispose);
        addTearDown(format.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: SxxwTheme.lightTheme,
            home: Scaffold(
              body: ValueListenableBuilder(
                valueListenable: controller,
                builder: (context, value, child) =>
                    Column(children: [Text('Host: ${value.text}'), child!]),
                child: ValueListenableBuilder(
                  valueListenable: format,
                  builder: (context, value, child) => SxxwNumberInput(
                    controller: controller,
                    numberFormat: value,
                    onChanged: requests.add,
                  ),
                ),
              ),
            ),
          ),
        );
        final editor = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        if (changeSeparators) {
          format.value = SxxwInputNumberFormat(
            groupSeparator: '.',
            decimalSeparator: ',',
          );
        }
        await tester.pumpAndSettle();

        final expected = changeSeparators ? '1.234,56' : '1,234.56';
        expect(tester.takeException(), isNull);
        expect(find.text('Host: $expected'), findsOneWidget);
        expect(controller.text, expected);
        expect(
          controller.selection,
          const TextSelection(
            baseOffset: 6,
            extentOffset: 2,
            isDirectional: true,
          ),
        );
        expect(requests, isEmpty);
        expect(
          tester.state<EditableTextState>(find.byType(EditableText)),
          same(editor),
        );
      },
    );
  }

  for (final replaceText in [false, true]) {
    testWidgets(
      replaceText
          ? 'host replacement uses the newly built number separators'
          : 'host selection change retains the value during separator migration',
      (tester) async {
        final controller = TextEditingController(text: '1,234.56');
        final format = ValueNotifier(SxxwInputNumberFormat());
        final nextFormat = SxxwInputNumberFormat(
          groupSeparator: '.',
          decimalSeparator: ',',
        );
        final requests = <String>[];
        addTearDown(controller.dispose);
        addTearDown(format.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: SxxwTheme.lightTheme,
            home: Scaffold(
              body: ValueListenableBuilder(
                valueListenable: format,
                builder: (context, value, child) => SxxwNumberInput(
                  controller: controller,
                  numberFormat: value,
                  onChanged: requests.add,
                ),
              ),
            ),
          ),
        );
        expect(controller.text, '1,234.56');
        final editor = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        const selection = TextSelection(
          baseOffset: 6,
          extentOffset: 1,
          affinity: TextAffinity.upstream,
          isDirectional: true,
        );
        format.value = nextFormat;
        // This callback runs before the field's deferred format migration.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (replaceText) {
            controller.value = const TextEditingValue(
              text: '2.345,67',
              selection: selection,
            );
          } else {
            controller.selection = selection;
          }
        });
        await tester.pumpAndSettle();

        expect(controller.text, replaceText ? '2.345,67' : '1.234,56');
        expect(
          nextFormat.canonicalize(controller.text),
          replaceText ? '2345.67' : '1234.56',
        );
        expect(controller.selection, selection);
        expect(requests, isEmpty);
        expect(
          tester.state<EditableTextState>(find.byType(EditableText)),
          same(editor),
        );
      },
    );
  }

  for (final nativeChannel in [false, true]) {
    for (final reverse in [false, true]) {
      testWidgets(
        '${nativeChannel ? 'editing channel' : 'controller'} selection-only '
        '${reverse ? 'reverse' : 'forward'} update preserves separator boundaries',
        (tester) async {
          final controller = TextEditingController(text: '12,345.50');
          final focus = FocusNode();
          final requests = <String>[];
          addTearDown(controller.dispose);
          addTearDown(focus.dispose);
          await tester.pumpWidget(
            MaterialApp(
              theme: SxxwTheme.lightTheme,
              home: Scaffold(
                body: SxxwNumberInput(
                  controller: controller,
                  focusNode: focus,
                  onChanged: requests.add,
                ),
              ),
            ),
          );
          await tester.tap(find.byType(TextField));
          await tester.pump();
          final editor = tester.state<EditableTextState>(
            find.byType(EditableText),
          );
          final expected = controller.value.copyWith(
            selection: TextSelection(
              baseOffset: reverse ? 6 : 2,
              extentOffset: reverse ? 2 : 6,
              affinity: TextAffinity.upstream,
              isDirectional: true,
            ),
          );
          expect(expected.text, '12,345.50');
          if (nativeChannel) {
            tester.testTextInput.updateEditingValue(expected);
          } else {
            controller.value = expected;
          }
          await tester.pump();
          expect(controller.value, expected);
          expect(controller.value.composing, expected.composing);
          expect(requests, isEmpty);
          expect(focus.hasFocus, isTrue);
          expect(
            tester.state<EditableTextState>(find.byType(EditableText)),
            same(editor),
          );
        },
      );
    }
  }
}
