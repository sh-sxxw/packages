import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

const _weekdays = ['一', '二', '三', '四', '五', '六', '日'];
String _month(int year, int month) => '$year年$month月';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final report = <String, dynamic>{
    'runtime': Platform.operatingSystemVersion,
    'inputScope':
        'Framework/native-engine editing; not a physical IME or keyboard claim',
  };
  binding.reportData = report;

  testWidgets(
    'native P1 radio and mixed controls retain Chinese state through dark theme',
    (tester) async {
      String? radio = 'all';
      var mixed = SxxwCheckState.unchecked, changes = 0, reselects = 0;
      await tester.pumpWidget(
        _NativeFrame(
          builder: (context) => StatefulBuilder(
            builder: (context, setState) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SxxwRadioGroup<String>(
                  value: radio,
                  semanticLabel: '展示内容',
                  options: const [
                    SxxwOption(value: 'all', label: '全部内容'),
                    SxxwOption(value: 'saved', label: '已保存'),
                    SxxwOption(value: 'off', label: '不可用', enabled: false),
                  ],
                  onChanged: (v) => setState(() {
                    radio = v;
                    changes++;
                  }),
                  onReselect: (_) => setState(() => reselects++),
                ),
                SxxwMixedCheckbox(
                  value: mixed,
                  label: '批量选择',
                  onChanged: (v) => setState(() => mixed = v),
                ),
                Text('单选：$radio · 变化：$changes · 重选：$reselects'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('已保存'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('已保存'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('不可用'));
      await tester.pump();
      expect(changes, 1);
      expect(reselects, 1);
      for (final expected in [
        SxxwCheckState.checked,
        SxxwCheckState.mixed,
        SxxwCheckState.unchecked,
      ]) {
        await tester.tap(find.text('批量选择'));
        await tester.pumpAndSettle();
        expect(mixed, expected);
      }
      await binding.takeScreenshot('p1-native-selection-light');
      await tester.tap(find.text('切换明暗'));
      await tester.pumpAndSettle();
      expect(radio, 'saved');
      await binding.takeScreenshot('p1-native-selection-dark');
      report['selection'] = {
        'changes': changes,
        'reselected': reselects,
        'mixedCycle': true,
        'darkRetained': true,
      };
    },
  );

  testWidgets(
    'native P1 slider delivers single requests, refuses and cancels correctly',
    (tester) async {
      var value = 3.0,
          accept = true,
          starts = 0,
          changes = 0,
          ends = 0,
          cancels = 0;
      var minimum = 0.0, maximum = 10.0;
      double? step = 3;
      final sliderFocus = FocusNode();
      addTearDown(sliderFocus.dispose);
      late StateSetter update;
      await tester.pumpWidget(
        _NativeFrame(
          builder: (context) => StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SxxwSlider(
                    value: value,
                    min: minimum,
                    max: maximum,
                    step: step,
                    focusNode: sliderFocus,
                    semanticLabel: '滑块数值',
                    labelBuilder: (v) => '当前${v.toStringAsFixed(0)}',
                    onChangeStart: (_) => setState(() => starts++),
                    onChanged: (v) => setState(() {
                      changes++;
                      if (accept) value = v;
                    }),
                    onChangeEnd: (_) => setState(() => ends++),
                    onChangeCancel: (_) => setState(() => cancels++),
                  ),
                  Text('开始：$starts · 变化：$changes · 结束：$ends · 取消：$cancels'),
                ],
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      var rect = tester.getRect(find.byType(SxxwSlider));
      var gesture = await tester.startGesture(
        Offset(rect.left + 80, rect.top + 20),
      );
      await gesture.moveTo(Offset(rect.right - 12, rect.top + 20));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(value, 10);
      expect(starts, 1);
      expect(ends, 1);
      expect(cancels, 0);
      update(() {
        value = 3;
        accept = false;
      });
      await tester.pumpAndSettle();
      await tester.tapAt(Offset(rect.right - 12, rect.top + 20));
      await tester.pumpAndSettle();
      expect(value, 3);
      expect(find.text('当前3'), findsOneWidget);
      expect(starts, 2);
      expect(ends, 2);
      rect = tester.getRect(find.byType(SxxwSlider));
      gesture = await tester.startGesture(
        Offset(rect.left + 50, rect.top + 20),
      );
      await gesture.moveTo(Offset(rect.left + 160, rect.top + 20));
      await tester.pump();
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(starts, 3);
      expect(ends, 2);
      expect(cancels, 1);
      await binding.takeScreenshot('p1-native-slider-refused');
      report['slider'] = {
        'starts': starts,
        'changes': changes,
        'ends': ends,
        'cancels': cancels,
        'refusedValue': value,
      };
      update(() {
        minimum = -1e20;
        maximum = 1;
        value = minimum;
        step = null;
        accept = true;
      });
      await tester.pumpAndSettle();
      rect = tester.getRect(find.byType(SxxwSlider));
      await tester.tapAt(Offset(rect.right - 5, rect.top + 20));
      await tester.pumpAndSettle();
      expect(value, 1);
      final asymmetricEndpoint = value;
      update(() {
        minimum = 0;
        maximum = 9.000000000000002;
        step = 3;
        value = maximum;
      });
      sliderFocus.requestFocus();
      await tester.pumpAndSettle();
      expect(sliderFocus.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(value, 9);
      final shortTailPrevious = value;
      update(() {
        minimum = -1e16;
        maximum = 1;
        step = .01;
        value = 0;
      });
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(value, .008166817117216847);
      report['sliderBoundaries'] = {
        'asymmetricPointerEndpoint': asymmetricEndpoint,
        'shortTailPreviousGridPoint': shortTailPrevious,
        'wideDomainNextGridPoint': value,
      };
    },
  );

  testWidgets(
    'native P1 dates confirm drafts and restart ranges across disabled days',
    (tester) async {
      var date = SxxwCivilDate(2026, 12, 3);
      var range = SxxwCivilDateRange(
        SxxwCivilDate(2026, 12, 1),
        SxxwCivilDate(2026, 12, 2),
      );
      final constraints = SxxwDateConstraints(
        min: SxxwCivilDate(2026, 12, 1),
        max: SxxwCivilDate(2027, 1, 31),
        disabledDates: [SxxwCivilDate(2026, 12, 8)],
      );
      var changes = 0, cancelled = 0;
      await tester.pumpWidget(
        _NativeFrame(
          builder: (context) => StatefulBuilder(
            builder: (context, setState) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('单日选择'),
                SxxwDatePicker(
                  value: date,
                  displayMonth: SxxwCivilDate(2026, 12, 1),
                  placeholder: '选择日期',
                  constraints: constraints,
                  weekdayLabels: _weekdays,
                  monthLabelBuilder: _month,
                  confirmLabel: '确认',
                  cancelLabel: '取消',
                  onChanged: (v) => setState(() {
                    date = v;
                    changes++;
                  }),
                  onDismissed: (r) {
                    if (!r.isConfirmed) cancelled++;
                  },
                ),
                const SizedBox(height: 24),
                const Text('范围选择'),
                SxxwDateRangePicker(
                  value: range,
                  displayMonth: SxxwCivilDate(2026, 12, 1),
                  placeholder: '选择范围',
                  constraints: constraints,
                  weekdayLabels: _weekdays,
                  monthLabelBuilder: _month,
                  confirmLabel: '确认',
                  cancelLabel: '取消',
                  onChanged: (v) => setState(() => range = v),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final semantics = tester.ensureSemantics();
      try {
        await tester.tap(find.byType(SxxwDatePicker));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('2026-12-04'));
        await tester.pump();
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
        expect(date, SxxwCivilDate(2026, 12, 3));
        expect(changes, 0);
        expect(cancelled, 1);
        await tester.tap(find.byType(SxxwDatePicker));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('2026-12-05'));
        await tester.pump();
        await binding.takeScreenshot('p1-native-date-draft');
        await tester.tap(find.text('确认'));
        await tester.pumpAndSettle();
        expect(date, SxxwCivilDate(2026, 12, 5));
        expect(changes, 1);
        await tester.tap(find.byType(SxxwDateRangePicker));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('2026-12-01'));
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('2026-12-10'));
        await tester.pump();
        expect(
          tester
              .widget<TextButton>(
                find.byKey(const ValueKey('sxxw-date-confirm')),
              )
              .onPressed,
          isNull,
        );
        await tester.tap(find.bySemanticsLabel('2026-12-11'));
        await tester.pump();
        await binding.takeScreenshot('p1-native-range-draft');
        await tester.tap(find.text('确认'));
        await tester.pumpAndSettle();
        expect(
          range,
          SxxwCivilDateRange(
            SxxwCivilDate(2026, 12, 10),
            SxxwCivilDate(2026, 12, 11),
          ),
        );
        await tester.tap(find.text('切换明暗'));
        await tester.pumpAndSettle();
        await binding.takeScreenshot('p1-native-dates-dark');
      } finally {
        semantics.dispose();
      }
      report['dates'] = {
        'selected': date.toString(),
        'range': range.toString(),
        'cancelled': cancelled,
        'strictPureDates': true,
        'disabledInteriorRestart': true,
      };
    },
  );

  testWidgets(
    'native P1 popup and tooltip close with one result and readable content',
    (tester) async {
      final popup = SxxwPopupController<String>();
      var results = 0;
      await tester.pumpWidget(
        _NativeFrame(
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SxxwPopup<String>(
                controller: popup,
                semanticLabel: '打开内容',
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('打开内容'),
                ),
                popupBuilder: (context) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('中文浮层内容'),
                    TextButton(
                      onPressed: () =>
                          SxxwPopup.of<String>(context).confirm('已选择'),
                      child: const Text('确认内容'),
                    ),
                  ],
                ),
                onDismissed: (_) => results++,
              ),
              const SizedBox(height: 24),
              const SxxwTooltip(
                message: '中文补充说明',
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('查看帮助'),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('打开内容'));
      await tester.pumpAndSettle();
      await binding.takeScreenshot('p1-native-popup');
      final result = popup.result!;
      await tester.tap(find.text('确认内容'));
      await tester.pumpAndSettle();
      expect((await result).value, '已选择');
      expect(results, 1);
      expect(popup.dismiss(), isFalse);
      await tester.tap(find.text('查看帮助'));
      await tester.pumpAndSettle();
      expect(find.text('中文补充说明'), findsOneWidget);
      await binding.takeScreenshot('p1-native-tooltip');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('中文补充说明'), findsNothing);
      report['popup'] = {
        'results': results,
        'typedValue': '已选择',
        'tooltipTouchAndEscape': true,
      };
    },
  );

  testWidgets(
    'native P1 input, pair, progress and count preserve current editor through theme',
    (tester) async {
      final number = TextEditingController(text: '1234.50'),
          first = TextEditingController(text: '中文输入保留'),
          second = TextEditingController(text: '第二项');
      final focus = FocusNode();
      var raw = '1234.50', changes = 0, actions = 0;
      try {
        await tester.pumpWidget(
          _NativeFrame(
            builder: (context) => StatefulBuilder(
              builder: (context, setState) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SxxwNumberInput(
                    controller: number,
                    focusNode: focus,
                    label: '数值文本',
                    onChanged: (v) => setState(() {
                      raw = v;
                      changes++;
                    }),
                    suffix: SxxwInputAction(
                      semanticLabel: '局部动作',
                      icon: Icons.more_horiz,
                      onPressed: () => setState(() => actions++),
                    ),
                  ),
                  Text('原始值：$raw · 变化：$changes · 操作：$actions'),
                  const SizedBox(height: 12),
                  SxxwInputPair(
                    first: SxxwInput(controller: first, label: '第一项'),
                    second: SxxwInput(controller: second, label: '第二项'),
                  ),
                  const SizedBox(height: 12),
                  const SxxwLinearProgress(value: .65, semanticLabel: '线形进度'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const SxxwCircularProgress(
                        value: .65,
                        semanticLabel: '圆形进度',
                      ),
                      const SizedBox(width: 24),
                      SxxwCountBadge(
                        count: 128,
                        semanticLabel: '128项内容',
                        child: const Icon(Icons.mail_outline),
                      ),
                      const SizedBox(width: 24),
                      SxxwCountBadge.dot(
                        semanticLabel: '有新内容',
                        child: const Icon(Icons.notifications_none),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final field = find.descendant(
          of: find.byType(SxxwNumberInput),
          matching: find.byType(TextField),
        );
        await tester.enterText(field, '12345.50');
        await tester.pumpAndSettle();
        expect(number.text, '12,345.50');
        expect(raw, '12345.50');
        expect(changes, 1);
        const reverseSelection = TextSelection(
          baseOffset: 6,
          extentOffset: 2,
          isDirectional: true,
        );
        number.selection = reverseSelection;
        expect(number.selection, reverseSelection);
        const forwardSelection = TextSelection(
          baseOffset: 2,
          extentOffset: 6,
          isDirectional: true,
        );
        number.selection = forwardSelection;
        expect(number.selection, forwardSelection);
        final previous = number.value;
        final editor = tester.state<EditableTextState>(
          find.descendant(
            of: find.byType(SxxwNumberInput),
            matching: find.byType(EditableText),
          ),
        );
        await tester.tap(find.text('切换明暗'));
        await tester.pumpAndSettle();
        expect(number.value, previous);
        expect(focus.hasFocus, isTrue);
        expect(changes, 1);
        expect(
          tester.state<EditableTextState>(
            find.descendant(
              of: find.byType(SxxwNumberInput),
              matching: find.byType(EditableText),
            ),
          ),
          same(editor),
        );
        await binding.takeScreenshot('p1-native-input-display-dark');
        report['inputAndDisplay'] = {
          'display': number.text,
          'canonical': raw,
          'selection': [
            number.selection.baseOffset,
            number.selection.extentOffset,
          ],
          'editorAndFocusRetained': true,
          'pairText': first.text,
          'countCapVisible': find.text('99+').evaluate().isNotEmpty,
        };
        number.selection = const TextSelection.collapsed(offset: 3);
        await tester.pump();
        // Send the same editing values that platform Backspace supplies to
        // the mounted text client, including the collapsed caret.
        editor.updateEditingValue(
          const TextEditingValue(
            text: '12345.50',
            selection: TextSelection.collapsed(offset: 2),
          ),
        );
        await tester.pumpAndSettle();
        expect(number.text, '12,345.50');
        expect(number.selection.extentOffset, 2);
        expect(changes, 1);
        final separatorCaret = number.selection.extentOffset;
        editor.updateEditingValue(
          const TextEditingValue(
            text: '1,345.50',
            selection: TextSelection.collapsed(offset: 1),
          ),
        );
        await tester.pumpAndSettle();
        expect(number.text, '1,345.50');
        expect(number.selection.extentOffset, 1);
        expect(raw, '1345.50');
        expect(changes, 2);
        expect(focus.hasFocus, isTrue);
        report['groupedBackspace'] = {
          'caretBeforeRestoredSeparator': separatorCaret,
          'canonicalAfterSecondBackspace': raw,
          'callbackCount': changes - 1,
        };
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      } finally {
        number.dispose();
        first.dispose();
        second.dispose();
        focus.dispose();
      }
    },
  );
}

class _NativeFrame extends StatefulWidget {
  const _NativeFrame({required this.builder});
  final WidgetBuilder builder;
  @override
  State<_NativeFrame> createState() => _NativeFrameState();
}

class _NativeFrameState extends State<_NativeFrame> {
  final _theme = SxxwThemeController(fontFamily: 'CatalogNotoSansSC');
  bool _dark = false;
  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: _theme.lightTheme,
    darkTheme: _theme.darkTheme,
    themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('zh'), Locale('en')],
    locale: const Locale('zh'),
    home: Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextButton(
                  onPressed: () => setState(() => _dark = !_dark),
                  child: const Text('切换明暗'),
                ),
                const SizedBox(height: 12),
                Builder(builder: widget.builder),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
