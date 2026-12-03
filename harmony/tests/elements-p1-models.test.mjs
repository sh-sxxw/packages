import assert from 'node:assert/strict';
import test from 'node:test';
import { SxxwCalendarDraft } from './CalendarDraft.ts';
import { SxxwPresentationSession } from './ElementModels.ts';
import { SxxwPopoverViewport, sxxwPopoverContentWidth } from './ElementPopoverGeometry.ts';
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

test('native single deletion crosses only a collapsed grouping boundary in either direction', () => {
  const text = '12.345,60';
  const format = new SxxwNumberFormatOptions('.', ',');
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 3), format, false), 2);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 2), format, true), 3);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 2), format, false), undefined);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 3), format, true), undefined);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 7), format, false), undefined);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 3, 2), format, false), undefined);
  assert.equal(sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(text, 3, 3, 1, 4), format, false), undefined);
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
