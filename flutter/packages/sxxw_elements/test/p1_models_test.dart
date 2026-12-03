import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';

void main() {
  test(
    'slider normalizes finite values to a grid including the short maximum segment',
    () {
      final scale = SxxwSliderScale(min: 0, max: 10, step: 3);
      for (final pair in <(double, double)>[
        (-2, 0),
        (0, 0),
        (1.5, 3),
        (8, 9),
        (9.4, 9),
        (9.5, 10),
        (10, 10),
        (12, 10),
      ]) {
        expect(scale.normalize(pair.$1), pair.$2);
      }
      expect(scale.adjacent(10, -1), 9);
      expect(scale.adjacent(9, 1), 10);
      expect(SxxwSliderScale(min: 0, max: 10, step: 20).normalize(5), 10);
      expect(
        SxxwSliderScale(min: 0, max: 1, step: double.minPositive).normalize(.5),
        .5,
      );
      expect(
        SxxwSliderScale(min: 0, max: 1, step: .1).normalize(.15),
        closeTo(.2, 1e-14),
      );
      final decimal = SxxwSliderScale(min: 0, max: 1, step: .1);
      expect(decimal.normalize(.149999), .1);
      expect(decimal.normalize(.1), .1);
      for (final input in [.1, .149999, .15, .35, .99]) {
        final normalized = decimal.normalize(input);
        expect(decimal.normalize(normalized), normalized);
      }
      expect(SxxwSliderScale(min: -5, max: 5).normalize(1.25), 1.25);
    },
  );
  test(
    'slider rejects invalid domains and nonfinite values in release too',
    () {
      for (final create in <void Function()>[
        () => SxxwSliderScale(min: 1, max: 1),
        () => SxxwSliderScale(min: double.nan),
        () => SxxwSliderScale(max: double.infinity),
        () => SxxwSliderScale(step: 0),
        () => SxxwSliderScale(step: -1),
        () => SxxwSliderScale(step: double.nan),
        () => SxxwSliderScale().normalize(double.infinity),
      ]) {
        expect(create, throwsArgumentError);
      }
    },
  );
  test(
    'civil dates reject impossible days and implement Gregorian century rules',
    () {
      for (final values in [
        [2026, 2, 31],
        [1900, 2, 29],
        [0, 1, 1],
        [10000, 1, 1],
        [2026, 0, 1],
        [2026, 4, 31],
      ]) {
        expect(
          () => SxxwCivilDate(values[0], values[1], values[2]),
          throwsArgumentError,
        );
      }
      expect(SxxwCivilDate(2000, 2, 29).toString(), '2000-02-29');
      expect(SxxwCivilDate(2024, 2, 29), SxxwCivilDate(2024, 2, 29));
      expect(
        () => SxxwCivilDateRange(
          SxxwCivilDate(2026, 12, 2),
          SxxwCivilDate(2026, 12, 1),
        ),
        throwsArgumentError,
      );
    },
  );
  test('civil date month and day movement is timezone-free and bounded', () {
    final first = SxxwCivilDate(1, 1, 1), last = SxxwCivilDate(9999, 12, 31);
    expect(first.ordinal, 1);
    expect(first.weekday, 0);
    expect(first.shiftedDay(-1), isNull);
    expect(last.shiftedDay(1), isNull);
    expect(SxxwCivilDate(2024, 2, 28).shiftedDay(2), SxxwCivilDate(2024, 3, 1));
    expect(
      SxxwCivilDate(2024, 1, 31).shiftedMonth(1),
      SxxwCivilDate(2024, 2, 29),
    );
    expect(
      SxxwCivilDate(2026, 12, 31).shiftedDay(1),
      SxxwCivilDate(2027, 1, 1),
    );
    expect(first.shiftedMonth(-1), isNull);
    expect(last.shiftedMonth(1), isNull);
  });
  test(
    'date constraints reject a disabled interior and permit same-day ranges',
    () {
      final start = SxxwCivilDate(2026, 12, 1),
          end = SxxwCivilDate(2026, 12, 10),
          disabled = SxxwCivilDate(2026, 12, 3);
      final source = {disabled};
      final constraints = SxxwDateConstraints(
        min: start,
        max: end,
        disabledDates: source,
      );
      source.clear();
      expect(constraints.allows(disabled), isFalse);
      expect(constraints.allowsRange(SxxwCivilDateRange(start, end)), isFalse);
      expect(constraints.allowsRange(SxxwCivilDateRange(start, start)), isTrue);
      expect(constraints.allows(SxxwCivilDate(2026, 11, 30)), isFalse);
      expect(
        () => SxxwDateConstraints(min: end, max: start),
        throwsArgumentError,
      );
    },
  );
  test('number format preserves editing drafts and never parses precision', () {
    final format = SxxwInputNumberFormat();
    for (final value in ['', '-', '.', '-.', '001234.500000000000000001']) {
      expect(format.canonicalize(format.display(value)), value);
    }
    expect(format.display('-1234567.50'), '-1,234,567.50');
    expect(format.canonicalize('a-1'), '1');
    expect(format.canonicalize('--1.2.3'), '-1.23');
    final localized = SxxwInputNumberFormat(
      groupSeparator: '.',
      decimalSeparator: ',',
    );
    expect(localized.canonicalize('-1.234,50'), '-1234.50');
    expect(localized.display('-1234.50'), '-1.234,50');
  });
  test(
    'number formatter retains composing value and remaps both selection endpoints',
    () {
      final format = SxxwInputNumberFormat();
      const composing = TextEditingValue(
        text: '中文1234',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      );
      expect(
        format.formatEditUpdate(TextEditingValue.empty, composing),
        same(composing),
      );
      final formatted = format.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '12345.67',
          selection: TextSelection(
            baseOffset: 5,
            extentOffset: 1,
            isDirectional: true,
          ),
        ),
      );
      expect(formatted.text, '12,345.67');
      expect(formatted.selection.baseOffset, 6);
      expect(formatted.selection.extentOffset, 1);
      expect(formatted.selection.isDirectional, isTrue);
      final localized = SxxwInputNumberFormat(
        groupSeparator: '.',
        decimalSeparator: ',',
      );
      final result = localized.reformat(formatted, from: format);
      expect(result.text, '12.345,67');
      expect(result.selection, formatted.selection);
    },
  );
  test(
    'grouped caret keeps its side in forward edits and reversed selections',
    () {
      final format = SxxwInputNumberFormat(
        groupSeparator: '.',
        decimalSeparator: ',',
      );
      const before = TextEditingValue(
        text: '1.234,50',
        selection: TextSelection.collapsed(offset: 1),
      );
      const afterDelete = TextEditingValue(
        text: '1234,50',
        selection: TextSelection.collapsed(offset: 1),
      );
      final restored = format.formatEditUpdate(before, afterDelete);
      expect(restored.text, before.text);
      expect(restored.selection.extentOffset, 2);
      final next = format.formatEditUpdate(
        restored,
        const TextEditingValue(
          text: '1.34,50',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      expect(next.text, '134,50');
      expect(next.selection.extentOffset, 1);

      const reversed = TextEditingValue(
        text: '1.234,50',
        selection: TextSelection(
          baseOffset: 5,
          extentOffset: 1,
          isDirectional: true,
        ),
      );
      expect(format.reformat(reversed), reversed);
    },
  );
  test(
    'number separators reject digits, duplicate and lone surrogate code units',
    () {
      for (final factory in <void Function()>[
        () => SxxwInputNumberFormat(groupSeparator: '.'),
        () => SxxwInputNumberFormat(decimalSeparator: '1'),
        () => SxxwInputNumberFormat(groupSeparator: '-'),
        () => SxxwInputNumberFormat(groupSeparator: 'ab'),
        () =>
            SxxwInputNumberFormat(groupSeparator: String.fromCharCode(0xD800)),
      ]) {
        expect(factory, throwsArgumentError);
      }
    },
  );
}
