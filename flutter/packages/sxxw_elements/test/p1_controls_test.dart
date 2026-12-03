import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

Widget host(Widget child, {bool reduce = false, bool rtl = false}) {
  final theme = SxxwThemeController();
  addTearDown(theme.dispose);
  return MaterialApp(
    theme: theme.lightTheme,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'radio is controlled, separates reselection and skips disabled keyboard items',
    (tester) async {
      String? value = 'a';
      var changes = 0, reselects = 0;
      late StateSetter update;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return SxxwRadioGroup<String>(
                value: value,
                options: const [
                  SxxwOption(value: 'a', label: 'Alpha'),
                  SxxwOption(
                    value: 'disabled',
                    label: 'Disabled',
                    enabled: false,
                  ),
                  SxxwOption(value: 'b', label: 'Beta'),
                ],
                onChanged: (v) {
                  changes++;
                  setState(() => value = v);
                },
                onReselect: (_) => reselects++,
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Alpha'));
      await tester.pump();
      expect(reselects, 1);
      await tester.tap(find.text('Disabled'));
      await tester.pump();
      expect(changes, 0);
      await tester.tap(find.text('Alpha'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(value, 'b');
      expect(changes, 1);
      update(() => value = 'missing');
      await tester.pumpAndSettle();
      expect(changes, 1);
    },
  );
  testWidgets(
    'mixed checkbox follows reference cycle and exposes mixed semantics',
    (tester) async {
      var value = SxxwCheckState.unchecked;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => SxxwMixedCheckbox(
              value: value,
              label: 'Three states',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      final semantics = tester.ensureSemantics();
      try {
        await tester.tap(find.text('Three states'));
        await tester.pumpAndSettle();
        expect(value, SxxwCheckState.checked);
        await tester.tap(find.text('Three states'));
        await tester.pumpAndSettle();
        expect(value, SxxwCheckState.mixed);
        expect(
          tester
              .getSemantics(find.byType(SxxwMixedCheckbox))
              .getSemanticsData()
              .flagsCollection
              .isChecked,
          CheckedState.mixed,
        );
        await tester.tap(find.text('Three states'));
        await tester.pumpAndSettle();
        expect(value, SxxwCheckState.unchecked);
      } finally {
        semantics.dispose();
      }
    },
  );
  testWidgets(
    'slider emits one gesture start/end and returns to a refusing host',
    (tester) async {
      final events = <String>[];
      final requests = <double>[];
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 300,
            child: SxxwSlider(
              value: 3,
              min: 0,
              max: 10,
              step: 3,
              semanticLabel: 'Controlled',
              labelBuilder: (v) => '$v',
              onChanged: requests.add,
              onChangeStart: (_) => events.add('start'),
              onChangeEnd: (_) => events.add('end'),
              onChangeCancel: (_) => events.add('cancel'),
            ),
          ),
        ),
      );
      final box = tester.getRect(find.byType(SxxwSlider));
      final gesture = await tester.startGesture(
        Offset(box.left + 90, box.top + 20),
      );
      await gesture.moveTo(Offset(box.right - 14, box.top + 20));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(events, ['start', 'end']);
      expect(requests.last, 10);
      expect(find.text('3.0'), findsOneWidget);
    },
  );
  testWidgets(
    'slider cancellation has no end and keyboard max moves to the previous actual grid point',
    (tester) async {
      var value = 10.0;
      final events = <String>[];
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => SizedBox(
              width: 300,
              child: SxxwSlider(
                value: value,
                min: 0,
                max: 10,
                step: 3,
                focusNode: focus,
                onChanged: (v) => setState(() => value = v),
                onChangeStart: (_) => events.add('start'),
                onChangeEnd: (_) => events.add('end'),
                onChangeCancel: (_) => events.add('cancel'),
              ),
            ),
          ),
        ),
      );
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(value, 9);
      expect(events, ['start', 'end']);
      events.clear();
      final rect = tester.getRect(find.byType(SxxwSlider));
      final gesture = await tester.startGesture(
        Offset(rect.left + 80, rect.top + 20),
      );
      await gesture.moveTo(Offset(rect.left + 180, rect.top + 20));
      await tester.pump();
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(events, ['start', 'cancel']);
    },
  );
  testWidgets(
    'date calendar keeps drafts through a theme rebuild and returns rejected confirmation to host',
    (tester) async {
      final date = SxxwCivilDate(2026, 12, 3);
      var requests = 0;
      late StateSetter update;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return SxxwDateCalendar(
                value: date,
                displayMonth: SxxwCivilDate(2026, 12, 1),
                confirmLabel: 'Confirm',
                cancelLabel: 'Cancel',
                onChanged: (_) => requests++,
              );
            },
          ),
        ),
      );
      final semantics = tester.ensureSemantics();
      try {
        await tester.tap(find.bySemanticsLabel('2026-12-04'));
        await tester.pumpAndSettle();
        update(() {});
        await tester.pump();
        expect(
          tester
              .getSemantics(find.bySemanticsLabel('2026-12-04'))
              .getSemanticsData()
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(requests, 1);
        expect(
          tester
              .getSemantics(find.bySemanticsLabel('2026-12-03'))
              .getSemanticsData()
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
      } finally {
        semantics.dispose();
      }
    },
  );
  testWidgets(
    'date range restarts across a disabled day and confirms only a valid complete draft',
    (tester) async {
      SxxwCivilDateRange? result;
      await tester.pumpWidget(
        host(
          SxxwDateRangeCalendar(
            value: null,
            displayMonth: SxxwCivilDate(2026, 12, 1),
            constraints: SxxwDateConstraints(
              disabledDates: [SxxwCivilDate(2026, 12, 3)],
            ),
            confirmLabel: 'Confirm',
            cancelLabel: 'Cancel',
            onChanged: (v) => result = v,
          ),
        ),
      );
      final semantics = tester.ensureSemantics();
      try {
        await tester.tap(find.bySemanticsLabel('2026-12-01'));
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('2026-12-05'));
        await tester.pump();
        expect(
          tester
              .widget<TextButton>(
                find.byKey(const ValueKey('sxxw-date-confirm')),
              )
              .onPressed,
          isNull,
        );
        await tester.tap(find.bySemanticsLabel('2026-12-06'));
        await tester.pump();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(
          result,
          SxxwCivilDateRange(
            SxxwCivilDate(2026, 12, 5),
            SxxwCivilDate(2026, 12, 6),
          ),
        );
      } finally {
        semantics.dispose();
      }
    },
  );
  testWidgets(
    'popup results settle after content removal and cannot be delivered twice',
    (tester) async {
      final controller = SxxwPopupController<String>();
      await tester.pumpWidget(
        host(
          SxxwPopup<String>(
            controller: controller,
            child: const Text('Open'),
            content: const Text('Popup content'),
          ),
        ),
      );
      final result = controller.show();
      await tester.pumpAndSettle();
      expect(find.text('Popup content'), findsOneWidget);
      expect(controller.confirm('choice'), isTrue);
      expect(controller.dismiss(), isFalse);
      await tester.pump();
      final value = await result;
      expect(value.value, 'choice');
      expect(value.reason, SxxwDismissReason.confirmed);
      expect(find.text('Popup content'), findsNothing);
    },
  );
  testWidgets(
    'popup unmount delivers hostRemoved and tooltip is touch accessible',
    (tester) async {
      final controller = SxxwPopupController<void>();
      await tester.pumpWidget(
        host(
          SxxwPopup<void>(
            controller: controller,
            child: const Text('Open'),
            content: const Text('Content'),
          ),
        ),
      );
      final result = controller.show();
      await tester.pump();
      await tester.pumpWidget(host(const SizedBox()));
      await tester.pump();
      expect((await result).reason, SxxwDismissReason.hostRemoved);
      await tester.pumpWidget(
        host(const SxxwTooltip(message: 'Touch help', child: Text('Help'))),
      );
      await tester.tap(find.text('Help'));
      await tester.pumpAndSettle();
      expect(find.text('Touch help'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Touch help'), findsNothing);
    },
  );
  testWidgets(
    'determinate progress changes through an intermediate pose and reduce motion snaps',
    (tester) async {
      var value = .1, reduce = false;
      late StateSetter update;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduce),
                child: SizedBox(
                  width: 200,
                  child: SxxwLinearProgress(
                    value: value,
                    semanticLabel: 'Progress',
                  ),
                ),
              );
            },
          ),
        ),
      );
      update(() => value = .9);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.hasRunningAnimations, isTrue);
      update(() => reduce = true);
      await tester.pump();
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(
        host(
          const SizedBox(width: 200, child: SxxwLinearProgress()),
          reduce: true,
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(tester.hasRunningAnimations, isFalse);
    },
  );
  testWidgets('count zero hiding preserves the same editable child and text', (
    tester,
  ) async {
    var count = 5;
    late StateSetter update;
    final editor = TextEditingController(text: 'keep');
    addTearDown(editor.dispose);
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return SxxwCountBadge(
              count: count,
              child: SizedBox(width: 200, child: SxxwInput(controller: editor)),
            );
          },
        ),
      ),
    );
    final before = tester.state<EditableTextState>(find.byType(EditableText));
    update(() => count = 0);
    await tester.pump();
    expect(find.byKey(const ValueKey('sxxw-count-badge')), findsNothing);
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(before),
    );
    expect(editor.text, 'keep');
    update(() => count = 128);
    await tester.pump();
    expect(find.text('99+'), findsOneWidget);
  });
  testWidgets(
    'numeric input keeps editor identity, composing and canonical callbacks',
    (tester) async {
      final controller = TextEditingController(text: '1234');
      addTearDown(controller.dispose);
      final requests = <String>[];
      late StateSetter update;
      var localized = false;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return SxxwNumberInput(
                controller: controller,
                numberFormat: SxxwInputNumberFormat(
                  groupSeparator: localized ? '.' : ',',
                  decimalSeparator: localized ? ',' : '.',
                ),
                onChanged: requests.add,
              );
            },
          ),
        ),
      );
      expect(controller.text, '1,234');
      final before = tester.state<EditableTextState>(find.byType(EditableText));
      await tester.enterText(find.byType(TextField), '12345.');
      await tester.pump();
      expect(controller.text, '12,345.');
      expect(requests.last, '12345.');
      controller.value = const TextEditingValue(
        text: '中文123',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      );
      await tester.pump();
      expect(controller.text, '中文123');
      controller.value = const TextEditingValue(
        text: '12345.50',
        selection: TextSelection(baseOffset: 2, extentOffset: 5),
      );
      await tester.pump();
      update(() => localized = true);
      await tester.pump();
      expect(controller.text, '12.345,50');
      expect(
        tester.state<EditableTextState>(find.byType(EditableText)),
        same(before),
      );
    },
  );
}
