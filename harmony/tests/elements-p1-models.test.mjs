import assert from 'node:assert/strict';
import test from 'node:test';
import { SxxwCalendarDraft, ProductionSxxwDatePickerHost, ProductionSxxwDateRangePickerHost, flushInlineFrames } from './CalendarDraft.ts';
import { SxxwPresentationSession } from './ElementModels.ts';
import { SxxwPopoverViewport, sxxwPopoverContentWidth } from './ElementPopoverGeometry.ts';
import { ProductionSliderInteraction, SliderChangeMode, TouchType, KeyCode, KeyType, flushSliderFrames, nativeSliderMaximum, nativeSliderStep } from './SliderInteraction.ts';
import { SxxwCheckState, nextSxxwCheckState, SxxwCivilDate, SxxwCivilDateRange, SxxwDateConstraints,
  SxxwSliderConfiguration, SxxwNumberFormatOptions, SxxwTextEdit, sxxwFormatNumberEdit, SxxwDateRangeDraft,
  sxxwNumberDisplay, sxxwProgressValue, sxxwCountBadgeText, sxxwReformatNumberEdit, sxxwReformatUserNumberEdit,
  sxxwNumberGroupingDeleteCaret } from './ElementP1Models.ts';

test('mixed checkbox follows the reference three-state cycle without changing the bool API', () => {
  assert.equal(nextSxxwCheckState(SxxwCheckState.Unchecked), SxxwCheckState.Checked);
  assert.equal(nextSxxwCheckState(SxxwCheckState.Checked), SxxwCheckState.Mixed);
  assert.equal(nextSxxwCheckState(SxxwCheckState.Mixed), SxxwCheckState.Unchecked);
});

test('civil dates reject invalid days instead of normalizing or converting through a timezone', () => {
  assert.equal(new SxxwCivilDate(2000, 2, 29).key, '2000-02-29');
  for (const parts of [[1900, 2, 29], [2026, 2, 31], [0, 1, 1], [10000, 1, 1], [2026, 13, 1], [2026, 1, 0], [NaN, 1, 1], [2026, 1.5, 1]]) {
    assert.throws(() => new SxxwCivilDate(...parts));
  }
  assert.equal(SxxwCivilDate.parse('2026-12-03').key, '2026-12-03');
  for (const text of ['2026-2-03', '2026-02-30', '2026-12-03T00:00:00Z', '0000-01-01']) {
    assert.throws(() => SxxwCivilDate.parse(text));
  }
});

test('date arithmetic crosses leap/month/year boundaries and stays inside the Gregorian domain', () => {
  assert.equal(new SxxwCivilDate(2024, 2, 28).addingDays(1).key, '2024-02-29');
  assert.equal(new SxxwCivilDate(2024, 2, 28).addingDays(2).key, '2024-03-01');
  assert.equal(new SxxwCivilDate(2026, 1, 1).addingDays(-1).key, '2025-12-31');
  assert.equal(new SxxwCivilDate(2024, 1, 31).addingMonths(1).key, '2024-02-29');
  assert.equal(new SxxwCivilDate(2026, 1, 31).addingMonths(1).key, '2026-02-28');
  assert.equal(new SxxwCivilDate(1, 1, 1).weekday, 0);
  assert.equal(new SxxwCivilDate(2026, 12, 3).weekday, 3);
  for (const ordinal of [1, 31, 60, 366, 693655, 739953, 3652059]) {
    assert.equal(SxxwCivilDate.fromOrdinal(ordinal).ordinal, ordinal);
  }
  assert.throws(() => new SxxwCivilDate(1, 1, 1).addingDays(-1));
  assert.throws(() => new SxxwCivilDate(9999, 12, 31).addingDays(1));
});

test('complete date ranges never silently swap invalid endpoints', () => {
  const start = new SxxwCivilDate(2026, 12, 3), end = new SxxwCivilDate(2026, 12, 5);
  assert.equal(new SxxwCivilDateRange(start, end).start, start);
  assert.throws(() => new SxxwCivilDateRange(end, start));
});

test('finite subnormal slider steps do not collapse an interior value to an endpoint', () => {
  assert.equal(new SxxwSliderConfiguration(0, 1, Number.MIN_VALUE).normalize(0.5), 0.5);
});

test('continuous keyboard input still reaches endpoints when one percent underflows', () => {
  const slider = new SxxwSliderConfiguration(0, Number.MIN_VALUE);
  assert.equal(slider.nextValue(0, true), Number.MIN_VALUE);
  assert.equal(slider.nextValue(Number.MIN_VALUE, false), 0);
  const ulps = new SxxwSliderConfiguration(1, 1 + 4 * Number.EPSILON);
  assert.equal(ulps.nextValue(1, true), 1 + Number.EPSILON);
  assert.equal(ulps.nextValue(1 + 4 * Number.EPSILON, false), 1 + 3 * Number.EPSILON);
  const negative = new SxxwSliderConfiguration(-1 - 4 * Number.EPSILON, -1);
  assert.equal(negative.nextValue(-1, false), -1 - Number.EPSILON);
  assert.equal(negative.nextValue(-1 - 4 * Number.EPSILON, true), -1 - 3 * Number.EPSILON);
  const zero = new SxxwSliderConfiguration(-Number.MIN_VALUE, 0);
  assert.equal(zero.nextValue(-Number.MIN_VALUE, true), 0);
  assert.equal(zero.nextValue(0, false), -Number.MIN_VALUE);
});

test('small finite slider domains still snap to a clearly representable step grid', () => {
  const slider = new SxxwSliderConfiguration(0, 1e-20, 3e-21);
  assert.equal(slider.normalize(4.5e-21), 6e-21);
  assert.equal(slider.normalize(4.4e-21), 3e-21);
  assert.equal(slider.normalize(slider.normalize(4.5e-21)), 6e-21);
  assert.equal(slider.nextValue(9e-21, true), 1e-20);
  assert.equal(slider.nextValue(1e-20, false), 9e-21);
});

test('dense discrete grids use neighboring representable values when the quotient overflows', () => {
  const dense = new SxxwSliderConfiguration(0, 1, Number.MIN_VALUE);
  assert.equal(dense.nextValue(0.5, true), 0.5000000000000001);
  assert.equal(dense.nextValue(0.5, false), 0.49999999999999994);
  assert.equal(dense.nextValue(1, false), 0.9999999999999999);
});

test('normalization is exactly idempotent across negative decimal grids', () => {
  for (const minimum of [-10, -3.5, -1, -0.7]) {
    for (const step of [0.1, 0.2, 0.3, 0.05, 0.07]) {
      const slider = new SxxwSliderConfiguration(minimum, 2, step);
      for (let sample = 0; sample <= 120; sample++) {
        const once = slider.normalize(minimum + (2 - minimum) * sample / 120);
        assert.equal(slider.normalize(once), once, `min=${minimum} step=${step} sample=${sample}`);
      }
    }
  }
});

test('numeric filtering accepts a minus only at the ungrouped raw start', () => {
  assert.equal(sxxwFormatNumberEdit(new SxxwTextEdit('a-1')).canonical, '1');
});

test('number separators cannot be a surrogate code unit', () => {
  assert.throws(() => new SxxwNumberFormatOptions('\ud800', '.'));
});

test('slider keyboard moves to the neighboring grid endpoint including a short final segment', () => {
  const slider = new SxxwSliderConfiguration(0, 10, 3);
  assert.equal(slider.nextValue(10, false), 9);
  assert.equal(slider.nextValue(9, true), 10);
  assert.equal(slider.nextValue(3, false), 0);
});

function sliderInteraction(value, configuration = new SxxwSliderConfiguration()) {
  const slider = new ProductionSliderInteraction();
  const events = [];
  slider.configuration = configuration;
  slider.value = value;
  slider.externalValue();
  slider.onStart = (next) => events.push(['start', next]);
  slider.onValueChange = (next) => events.push(['change', next]);
  slider.onEnd = (next) => events.push(['end', next]);
  slider.onCancel = (next) => events.push(['cancel', next]);
  return { slider, events };
}

test('slider ends an accessibility operation with no native movement and accepts later host updates', () => {
  for (const value of [50, 49.1234567, 100]) {
    const { slider, events } = sliderInteraction(value);
    const position = Math.fround(slider.nativePosition);
    slider.nativeChange(position, SliderChangeMode.Begin);
    slider.nativeChange(position, SliderChangeMode.End);
    slider.value = 60;
    slider.externalValue();
    flushSliderFrames();
    assert.deepEqual(events, [['start', value], ['end', value]], `unchanged position from ${value}`);
    assert.equal(slider.nativePosition, 0.6 * nativeSliderMaximum);
  }
});

test('slider native accessibility increments and decrements use the logical neighboring values', () => {
  const { slider, events } = sliderInteraction(9, new SxxwSliderConfiguration(0, 10, 3));
  slider.onValueChange = (next) => {
    events.push(['change', next]);
    slider.value = next;
    slider.externalValue();
  };
  for (const direction of [1, -1]) {
    const position = Math.fround(slider.nativePosition);
    const next = Math.fround(position + direction * Math.fround(nativeSliderStep));
    assert.notEqual(next, position, 'native step survives Float32 rounding');
    slider.nativeChange(position, SliderChangeMode.Begin);
    slider.nativeChange(next, SliderChangeMode.End);
    flushSliderFrames();
  }
  assert.deepEqual(events, [['start', 9], ['change', 10], ['end', 10], ['start', 10], ['change', 9], ['end', 9]]);
});

test('slider ignores native reports whose operation has already been cleared', () => {
  const { slider, events } = sliderInteraction(50);
  const moved = Math.fround(slider.nativePosition + nativeSliderStep);
  slider.nativeChange(moved, SliderChangeMode.Moving);
  slider.nativeChange(moved, SliderChangeMode.Click);
  slider.nativeChange(moved, SliderChangeMode.End);
  flushSliderFrames();
  assert.deepEqual(events, []);
});

function touchSlider(slider, type, x, y = 20) {
  slider.touch({ type, changedTouches: [{ id: 1, x, y }] });
}

test('slider taps and drags use the visible track midpoint even when ArkUI quantizes below it', () => {
  for (const rtl of [false, true]) {
    const { slider, events } = sliderInteraction(150, new SxxwSliderConfiguration(0, 300, 2));
    slider.trackWidth = 310;
    slider.rtl = rtl;
    const midpoint = rtl ? 305 - 83 : 5 + 83;

    slider.nativeChange(500000, SliderChangeMode.Begin);
    touchSlider(slider, TouchType.Down, midpoint);
    slider.nativeChange(276666.625, SliderChangeMode.Click);
    slider.nativeChange(276666.625, SliderChangeMode.End);
    touchSlider(slider, TouchType.Up, midpoint);
    flushSliderFrames();
    assert.deepEqual(events.splice(0), [['start', 150], ['change', 84], ['end', 84]]);

    slider.nativeChange(500000, SliderChangeMode.Begin);
    touchSlider(slider, TouchType.Down, 155);
    slider.nativeChange(276666.625, SliderChangeMode.Moving);
    touchSlider(slider, TouchType.Move, midpoint);
    assert.deepEqual(events, [['start', 150], ['change', 84]]);
    slider.nativeChange(276666.625, SliderChangeMode.End);
    touchSlider(slider, TouchType.Up, midpoint);
    flushSliderFrames();
    assert.deepEqual(events, [['start', 150], ['change', 84], ['end', 84]]);
  }
});

test('slider accepts taps beyond the native thumb track and cancels a pointer exactly once', () => {
  const { slider, events } = sliderInteraction(0, new SxxwSliderConfiguration(0, 300, 2));
  slider.trackWidth = 310;
  slider.nativeChange(0, SliderChangeMode.Begin);
  touchSlider(slider, TouchType.Down, 13);
  slider.nativeChange(0, SliderChangeMode.End);
  touchSlider(slider, TouchType.Up, 13);
  flushSliderFrames();
  assert.deepEqual(events.splice(0), [['start', 0], ['change', 8], ['end', 8]]);

  slider.nativeChange(0, SliderChangeMode.Begin);
  touchSlider(slider, TouchType.Down, 13);
  slider.nativeChange(276666.625, SliderChangeMode.Moving);
  touchSlider(slider, TouchType.Move, 88);
  slider.nativeChange(276666.625, SliderChangeMode.End);
  touchSlider(slider, TouchType.Cancel, 88);
  flushSliderFrames();
  assert.deepEqual(events, [['start', 0], ['change', 84], ['cancel', 84]]);
});

test('slider drags from visible endpoints without native movement and restores a rejected value', () => {
  for (const rtl of [false, true]) {
    const { slider, events } = sliderInteraction(0, new SxxwSliderConfiguration(0, 300, 2));
    slider.trackWidth = 310;
    slider.rtl = rtl;
    const endpoint = rtl ? 305 : 5;
    const inner = rtl ? endpoint - 8 : endpoint + 8;
    slider.nativeChange(0, SliderChangeMode.Begin);
    touchSlider(slider, TouchType.Down, endpoint);
    touchSlider(slider, TouchType.Move, inner);
    assert.deepEqual(events, [['start', 0], ['change', 8]]);
    slider.nativeChange(0, SliderChangeMode.End);
    touchSlider(slider, TouchType.Up, inner);
    assert.equal(slider.fraction, 8 / 300);
    flushSliderFrames();
    assert.equal(slider.fraction, 0);
    assert.deepEqual(events, [['start', 0], ['change', 8], ['end', 8]]);
  }
});

test('slider leaves a vertical scroll to its parent and reports cancellation without a change', () => {
  const { slider, events } = sliderInteraction(150, new SxxwSliderConfiguration(0, 300, 2));
  slider.trackWidth = 310;
  slider.nativeChange(500000, SliderChangeMode.Begin);
  touchSlider(slider, TouchType.Down, 88, 20);
  touchSlider(slider, TouchType.Move, 89, 40);
  touchSlider(slider, TouchType.Move, 255, 40);
  slider.nativeChange(850000, SliderChangeMode.End);
  touchSlider(slider, TouchType.Cancel, 255, 40);
  flushSliderFrames();
  assert.deepEqual(events, [['start', 150], ['cancel', 150]]);
});

test('slider keyboard commands cannot finish an active pointer operation', () => {
  const { slider, events } = sliderInteraction(50);
  slider.trackWidth = 110;
  touchSlider(slider, TouchType.Down, 55);
  touchSlider(slider, TouchType.Move, 85);
  assert.equal(slider.handleKey({ type: KeyType.Down, keyCode: KeyCode.KEYCODE_DPAD_LEFT }), true);
  assert.deepEqual(events, [['start', 50], ['change', 80]]);
  touchSlider(slider, TouchType.Up, 105);
  flushSliderFrames();
  assert.deepEqual(events, [['start', 50], ['change', 80], ['change', 100], ['end', 100]]);
});

test('slider keyboard reverses horizontal directions in RTL and reaches both endpoints', () => {
  const { slider, events } = sliderInteraction(9, new SxxwSliderConfiguration(0, 10, 3));
  slider.rtl = true;
  slider.onValueChange = (next) => {
    events.push(['change', next]);
    slider.value = next;
    slider.externalValue();
  };
  for (const keyCode of [KeyCode.KEYCODE_DPAD_LEFT, KeyCode.KEYCODE_DPAD_RIGHT,
    KeyCode.KEYCODE_MOVE_HOME, KeyCode.KEYCODE_MOVE_END]) {
    assert.equal(slider.handleKey({ type: KeyType.Down, keyCode }), true);
    flushSliderFrames();
  }
  assert.deepEqual(events, [
    ['start', 9], ['change', 10], ['end', 10],
    ['start', 10], ['change', 9], ['end', 9],
    ['start', 9], ['change', 0], ['end', 0],
    ['start', 0], ['change', 10], ['end', 10],
  ]);
});

test('slider does not restore a stale preview when the change callback disables the control', () => {
  const { slider, events } = sliderInteraction(50);
  slider.trackWidth = 110;
  slider.onValueChange = (next) => {
    events.push(['change', next]);
    slider.isDisabled = true;
    slider.availabilityChanged();
  };
  touchSlider(slider, TouchType.Down, 55);
  touchSlider(slider, TouchType.Move, 85);
  touchSlider(slider, TouchType.Up, 105);
  flushSliderFrames();
  assert.equal(slider.fraction, 0.5);
  assert.deepEqual(events, [['start', 50], ['change', 80]]);
});

test('slider pointer endpoints remain exact even across cancellation-prone asymmetric bounds', () => {
  const slider = new SxxwSliderConfiguration(-1e20, 1);
  assert.equal(slider.fromFraction(0), -1e20);
  assert.equal(slider.fromFraction(1), 1);
  assert.equal(new SxxwSliderConfiguration(-1e20, 1, 1e20).nextValue(1, false), 0);
});

test('slider keyboard compares rounded grid candidates without skipping tiny tails or large indexes', () => {
  const tail = new SxxwSliderConfiguration(0, 9.000000000000002, 3);
  assert.equal(tail.nextValue(tail.maximum, false), 9);
  assert.equal(tail.nextValue(9, true), tail.maximum);
  const large = new SxxwSliderConfiguration(0, 2 ** 52, 1);
  assert.equal(large.nextValue(2 ** 51, false), 2 ** 51 - 1);
  assert.equal(large.nextValue(2 ** 51, true), 2 ** 51 + 1);
  const huge = new SxxwSliderConfiguration(-1e16, 1, 1);
  assert.equal(huge.normalize(0.4), 0);
  assert.equal(huge.nextValue(0, false), -1);
  assert.equal(huge.nextValue(0, true), 1);
});

test('slider preserves the exact local grid when its wide-domain product loses low bits', () => {
  const minimum = -10_000_000_000_000_000n;
  const maximum = 1n;
  for (const step of [3n, 11n]) {
    const slider = new SxxwSliderConfiguration(Number(minimum), Number(maximum), Number(step));
    const lastIndex = (maximum - minimum - 1n) / step;
    const grid = [3n, 2n, 1n, 0n].map(offset => Number(minimum + (lastIndex - offset) * step));
    grid.push(slider.maximum);
    for (let index = 1; index < grid.length - 1; index++) {
      const point = grid[index];
      assert.equal(slider.normalize(point), point);
      assert.equal(slider.nextValue(point, false), grid[index - 1]);
      assert.equal(slider.nextValue(point, true), grid[index + 1]);
    }
    assert.equal(slider.nextValue(slider.maximum, false), grid.at(-2));
  }
});

test('slider compares real candidates across a rounded quotient and a one-ULP tail', () => {
  const minimum = -10_000_000_000_000_000;
  const slider = new SxxwSliderConfiguration(minimum, -1 + Number.EPSILON / 2, 3);
  assert.equal(Math.floor((-7 - minimum) / 3), 3_333_333_333_333_330);
  assert.equal(slider.normalize(-7), -7);
  assert.equal(slider.nextValue(-7, false), -10);
  assert.equal(slider.nextValue(-7, true), -4);
  assert.equal(slider.nextValue(-4, true), -1);
  assert.equal(slider.nextValue(-1, true), slider.maximum);
  assert.equal(slider.nextValue(slider.maximum, false), -1);
});

function assertExactLargeSliderGrid(minimum, maximum, step) {
  const slider = new SxxwSliderConfiguration(minimum, maximum, step);
  // These doubles are integers, so the oracle can multiply and add before rounding to binary64.
  const start = BigInt(minimum);
  const end = BigInt(maximum);
  const stride = BigInt(step);
  const grid = [];
  for (let tick = start; tick < end; tick += stride) {
    const rounded = Number(tick);
    if (rounded < maximum) grid.push(rounded);
  }
  grid.push(maximum);
  assert.equal(slider.fromFraction(0), minimum);
  assert.equal(slider.fromFraction(1), maximum);
  for (let index = 0; index < grid.length; index++) {
    const point = grid[index];
    assert.equal(slider.normalize(point), point, `normalize at index ${index}`);
    assert.equal(slider.nextValue(point, false), grid[Math.max(0, index - 1)], `previous at index ${index}`);
    assert.equal(slider.nextValue(point, true), grid[Math.min(grid.length - 1, index + 1)], `next at index ${index}`);
  }
}

test('slider rounds the negative same-sign grid near the double limit once', () => {
  const limit = Number.MAX_VALUE;
  assertExactLargeSliderGrid(-limit, -limit / 2, limit / 8);
});

test('slider rounds the positive same-sign grid near the double limit once', () => {
  assertExactLargeSliderGrid(1.304336639952515e308, Number.MAX_VALUE, 4.0606683867193165e306);
});

test('slider keeps a tiny positive minimum that breaks a large product midpoint', () => {
  const step = 3.511119404027963e305;
  const lower = 1.0533358212083889e306;
  const upper = 1.053335821208389e306;
  assert.equal(BigInt(lower) + BigInt(upper), 6n * BigInt(step), 'the third product sits at the midpoint');
  const slider = new SxxwSliderConfiguration(Number.MIN_VALUE, 4 * step, step);
  assert.equal(slider.nextValue(2 * step, true), upper);
  assert.equal(slider.nextValue(slider.maximum, false), upper);
  assert.equal(slider.normalize(upper), upper);
});

test('slider skips representable values that are absent from a near-ULP grid', () => {
  const unit = Number.EPSILON;
  const minimum = 1.5;
  const slider = new SxxwSliderConfiguration(minimum, minimum + 10 * unit, 1.25 * unit);
  assert.equal(slider.normalize(minimum + 3 * unit), minimum + 4 * unit);
  assert.equal(slider.nextValue(minimum + 2 * unit, true), minimum + 4 * unit);
  assert.equal(slider.nextValue(minimum + 4 * unit, false), minimum + 2 * unit);
});

test('slider remainder stepping tries the next grid point if the first rounds to the current value', () => {
  const slider = new SxxwSliderConfiguration(-1e16, 1, 0.01);
  assert.equal(slider.nextValue(0.01816681711721685, false), 0.008166817117216847);
});

test('disabled date collection cannot be mutated through a caller-owned array or returned view', () => {
  const disabled = [new SxxwCivilDate(2026, 12, 4)];
  const rules = new SxxwDateConstraints(undefined, undefined, disabled);
  disabled.push(new SxxwCivilDate(2026, 12, 5));
  rules.disabledDates.push(new SxxwCivilDate(2026, 12, 6));
  assert.equal(rules.allows(new SxxwCivilDate(2026, 12, 4)), false);
  assert.equal(rules.allows(new SxxwCivilDate(2026, 12, 5)), true);
  assert.equal(rules.allows(new SxxwCivilDate(2026, 12, 6)), true);
});

test('range draft restarts on earlier days, disabled crossings and invalidated anchors without swapping or committing', () => {
  const date = d => new SxxwCivilDate(2026, 12, d), rules = new SxxwDateConstraints(undefined, undefined, [date(3)]);
  const anchor = new SxxwDateRangeDraft().selecting(date(1), rules);
  assert.equal(anchor.complete, undefined);
  const crossed = anchor.selecting(date(5), rules);
  assert.equal(crossed.start.key, date(5).key); assert.equal(crossed.end, undefined);
  assert.equal(crossed.selecting(date(6), rules).complete.end.key, date(6).key);
  const invalidated = new SxxwDateRangeDraft(date(1)).selecting(date(5), new SxxwDateConstraints(date(2)));
  assert.equal(invalidated.start.key, date(5).key); assert.equal(invalidated.end, undefined);
  const earlier = new SxxwDateRangeDraft(date(6)).selecting(date(5), rules);
  assert.equal(earlier.start.key, date(5).key); assert.equal(earlier.end, undefined);
  assert.equal(new SxxwDateRangeDraft(date(5)).selecting(date(5), rules).complete.start.key, date(5).key);
});

test('slider validates finite inputs and snaps to a grid containing both endpoints with upward ties', () => {
  const slider = new SxxwSliderConfiguration(0, 10, 3);
  for (const [value, expected] of [[-10, 0], [1.5, 3], [9.4, 9], [9.5, 10], [100, 10]]) assert.equal(slider.normalize(value), expected);
  assert.equal(new SxxwSliderConfiguration(0, 10, 20).normalize(5), 10);
  assert.equal(new SxxwSliderConfiguration(0, 10).normalize(3.1415), 3.1415);
  assert.throws(() => slider.normalize(NaN)); assert.throws(() => slider.normalize(Infinity));
  for (const args of [[1, 1], [2, 1], [0, Infinity], [0, 10, 0], [0, 10, NaN]]) assert.throws(() => new SxxwSliderConfiguration(...args));
  const fractional = new SxxwSliderConfiguration(0, 1, 0.1);
  assert.equal(fractional.normalize(0.15), 0.2);
  assert.equal(fractional.normalize(0.149999), 0.1);
  assert.equal(fractional.normalize(0.1), 0.1);
  assert.equal(fractional.normalize(fractional.normalize(0.15)), 0.2);
});

test('range constraints check internal disabled dates without scanning every calendar day', () => {
  const date = d => new SxxwCivilDate(2026, 12, d), rules = new SxxwDateConstraints(date(2), date(20), [date(10)]);
  assert.equal(rules.allows(date(1)), false); assert.equal(rules.allows(date(21)), false);
  assert.equal(rules.allowsRange(new SxxwCivilDateRange(date(3), date(6))), true);
  assert.equal(rules.allowsRange(new SxxwCivilDateRange(date(3), date(12))), false);
  assert.equal(rules.allowsRange(new SxxwCivilDateRange(date(3), date(3))), true);
  assert.throws(() => new SxxwDateConstraints(date(20), date(2)));
});

test('number formatting preserves string drafts, fractional zeros, reverse selection and active composing', () => {
  for (const raw of ['-', '.', '-.', '1234.']) {
    const result = sxxwFormatNumberEdit(new SxxwTextEdit(raw));
    assert.equal(result.canonical, raw); assert.equal(result.editing.text, raw === '1234.' ? '1,234.' : raw);
  }
  const reverse = sxxwFormatNumberEdit(new SxxwTextEdit('12345.60', 5, 1));
  assert.equal(reverse.editing.text, '12,345.60'); assert.equal(reverse.editing.selectionStart, 6); assert.equal(reverse.editing.selectionEnd, 1);
  assert.equal(sxxwFormatNumberEdit(new SxxwTextEdit('1,234', 2, 5)).editing.selectionStart, 2);
  assert.equal(sxxwNumberDisplay('-1234.50', new SxxwNumberFormatOptions('.', ',')), '-1.234,50');
  const composing = new SxxwTextEdit('拼音1234', 2, 1, 0, 2);
  assert.equal(sxxwFormatNumberEdit(composing).editing, composing);
});

test('number separator changes preserve the side of each UTF-16 endpoint', () => {
  const source = new SxxwNumberFormatOptions();
  const target = new SxxwNumberFormatOptions('.', ',');
  for (const [start, end] of [[2, 2], [3, 3], [2, 3], [3, 2], [2, 6], [6, 2]]) {
    const next = sxxwReformatNumberEdit(new SxxwTextEdit('12,345.60', start, end), source, target);
    assert.equal(next.canonical, '12345.60');
    assert.equal(next.editing.text, '12.345,60');
    assert.deepEqual([next.editing.selectionStart, next.editing.selectionEnd], [start, end]);
    const roundTrip = sxxwReformatNumberEdit(next.editing, target, source);
    assert.deepEqual([roundTrip.editing.selectionStart, roundTrip.editing.selectionEnd], [start, end]);
  }
});

test('number host updates preserve a selection across format changes and regroup only when the boundary exists', () => {
  const source = new SxxwNumberFormatOptions();
  const target = new SxxwNumberFormatOptions('.', ',');
  const selection = new SxxwTextEdit('12,345.60', 3, 2);
  for (const format of [source, target]) {
    const next = sxxwReformatNumberEdit(selection, source, format, '22345.60');
    assert.equal(next.canonical, '22345.60');
    assert.equal(next.editing.text, format === source ? '22,345.60' : '22.345,60');
    assert.deepEqual([next.editing.selectionStart, next.editing.selectionEnd], [3, 2]);
  }
  const regrouped = sxxwReformatNumberEdit(selection, source, target, '2345.60');
  assert.equal(regrouped.editing.text, '2.345,60');
  assert.deepEqual([regrouped.editing.selectionStart, regrouped.editing.selectionEnd], [3, 3]);
  const composing = new SxxwTextEdit('12,345.60', 3, 2, 0, 2);
  assert.equal(sxxwReformatNumberEdit(composing, source, target, '22345.60').editing, composing);
});

test('number Backspace crosses a regenerated grouping separator and then reaches the preceding digit', () => {
  const source = new SxxwNumberFormatOptions();
  const swapped = new SxxwNumberFormatOptions('.', ',');
  const first = sxxwReformatUserNumberEdit(new SxxwTextEdit('12,345.60', 3), new SxxwTextEdit('12345.60', 2), source, swapped);
  assert.equal(first.editing.text, '12.345,60');
  assert.equal(first.canonical, '12345.60');
  assert.equal(first.editing.selectionStart, 2);
  const second = sxxwReformatUserNumberEdit(first.editing, new SxxwTextEdit('1.345,60', 1), swapped, swapped);
  assert.equal(second.canonical, '1345.60');
  const forward = sxxwReformatUserNumberEdit(new SxxwTextEdit('12,345', 2), new SxxwTextEdit('12345', 2), source, source);
  assert.equal(forward.editing.selectionStart, 3);
  const reverseRange = sxxwReformatUserNumberEdit(new SxxwTextEdit('12,345', 3, 2), new SxxwTextEdit('12345', 4, 2), source, source);
  assert.deepEqual([reverseRange.editing.selectionStart, reverseRange.editing.selectionEnd], [5, 3]);
  const composing = new SxxwTextEdit('12345', 2, 2, 0, 2);
  assert.equal(sxxwReformatUserNumberEdit(new SxxwTextEdit('12,345', 3), composing, source, source).editing, composing);
});

test('native single deletion crosses collapsed grouping boundaries and leaves digit selections to the editor', () => {
  const text = '12.345,60';
  const format = new SxxwNumberFormatOptions('.', ',');
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 3), format, false), 2);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 2), format, true), 3);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 2), format, false), undefined);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 3), format, true), undefined);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 7), format, false), undefined);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 4, 2), format, false), undefined);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 3, 3, 1, 4), format, false), undefined);
});

test('deleting a selection containing only the grouping separator moves to the intended side', () => {
  const text = '12.345,60';
  const format = new SxxwNumberFormatOptions('.', ',');
  for (const [start, end] of [[2, 3], [3, 2]]) {
    const selected = new SxxwTextEdit(text, start, end);
    assert.equal(sxxwNumberGroupingDeleteCaret(selected, format, false), 2);
    assert.equal(sxxwNumberGroupingDeleteCaret(selected, format, true), 3);
  }
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 6, 7), format, true), undefined);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 2, 3, 1, 4), format, false), undefined);
});

test('progress and count badges validate states without inferring completion or mutating host content', () => {
  assert.equal(sxxwProgressValue(undefined), undefined); assert.equal(sxxwProgressValue(-2), 0); assert.equal(sxxwProgressValue(3), 1);
  assert.throws(() => sxxwProgressValue(NaN)); assert.throws(() => sxxwProgressValue(Infinity));
  assert.equal(sxxwCountBadgeText(0), ''); assert.equal(sxxwCountBadgeText(0, 99, true), '0'); assert.equal(sxxwCountBadgeText(120), '99+');
  for (const args of [[-1], [1.5], [Infinity], [1, 0]]) assert.throws(() => sxxwCountBadgeText(...args));
});

test('a format change during composing preserves old display bytes, then commits with source separators', () => {
  const source = new SxxwNumberFormatOptions(',', '.'), target = new SxxwNumberFormatOptions('.', ',');
  const marked = new SxxwTextEdit('1,234.56', 8, 2, 2, 4);
  assert.equal(sxxwReformatNumberEdit(marked, source, target).editing, marked);
  const result = sxxwReformatNumberEdit(new SxxwTextEdit(marked.text, 8, 2), source, target);
  assert.equal(result.canonical, '1234.56'); assert.equal(result.editing.text, '1.234,56');
  assert.equal(result.editing.selectionStart, 8); assert.equal(result.editing.selectionEnd, 2);
  assert.equal(result.canonicalSelectionStart, 7); assert.equal(result.canonicalSelectionEnd, 1);
});

test('production calendar retains equal constraint copies and applies real bounds and disabled-set updates without losing the draft', () => {
  const day = d => new SxxwCivilDate(2026, 12, d), draft = new SxxwCalendarDraft();
  draft.reset(day(7), undefined, day(1));
  assert.equal(draft.syncConstraints(new SxxwDateConstraints()), true, 'initial empty constraints must initialize');
  const initiallyEmpty = draft.constraints;
  assert.equal(draft.syncConstraints(new SxxwDateConstraints()), false); assert.equal(draft.constraints, initiallyEmpty);
  const first = new SxxwDateConstraints(day(1), day(31), [day(10), day(12)]);
  assert.equal(draft.syncConstraints(first), true);
  const selected = draft.single, revision = draft.revision;
  assert.equal(draft.syncConstraints(new SxxwDateConstraints(day(1), day(31), [day(12), day(10), day(12)])), false);
  assert.equal(draft.constraints, first, 'equal copies must not replace the observed constraints');
  assert.equal(draft.single, selected); assert.equal(draft.revision, revision); assert.equal(draft.canConfirm(), true);
  assert.equal(draft.syncConstraints(new SxxwDateConstraints(day(20), day(31), [day(10), day(12)])), true);
  assert.equal(draft.canConfirm(), false); assert.equal(draft.single, selected);
  assert.equal(draft.syncConstraints(new SxxwDateConstraints(day(1), day(31), [day(7), day(10), day(12)])), true);
  assert.equal(draft.canConfirm(), false, 'a changed disabled set must apply');
  draft.reset(day(31), undefined, day(1));
  assert.equal(draft.syncConstraints(new SxxwDateConstraints(day(1), day(30), [day(10), day(12)])), true);
  assert.equal(draft.canConfirm(), false, 'a changed maximum must apply');
  assert.equal(draft.syncConstraints(new SxxwDateConstraints(day(1), day(31), [day(10), day(12)])), true);
  assert.equal(draft.canConfirm(), true);
  assert.equal(draft.syncConstraints(new SxxwDateConstraints()), true, 'removing every constraint must apply');
  assert.equal(draft.constraints.minimum, undefined); assert.equal(draft.constraints.maximum, undefined);
  assert.deepEqual(draft.constraints.disabledDates, []); assert.equal(draft.canConfirm(), true);
  const cleared = draft.constraints;
  assert.equal(draft.syncConstraints(new SxxwDateConstraints()), false); assert.equal(draft.constraints, cleared);
});

test('production calendar retains equal weekday copies and updates complete text and ordering', () => {
  const draft = new SxxwCalendarDraft(), labels = ['一', '二', '三', '四', '五', '六', '日'];
  assert.equal(draft.syncWeekLabels([]), true, 'initial empty labels must initialize');
  const initiallyEmpty = draft.weekLabels;
  assert.equal(draft.syncWeekLabels([]), false); assert.equal(draft.weekLabels, initiallyEmpty);
  assert.equal(draft.syncWeekLabels(labels), true);
  const retained = draft.weekLabels;
  assert.equal(draft.syncWeekLabels([...labels]), false); assert.equal(draft.weekLabels, retained);
  labels[0] = '宿主修改'; assert.equal(draft.weekLabels[0], '一', 'the stored labels must not alias a mutable host array');
  assert.equal(draft.syncWeekLabels(['二', '一', '三', '四', '五', '六', '日']), true);
  assert.deepEqual(draft.weekLabels, ['二', '一', '三', '四', '五', '六', '日']);
  assert.equal(draft.syncWeekLabels(['二', '一', '三', '四', '五', '六', '星期日']), true);
  assert.equal(draft.weekLabels[6], '星期日');
  assert.equal(draft.syncWeekLabels(['a,b', 'c']), true);
  assert.equal(draft.syncWeekLabels(['a', 'b,c']), true, 'different labels must not collide through a delimiter');
  assert.equal(draft.syncWeekLabels([]), true, 'clearing previously nonempty labels must apply');
  assert.deepEqual(draft.weekLabels, []);
  const cleared = draft.weekLabels;
  assert.equal(draft.syncWeekLabels([]), false); assert.equal(draft.weekLabels, cleared);
});

test('production calendar draft emits only changed user selections and preserves reentrant host updates', () => {
  const day = d => new SxxwCivilDate(2026, 12, d), draft = new SxxwCalendarDraft(), snapshots = [];
  draft.onSingleDraft = value => { snapshots.push(value); draft.reset(day(9), undefined, day(1)); };
  draft.reset(day(3), undefined, day(1));
  draft.constraints = new SxxwDateConstraints(undefined, undefined, [day(10)]);
  assert.equal(snapshots.length, 0);
  draft.choose(day(3)); draft.choose(day(10)); assert.equal(snapshots.length, 0);
  draft.choose(day(7)); assert.equal(snapshots.length, 1); assert.equal(snapshots[0].key, day(7).key);
  assert.equal(draft.single.key, day(9).key, 'callback synchronization was overwritten after return');
  draft.range = true; draft.reset(undefined, undefined, day(1));
  draft.onRangeDraft = value => { snapshots.push(value); draft.reset(undefined, new SxxwCivilDateRange(day(12), day(13)), day(1)); };
  draft.choose(day(5)); const snapshot = snapshots[1];
  assert.equal(snapshot.start.key, day(5).key); assert.equal(snapshot.end, undefined);
  assert.equal(draft.dates.end.key, day(13).key); assert.equal(snapshot.end, undefined);
});

test('production calendar keeps confirmed results per presentation when a closed listener immediately reopens', async () => {
  const day = d => new SxxwCivilDate(2026, 12, d), draft = new SxxwCalendarDraft(), session = new SxxwPresentationSession();
  draft.session = session; const detach = session.attachPresenter();
  const first = session.open(), sequence = session.presentationSequence;
  draft.reset(day(3), undefined, day(1)); draft.choose(day(7));
  session.subscribe(() => {
    if (!session.isPresented && !session.isClosing && session.presentationSequence === sequence) {
      session.open(); draft.reset(day(3), undefined, day(1), true);
    }
  });
  draft.confirm(); session.acknowledgeDismissal(sequence); await first;
  assert.equal(session.presentationSequence, sequence + 1); assert.equal(draft.single.key, day(3).key);
  assert.equal(draft.takeSingle(sequence).key, day(7).key);
  assert.equal(draft.takeSingle(sequence), undefined, 'one immutable result must be consumed once');
  session.cancel(); session.acknowledgeDismissal(session.presentationSequence); detach();
});

test('window-local Popup geometry keeps a twelve-vp inset above a fixed keyboard without cumulative offset', () => {
  const viewport = new SxxwPopoverViewport(400, 800, 0, 24, 0, 24, 300);
  assert.equal(viewport.left, 12); assert.equal(viewport.top, 36); assert.equal(viewport.right, 388); assert.equal(viewport.bottom, 488);
  assert.equal(viewport.width, 376); assert.equal(viewport.height, 452);
  const dx = viewport.offsetX(300, 120), dy = viewport.offsetY(600, 200);
  assert.equal(dx, -32); assert.equal(dy, -312);
  assert.equal(viewport.offsetX(300 + dx - dx, 120), dx); assert.equal(viewport.offsetY(600 + dy - dy, 200), dy);
  assert.equal(viewport.offsetX(-20, 100), 32); assert.equal(viewport.offsetY(10, 100), 26);
  assert.equal(new SxxwPopoverViewport(400, 800, 0, 24, 0, 24).offsetY(600, 100), 0);
});

test('Popup content bounds combine public maximum, inset viewport and padding without a negative body', () => {
  assert.equal(sxxwPopoverContentWidth(280, new SxxwPopoverViewport(400, 800).width, 12), 256);
  assert.equal(sxxwPopoverContentWidth(280, new SxxwPopoverViewport(240, 800).width, 12), 192);
  assert.equal(sxxwPopoverContentWidth(500, new SxxwPopoverViewport(400, 800).width, 12), 352);
  assert.equal(sxxwPopoverContentWidth(20, 10, 12), 0);
});

test('inline production calendar confirms a draft without opening a presentation and cancel restores the host value', () => {
  const state = new SxxwCalendarDraft();
  const committed = new SxxwCivilDate(2026, 12, 3);
  state.inline = true;
  state.reset(committed, undefined, committed);
  const requested = [];
  state.onInlineConfirm = () => requested.push(state.single.key);
  state.onInlineCancel = () => state.reset(committed, undefined, committed);
  state.choose(new SxxwCivilDate(2026, 12, 4));
  assert.deepEqual(requested, []);
  assert.equal(state.session.isPresented, false);
  state.confirm();
  assert.deepEqual(requested, ['2026-12-04']);
  assert.equal(state.session.isPresented, false);
  assert.equal(committed.key, '2026-12-03');
  state.cancel();
  assert.equal(state.single.key, committed.key);
  state.constraints = new SxxwDateConstraints(new SxxwCivilDate(2026, 12, 20));
  state.confirm();
  assert.deepEqual(requested, ['2026-12-04']);
});

test('inline range uses the shared draft, refuses incomplete confirmation and preserves a reentrant host rewrite', () => {
  const state = new SxxwCalendarDraft();
  state.range = true;
  state.inline = true;
  const initial = new SxxwCivilDateRange(new SxxwCivilDate(2026, 12, 3), new SxxwCivilDate(2026, 12, 5));
  state.reset(undefined, initial, initial.start);
  const requested = [];
  state.onInlineConfirm = () => {
    requested.push(state.dates.complete.start.key + '/' + state.dates.complete.end.key);
    state.reset(undefined, initial, initial.start);
  };
  state.choose(new SxxwCivilDate(2026, 12, 6));
  state.confirm();
  assert.deepEqual(requested, []);
  state.choose(new SxxwCivilDate(2026, 12, 7));
  state.confirm();
  assert.deepEqual(requested, ['2026-12-06/2026-12-07']);
  assert.equal(state.dates.start.key, initial.start.key);
  assert.equal(state.dates.end.key, initial.end.key);
  assert.equal(state.session.isPresented, false);
});


test('production inline picker hooks reconcile same-value refusal and reentrant rewrites, while newer drafts and unmount win', () => {
  const day = d => new SxxwCivilDate(2026, 12, d), host = new ProductionSxxwDatePickerHost();
  host.value = day(3); host.draft.reset(host.value, undefined, day(1)); host.draft.choose(day(7));
  let requests = 0; host.onConfirm = () => requests++;
  host.confirmInline(); assert.equal(requests, 1); assert.equal(host.draft.single.key, day(7).key);
  flushInlineFrames(); assert.equal(host.draft.single.key, day(3).key, 'same-value refusal left uncommitted highlight');
  host.draft.choose(day(7)); host.onConfirm = () => { host.value = day(9); }; host.confirmInline();
  flushInlineFrames(); assert.equal(host.draft.single.key, day(9).key, 'reentrant host rewrite was not read back');
  host.draft.choose(day(7)); host.onConfirm = () => {}; host.confirmInline(); host.draft.choose(day(8)); host.draft.choose(day(7));
  flushInlineFrames(); assert.equal(host.draft.single.key, day(7).key, 'stale restore overwrote a newer draft with equal content');
  host.confirmInline(); host.cancelInline(); host.draft.choose(day(8)); flushInlineFrames();
  assert.equal(host.draft.single.key, day(8).key, 'cancel did not invalidate a queued confirmation');
  host.confirmInline(); host.mounted = false; flushInlineFrames(); assert.equal(host.draft.single.key, day(8).key);
});

test('production inline range hook restores rejected endpoints and never restores over a newer user month', () => {
  const day = d => new SxxwCivilDate(2026, 12, d), host = new ProductionSxxwDateRangePickerHost();
  host.value = new SxxwCivilDateRange(day(3), day(5)); host.draft.range = true;
  host.draft.reset(undefined, host.value, day(1)); host.draft.choose(day(6)); host.draft.choose(day(7));
  host.confirmInline(); flushInlineFrames();
  assert.equal(host.draft.dates.start.key, day(3).key); assert.equal(host.draft.dates.end.key, day(5).key);
  host.draft.choose(day(6)); host.draft.choose(day(7)); host.confirmInline(); host.draft.moveMonth(1);
  flushInlineFrames(); assert.equal(host.draft.month.month, 1); assert.equal(host.draft.month.year, 2027);
  assert.equal(host.draft.dates.start.key, day(6).key);
});
