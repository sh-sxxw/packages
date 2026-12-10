import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

Widget frame(Widget child) => MaterialApp(
  theme: SxxwTheme.lightTheme,
  themeAnimationDuration: Duration.zero,
  home: Scaffold(body: Center(child: child)),
);

Widget dateAnchor(Widget child) => Align(
  alignment: Alignment.topCenter,
  child: SizedBox(height: 48, child: child),
);

void main() {
  for (final (scenario, draftText, hostDraft, hostCommit, display) in [
    ('unchanged IME draft', '1,234.56', false, false, '1.234,56'),
    ('IME draft and commit', '1,234.567', false, false, '1.234,567'),
    ('controller draft and IME commit', '1,234.567', true, false, '1.234,567'),
    ('controller draft and commit', '1,234.567', true, true, '1.234,5678'),
  ]) {
    testWidgets('number separator change waits for composition: $scenario', (
      tester,
    ) async {
      final controller = TextEditingController(text: '1,234.56');
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      final requests = <String>[];
      var european = false;
      late StateSetter update;
      await tester.pumpWidget(
        frame(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return SizedBox(
                width: 300,
                child: SxxwNumberInput(
                  controller: controller,
                  focusNode: focus,
                  numberFormat: SxxwInputNumberFormat(
                    groupSeparator: european ? '.' : ',',
                    decimalSeparator: european ? ',' : '.',
                  ),
                  onChanged: requests.add,
                ),
              );
            },
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      final editor = tester.state<EditableTextState>(find.byType(EditableText));
      const composing = TextEditingValue(
        text: '1,234.56',
        selection: TextSelection(
          baseOffset: 6,
          extentOffset: 2,
          isDirectional: true,
        ),
        composing: TextRange(start: 2, end: 6),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pump();
      expect(controller.value, composing);
      expect(requests, isEmpty);

      update(() => european = true);
      await tester.pump();
      expect(controller.value, composing);
      expect(
        tester.state<EditableTextState>(find.byType(EditableText)),
        same(editor),
      );
      expect(focus.hasFocus, isTrue);

      final draft = composing.copyWith(text: draftText);
      if (hostDraft) {
        controller.value = draft;
      } else {
        tester.testTextInput.updateEditingValue(draft);
      }
      await tester.pump();
      expect(controller.value, draft);
      expect(requests, isEmpty);

      final committed = draft.copyWith(
        text: hostCommit ? '1,234.5678' : draft.text,
        composing: TextRange.empty,
      );
      if (hostCommit) {
        controller.value = committed;
      } else {
        tester.testTextInput.updateEditingValue(committed);
      }
      await tester.pump();
      final editingChangesCanonical = draftText != composing.text;
      expect(controller.text, display);
      expect(controller.selection.baseOffset, 6);
      expect(controller.selection.extentOffset, 2);
      expect(controller.selection.isDirectional, isTrue);
      expect(controller.value.composing, TextRange.empty);
      expect(
        tester.state<EditableTextState>(find.byType(EditableText)),
        same(editor),
      );
      expect(focus.hasFocus, isTrue);
      expect(
        requests,
        !hostCommit && editingChangesCanonical ? ['1234.567'] : isEmpty,
      );
    });
  }

  for (final range in [false, true]) {
    testWidgets(
      'review ${range ? 'range' : 'single'} date callback follows exit and removed content',
      (tester) async {
        final requests = <Object>[];
        final callbackSawSurface = <bool>[];
        final dismissed = <bool>[];
        void commit(Object value) {
          requests.add(value);
          callbackSawSurface.add(
            find
                .byKey(const ValueKey('sxxw-popup-surface'))
                .evaluate()
                .isNotEmpty,
          );
        }

        final widget = range
            ? SxxwDateRangePicker(
                value: null,
                displayMonth: SxxwCivilDate(2026, 12, 1),
                placeholder: 'Open date',
                confirmLabel: 'Confirm',
                cancelLabel: 'Cancel',
                onChanged: commit,
                onDismissed: (result) => dismissed.add(result.isConfirmed),
              )
            : SxxwDatePicker(
                value: SxxwCivilDate(2026, 12, 3),
                displayMonth: SxxwCivilDate(2026, 12, 1),
                placeholder: 'Open date',
                confirmLabel: 'Confirm',
                cancelLabel: 'Cancel',
                onChanged: commit,
                onDismissed: (result) => dismissed.add(result.isConfirmed),
              );
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(frame(dateAnchor(widget)));
          await tester.tap(
            find.byType(range ? SxxwDateRangePicker : SxxwDatePicker),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.bySemanticsLabel('2026-12-04'));
          await tester.pump();
          if (range) {
            await tester.tap(find.bySemanticsLabel('2026-12-05'));
            await tester.pump();
          }
          await tester.tap(find.text('Confirm'));
          await tester.pump(const Duration(milliseconds: 1));
          expect(requests, isEmpty);
          expect(dismissed, isEmpty);
          await tester.pump(const Duration(milliseconds: 1));
          for (final label in ['2026-12-04', if (range) '2026-12-05']) {
            // The locked draft stays painted until the surface has exited.
            final day = tester.widget<Semantics>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Semantics && widget.properties.label == label,
              ),
            );
            expect(day.properties.selected, isTrue);
          }
          await tester.pumpAndSettle();
          expect(requests, hasLength(1));
          expect(callbackSawSurface, [false]);
          expect(dismissed, [true]);
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets('review closing popup ignores a second pointer activation', (
    tester,
  ) async {
    final controller = SxxwPopupController<int>();
    var activations = 0;
    await tester.pumpWidget(
      frame(
        SxxwPopup<int>(
          controller: controller,
          animation: SxxwPopupAnimation.date,
          child: const Text('Open'),
          popupBuilder: (context) => TextButton(
            key: const ValueKey('closing-confirm'),
            onPressed: () {
              activations++;
              controller.confirm(7);
            },
            child: const Text('Confirm request'),
          ),
        ),
      ),
    );
    final result = controller.show();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('closing-confirm')));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.tap(
      find.byKey(const ValueKey('closing-confirm')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(activations, 1);
    expect((await result).value, 7);
  });

  testWidgets(
    'review closing popup removes child actions from semantics immediately',
    (tester) async {
      final controller = SxxwPopupController<int>();
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          frame(
            SxxwPopup<int>(
              controller: controller,
              animation: SxxwPopupAnimation.date,
              child: const Text('Open'),
              content: TextButton(
                onPressed: () => controller.confirm(7),
                child: const Text('Closing action'),
              ),
            ),
          ),
        );
        final result = controller.show();
        await tester.pumpAndSettle();
        expect(find.semantics.byLabel('Closing action'), findsWidgets);
        await tester.tap(find.text('Closing action'));
        await tester.pump(const Duration(milliseconds: 1));
        expect(find.semantics.byLabel('Closing action'), findsNothing);
        await tester.pumpAndSettle();
        expect((await result).isConfirmed, isTrue);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'review throwing date callback cannot leave an unlocked visible popup',
    (tester) async {
      var callbacks = 0;
      SxxwDismissResult<SxxwCivilDate>? result;
      await tester.pumpWidget(
        frame(
          dateAnchor(
            SxxwDatePicker(
              value: SxxwCivilDate(2026, 12, 3),
              displayMonth: SxxwCivilDate(2026, 12, 1),
              placeholder: 'Date',
              confirmLabel: 'Confirm',
              cancelLabel: 'Cancel',
              onChanged: (_) {
                callbacks++;
                throw StateError('Business callback failed');
              },
              onDismissed: (value) => result = value,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(SxxwDatePicker));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isA<StateError>());
      expect(callbacks, 1);
      expect(find.byKey(const ValueKey('sxxw-popup-surface')), findsNothing);
      expect(result?.isConfirmed, isTrue);
      expect(result?.value, SxxwCivilDate(2026, 12, 3));
    },
  );

  testWidgets(
    'review unmount during exit preserves the first locked confirmation',
    (tester) async {
      final controller = SxxwPopupController<int>();
      final callbacks = <SxxwDismissResult<int>>[];
      await tester.pumpWidget(
        frame(
          SxxwPopup<int>(
            controller: controller,
            animation: SxxwPopupAnimation.date,
            onDismissed: callbacks.add,
            child: const Text('Open'),
            content: const Text('Content'),
          ),
        ),
      );
      final result = controller.show();
      await tester.pumpAndSettle();
      expect(controller.confirm(7), isTrue);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpWidget(frame(const SizedBox()));
      await tester.pump();
      final settled = await result;
      expect(settled.reason, SxxwDismissReason.confirmed);
      expect(settled.value, 7);
      expect(callbacks, hasLength(1));
      expect(callbacks.single.reason, SxxwDismissReason.confirmed);
      expect(find.text('Content'), findsNothing);
    },
  );

  testWidgets(
    'review date trigger keeps its natural interaction height in a bounded host',
    (tester) async {
      await tester.pumpWidget(
        frame(
          SxxwDatePicker(
            value: SxxwCivilDate(2026, 12, 3),
            displayMonth: SxxwCivilDate(2026, 12, 1),
            placeholder: 'Date',
            onChanged: (_) {},
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(SxxwDatePicker)).height,
        closeTo(48, 1),
      );
    },
  );

  testWidgets('slider reactivates after app resumes without a parent rebuild', (
    tester,
  ) async {
    final requests = <double>[];
    await tester.pumpWidget(
      frame(
        SizedBox(
          width: 300,
          child: SxxwSlider(value: 0, onChanged: requests.add),
        ),
      ),
    );
    final hit = find.byKey(const ValueKey('sxxw-p1-slider-paint'));
    await tester.tap(hit);
    await tester.pumpAndSettle();
    expect(requests, isNotEmpty);
    requests.clear();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    await tester.tap(hit);
    expect(requests, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await tester.tap(hit);
    await tester.pumpAndSettle();
    expect(requests, isNotEmpty);
  });

  testWidgets('calendar keyboard remains in new host-supplied month', (
    tester,
  ) async {
    var displayMonth = SxxwCivilDate(2026, 1, 1);
    late StateSetter update;
    await tester.pumpWidget(
      frame(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return SxxwDateCalendar(
              value: null,
              onChanged: (_) {},
              displayMonth: displayMonth,
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('17'));
    await tester.pumpAndSettle();
    update(() => displayMonth = SxxwCivilDate(2026, 3, 1));
    await tester.pumpAndSettle();
    expect(find.text('2026-03'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('2026-03'), findsOneWidget);
  });

  testWidgets('replacing controller while shown leaves no build exception', (
    tester,
  ) async {
    var visible = SxxwPopupController<int>();
    late StateSetter update;
    await tester.pumpWidget(
      frame(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return SxxwPopup(
              controller: visible,
              content: const Text('Content'),
              child: const Text('Trigger'),
            );
          },
        ),
      ),
    );
    final first = visible.show();
    await tester.pumpAndSettle();
    expect(find.text('Content'), findsOneWidget);
    update(() => visible = SxxwPopupController<int>());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Content'), findsNothing);
    expect((await first).reason, SxxwDismissReason.hostRemoved);
  });
  const paintKey = ValueKey('sxxw-p1-slider-paint');
  testWidgets(
    'slider snaps an in-flight animation when reduce motion toggles',
    (tester) async {
      var reduce = false;
      var value = 0.0;
      late StateSetter update;
      await tester.pumpWidget(
        frame(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduce),
                child: SizedBox(
                  width: 300,
                  child: SxxwSlider(value: value, onChanged: (_) {}),
                ),
              );
            },
          ),
        ),
      );
      double fraction() {
        final dynamic painter = tester
            .widget<CustomPaint>(find.byKey(paintKey))
            .painter;
        return painter.fraction as double;
      }

      update(() => value = 100);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(fraction(), allOf(greaterThan(0), lessThan(1)));
      update(() => reduce = true);
      await tester.pump();
      expect(fraction(), 1.0);
    },
  );

  testWidgets('keyboard does not finish a pointer-owned slider gesture', (
    tester,
  ) async {
    final events = <String>[];
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      frame(
        SizedBox(
          width: 300,
          child: SxxwSlider(
            value: 0,
            focusNode: focus,
            onChanged: (_) {},
            onChangeStart: (_) => events.add('start'),
            onChangeEnd: (_) => events.add('end'),
            onChangeCancel: (_) => events.add('cancel'),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    final box = tester.getRect(find.byKey(paintKey));
    final gesture = await tester.startGesture(
      Offset(box.left + 30, box.center.dy),
    );
    await gesture.moveBy(const Offset(80, 0));
    await tester.pump();
    expect(events, ['start']);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(events, ['start']);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(events, ['start', 'cancel']);
  });
  testWidgets('number input Backspace crosses grouping then deletes a digit', (
    tester,
  ) async {
    final controller = TextEditingController(text: '1,234.50');
    addTearDown(controller.dispose);
    final requests = <String>[];
    await tester.pumpWidget(
      frame(SxxwNumberInput(controller: controller, onChanged: requests.add)),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    controller.selection = const TextSelection.collapsed(offset: 2);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '1234.50',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    await tester.pump();
    expect(controller.text, '1,234.50');
    expect(controller.selection.extentOffset, 1);
    expect(requests, isEmpty);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: ',234.50',
        selection: TextSelection.collapsed(offset: 0),
      ),
    );
    await tester.pump();
    expect(controller.text, '234.50');
    expect(controller.selection.extentOffset, 0);
    expect(requests, ['234.50']);
  });
}
