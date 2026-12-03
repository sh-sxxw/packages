import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

void main() {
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
