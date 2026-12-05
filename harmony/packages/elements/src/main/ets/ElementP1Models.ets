/** Three distinct user-visible states; the P0 boolean Checkbox remains unchanged. */
export enum SxxwCheckState { Unchecked = 'unchecked', Checked = 'checked', Mixed = 'mixed' }

/** Matches the reference compact checkbox's explicit three-state cycle. */
export function nextSxxwCheckState(value: SxxwCheckState): SxxwCheckState {
  return value === SxxwCheckState.Unchecked ? SxxwCheckState.Checked :
    value === SxxwCheckState.Checked ? SxxwCheckState.Mixed : SxxwCheckState.Unchecked;
}

export function sxxwDaysInMonth(year: number, month: number): number {
  if (!Number.isInteger(year) || year < 1 || year > 9999 || !Number.isInteger(month) || month < 1 || month > 12) {
    throw new Error('A civil month requires year 1...9999 and month 1...12');
  }
  if (month === 2) { return year % 4 === 0 && (year % 100 !== 0 || year % 400 === 0) ? 29 : 28; }
  return [4, 6, 9, 11].includes(month) ? 30 : 31;
}

/** Gregorian calendar components, with no time zone, timestamp or JS Date normalization. */
export class SxxwCivilDate {
  readonly year: number;
  readonly month: number;
  readonly day: number;
  constructor(year: number, month: number, day: number) {
    const length: number = sxxwDaysInMonth(year, month);
    if (!Number.isInteger(day) || day < 1 || day > length) { throw new Error('Invalid Gregorian day'); }
    this.year = year; this.month = month; this.day = day;
  }
  get key(): string { return `${this.year.toString().padStart(4, '0')}-${this.month.toString().padStart(2, '0')}-${this.day.toString().padStart(2, '0')}`; }
  compare(other: SxxwCivilDate): number { return this.ordinal - other.ordinal; }
  equals(other: SxxwCivilDate | undefined): boolean { return other !== undefined && this.year === other.year && this.month === other.month && this.day === other.day; }
  /** 0001-01-01 is day 1, a Monday. */
  get ordinal(): number {
    const previous: number = this.year - 1;
    let result: number = previous * 365 + Math.floor(previous / 4) - Math.floor(previous / 100) + Math.floor(previous / 400) + this.day;
    for (let month: number = 1; month < this.month; month++) { result += sxxwDaysInMonth(this.year, month); }
    return result;
  }
  /** Monday is 0, Sunday is 6. */
  get weekday(): number { return (this.ordinal - 1) % 7; }
  addingDays(offset: number): SxxwCivilDate {
    if (!Number.isInteger(offset)) { throw new Error('Day offsets must be integers'); }
    return SxxwCivilDate.fromOrdinal(this.ordinal + offset);
  }
  addingMonths(offset: number): SxxwCivilDate {
    if (!Number.isInteger(offset)) { throw new Error('Month offsets must be integers'); }
    const total: number = (this.year - 1) * 12 + this.month - 1 + offset;
    if (total < 0 || total >= 9999 * 12) { throw new Error('Month lies outside the supported civil calendar'); }
    const year: number = Math.floor(total / 12) + 1;
    const month: number = total % 12 + 1;
    return new SxxwCivilDate(year, month, Math.min(this.day, sxxwDaysInMonth(year, month)));
  }
  static parse(key: string): SxxwCivilDate {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(key)) { throw new Error('Expected YYYY-MM-DD'); }
    return new SxxwCivilDate(Number(key.substring(0, 4)), Number(key.substring(5, 7)), Number(key.substring(8, 10)));
  }
  static fromOrdinal(ordinal: number): SxxwCivilDate {
    if (!Number.isInteger(ordinal) || ordinal < 1 || ordinal > 3652059) { throw new Error('Day lies outside the supported civil calendar'); }
    let lower: number = 1;
    let upper: number = 9999;
    while (lower < upper) {
      const middle: number = Math.ceil((lower + upper) / 2);
      if (new SxxwCivilDate(middle, 1, 1).ordinal <= ordinal) { lower = middle; } else { upper = middle - 1; }
    }
    let remaining: number = ordinal - new SxxwCivilDate(lower, 1, 1).ordinal + 1;
    let month: number = 1;
    while (remaining > sxxwDaysInMonth(lower, month)) { remaining -= sxxwDaysInMonth(lower, month); month++; }
    return new SxxwCivilDate(lower, month, remaining);
  }
}

/** Complete, ordered dates. A picker keeps incomplete anchors as private draft state. */
export class SxxwCivilDateRange {
  readonly start: SxxwCivilDate;
  readonly end: SxxwCivilDate;
  constructor(start: SxxwCivilDate, end: SxxwCivilDate) {
    if (start.compare(end) > 0) { throw new Error('A date range must be ordered'); }
    this.start = start; this.end = end;
  }
  equals(other: SxxwCivilDateRange | undefined): boolean { return other !== undefined && this.start.equals(other.start) && this.end.equals(other.end); }
}

/** Only an explicit disabled set is inspected, never an unbounded per-day scan. */
export class SxxwDateConstraints {
  readonly minimum: SxxwCivilDate | undefined;
  readonly maximum: SxxwCivilDate | undefined;
  private readonly disabled: SxxwCivilDate[];
  constructor(minimum?: SxxwCivilDate, maximum?: SxxwCivilDate, disabledDates: SxxwCivilDate[] = []) {
    if (minimum !== undefined && maximum !== undefined && minimum.compare(maximum) > 0) { throw new Error('Date bounds must be ordered'); }
    this.minimum = minimum; this.maximum = maximum; this.disabled = disabledDates.slice();
  }
  get disabledDates(): SxxwCivilDate[] { return this.disabled.slice(); }
  allows(date: SxxwCivilDate): boolean {
    return (this.minimum === undefined || date.compare(this.minimum) >= 0) &&
      (this.maximum === undefined || date.compare(this.maximum) <= 0) &&
      !this.disabled.some((disabled: SxxwCivilDate): boolean => disabled.equals(date));
  }
  allowsRange(range: SxxwCivilDateRange): boolean {
    return this.allows(range.start) && this.allows(range.end) &&
      !this.disabled.some((disabled: SxxwCivilDate): boolean => disabled.compare(range.start) >= 0 && disabled.compare(range.end) <= 0);
  }
}

/** Incomplete range editing is distinct from the host's complete committed value. */
export class SxxwDateRangeDraft {
  readonly start: SxxwCivilDate | undefined;
  readonly end: SxxwCivilDate | undefined;
  constructor(start?: SxxwCivilDate, end?: SxxwCivilDate) { this.start = start; this.end = end; }
  selecting(date: SxxwCivilDate, constraints: SxxwDateConstraints): SxxwDateRangeDraft {
    if (!constraints.allows(date)) { return this; }
    if (this.start === undefined || this.end !== undefined || date.compare(this.start) < 0 || !constraints.allows(this.start)) { return new SxxwDateRangeDraft(date); }
    const candidate: SxxwCivilDateRange = new SxxwCivilDateRange(this.start, date);
    return constraints.allowsRange(candidate) ? new SxxwDateRangeDraft(this.start, date) : new SxxwDateRangeDraft(date);
  }
  get complete(): SxxwCivilDateRange | undefined { return this.start === undefined || this.end === undefined ? undefined : new SxxwCivilDateRange(this.start, this.end); }
}

/** Adjacent IEEE754 finite value, using API12 typed-buffer primitives without BigInt. */
function adjacentSxxwFloat(value: number, forward: boolean): number {
  if (value === 0) { return forward ? Number.MIN_VALUE : -Number.MIN_VALUE; }
  const bytes: DataView = new DataView(new ArrayBuffer(8)); bytes.setFloat64(0, value, false);
  let high: number = bytes.getUint32(0, false), low: number = bytes.getUint32(4, false);
  if (forward === (value > 0)) {
    if (low === 4294967295) { low = 0; high++; } else { low++; }
  } else {
    if (low === 0) { low = 4294967295; high--; } else { low--; }
  }
  bytes.setUint32(0, high, false); bytes.setUint32(4, low, false); return bytes.getFloat64(0, false);
}

/** FastTwoSum residual, with the larger term subtracted from the rounded sum. */
function sxxwSumError(first: number, second: number, sum: number): number {
  if (Math.abs(first) >= Math.abs(second)) { return second - (sum - first); }
  return first - (sum - second);
}

/** Preserve an inexact residual's low bit before the final round-to-nearest. */
function sxxwOddRoundedSum(first: number, second: number): number {
  const sum: number = first + second;
  const error: number = sxxwSumError(first, second, sum);
  if (error === 0) { return sum; }
  const bits: DataView = new DataView(new ArrayBuffer(8));
  bits.setFloat64(0, sum, false);
  return bits.getUint32(4, false) % 2 === 0 ? adjacentSxxwFloat(sum, error > 0) : sum;
}

export class SxxwSliderConfiguration {
  readonly minimum: number;
  readonly maximum: number;
  readonly step: number | undefined;
  constructor(minimum: number = 0, maximum: number = 100, step?: number) {
    if (!Number.isFinite(minimum) || !Number.isFinite(maximum) || minimum >= maximum ||
      !Number.isFinite(maximum - minimum) || (step !== undefined && (!Number.isFinite(step) || step <= 0))) {
      throw new Error('Slider requires a finite increasing interval and optional positive finite step');
    }
    this.minimum = minimum; this.maximum = maximum; this.step = step;
  }
  normalize(value: number): number {
    if (!Number.isFinite(value)) { throw new Error('Slider value must be finite'); }
    const bounded: number = Math.max(this.minimum, Math.min(this.maximum, value));
    const step: number | undefined = this.step;
    if (step === undefined || bounded === this.minimum || bounded === this.maximum) { return bounded; }
    const index: number = Math.floor((bounded - this.minimum) / step);
    let lower: number;
    let upper: number;
    if (index >= Number.MAX_SAFE_INTEGER) {
      const remainder: number = this.gridRemainder(bounded, step);
      lower = this.clamp(bounded - remainder);
      upper = this.clamp(bounded + (step - remainder));
    } else {
      lower = this.gridValue(index, step);
      upper = this.gridValue(index + 1, step);
      // Quotient rounding can place a computed candidate on the wrong side.
      if (lower > bounded) { upper = lower; lower = this.gridValue(index - 1, step); }
      else if (upper < bounded) { lower = upper; upper = this.gridValue(index + 2, step); }
    }
    if (bounded === lower || bounded === upper) { return bounded; }
    const ulp: number = 4 * Number.EPSILON * Math.max(1, Math.abs(lower), Math.abs(upper));
    const tolerance: number = Math.min((upper - lower) * 1e-9, ulp);
    return bounded - lower + tolerance < upper - bounded ? lower : upper;
  }
  private clamp(value: number): number { return Math.max(this.minimum, Math.min(this.maximum, value)); }
  private gridValue(index: number, step: number): number {
    if (index <= 0) { return this.minimum; }
    const product: number = index * step;
    const candidate: number = this.minimum + product;
    // With a finite span, either overflow can only produce the maximum after clamping.
    if (!Number.isFinite(candidate)) { return this.maximum; }
    const minimumMagnitude: number = -this.minimum;
    const splitter: number = 134217729; // 2^27 + 1 splits a double into high and low parts.
    const splitLimit: number = Number.MAX_VALUE / (splitter * 2);
    const largeOperands: boolean = Math.max(Math.abs(this.minimum), product) > splitLimit;
    const cancellation: boolean = minimumMagnitude > 0 && product >= minimumMagnitude / 2 && product / 2 <= minimumMagnitude;
    if (!largeOperands && !cancellation) { return this.clamp(candidate); }

    // Scale only the product split so a tiny minimum can still resolve an exact midpoint.
    const scale: number = product > splitLimit ? 1 / 268435456 : 1;
    const scaledStep: number = step * scale;
    const scaledProduct: number = product * scale;
    const splitIndex: number = index * splitter;
    const splitStep: number = scaledStep * splitter;
    const highIndex: number = splitIndex - (splitIndex - index);
    const highStep: number = splitStep - (splitStep - scaledStep);
    const lowIndex: number = index - highIndex;
    const lowStep: number = scaledStep - highStep;
    const productError: number = (((highIndex * highStep - scaledProduct) + lowIndex * highStep + highIndex * lowStep) + lowIndex * lowStep) / scale;
    // Close opposing terms subtract exactly. Other extreme grids also need the sum's residual.
    const correction: number = cancellation ? productError :
      sxxwOddRoundedSum(sxxwSumError(this.minimum, product, candidate), productError);
    return this.clamp(candidate + correction);
  }
  private gridRemainder(value: number, step: number): number {
    // Reduce the operands before subtracting so a wide domain does not erase
    // the local offset when its grid index no longer fits in a double integer.
    const remainder: number = ((value % step) - (this.minimum % step)) % step;
    return remainder < 0 ? remainder + step : remainder;
  }
  fraction(value: number): number { return (this.normalize(value) - this.minimum) / (this.maximum - this.minimum); }
  fromFraction(fraction: number): number {
    if (fraction <= 0) { return this.minimum; }
    if (fraction >= 1) { return this.maximum; }
    const span: number = this.maximum - this.minimum;
    return this.normalize(fraction <= 0.5 ? this.minimum + fraction * span : this.maximum - (1 - fraction) * span);
  }
  keyboardStep(): number { return this.step ?? Math.max((this.maximum - this.minimum) / 100, Number.MIN_VALUE); }
  private continuousNext(current: number, forward: boolean): number {
    const increment: number = Math.max((this.maximum - this.minimum) / 100, Number.MIN_VALUE);
    const next: number = current + (forward ? increment : -increment);
    return Math.max(this.minimum, Math.min(this.maximum, next === current ? adjacentSxxwFloat(current, forward) : next));
  }
  nextValue(value: number, forward: boolean): number {
    const current: number = this.normalize(value);
    if (forward ? current === this.maximum : current === this.minimum) { return current; }
    const step: number | undefined = this.step;
    if (step === undefined) { return this.continuousNext(current, forward); }
    const quotient: number = (current - this.minimum) / step;
    if (quotient >= Number.MAX_SAFE_INTEGER) {
      const remainder: number = this.gridRemainder(current, step);
      const delta: number = forward ? step - remainder : remainder === 0 ? -step : -remainder;
      let next: number = current + delta;
      if (next === current) { next = current + (delta + (forward ? step : -step)); }
      return this.clamp(next === current ? adjacentSxxwFloat(current, forward) : next);
    }
    const direction: number = forward ? 1 : -1;
    const base: number = forward ? Math.floor(quotient) : Math.ceil(quotient);
    // Inspect the rounded grid values. Rounding the quotient to a nearby
    // integer could skip an actual final segment or a neighboring grid point.
    for (let offset: number = -1; offset <= 2; offset++) {
      const candidate: number = this.gridValue(base + offset * direction, step);
      if (forward ? candidate > current : candidate < current) { return candidate; }
    }
    // A denser grid can round all nearby candidates to the current value.
    return this.clamp(adjacentSxxwFloat(current, forward));
  }
}

export function sxxwProgressValue(value: number | undefined): number | undefined {
  if (value === undefined) { return undefined; }
  if (!Number.isFinite(value)) { throw new Error('Progress must be finite or undefined'); }
  return Math.max(0, Math.min(1, value));
}

export function sxxwCountBadgeText(count: number, cap: number = 99, showZero: boolean = false): string {
  if (!Number.isInteger(count) || count < 0 || !Number.isInteger(cap) || cap < 1) { throw new Error('Badge count must be nonnegative, cap positive, and both integers'); }
  return count === 0 && !showZero ? '' : count > cap ? `${cap}+` : count.toString();
}

export class SxxwNumberFormatOptions {
  readonly groupSeparator: string;
  readonly decimalSeparator: string;
  constructor(groupSeparator: string = ',', decimalSeparator: string = '.') {
    if (groupSeparator.length !== 1 || decimalSeparator.length !== 1 || groupSeparator === decimalSeparator ||
      /[0-9-]/.test(groupSeparator) || /[0-9-]/.test(decimalSeparator) ||
      (groupSeparator.charCodeAt(0) >= 0xD800 && groupSeparator.charCodeAt(0) <= 0xDFFF) ||
      (decimalSeparator.charCodeAt(0) >= 0xD800 && decimalSeparator.charCodeAt(0) <= 0xDFFF)) { throw new Error('Number separators must be distinct single non-surrogate, non-digit, non-minus characters'); }
    this.groupSeparator = groupSeparator; this.decimalSeparator = decimalSeparator;
  }
}

/** UTF-16 selection endpoints retain their direction; composing offsets are optional. */
export class SxxwTextEdit {
  readonly text: string;
  readonly selectionStart: number;
  readonly selectionEnd: number;
  readonly composingStart: number;
  readonly composingEnd: number;
  constructor(text: string, selectionStart: number = text.length, selectionEnd: number = selectionStart, composingStart: number = -1, composingEnd: number = -1) {
    this.text = text; this.selectionStart = Math.max(0, Math.min(text.length, selectionStart));
    this.selectionEnd = Math.max(0, Math.min(text.length, selectionEnd));
    this.composingStart = composingStart; this.composingEnd = composingEnd;
  }
  get isComposing(): boolean { return this.composingStart >= 0 && this.composingEnd > this.composingStart; }
}

export class SxxwNumberFormatResult {
  readonly canonical: string;
  readonly editing: SxxwTextEdit;
  readonly canonicalSelectionStart: number;
  readonly canonicalSelectionEnd: number;
  constructor(canonical: string, editing: SxxwTextEdit, canonicalSelectionStart: number = editing.selectionStart, canonicalSelectionEnd: number = editing.selectionEnd) {
    this.canonical = canonical; this.editing = editing; this.canonicalSelectionStart = canonicalSelectionStart; this.canonicalSelectionEnd = canonicalSelectionEnd;
  }
}

function canonicalNumber(raw: string, decimal: string, group: string): string {
  const ungrouped: string = raw.split(group).join('');
  let result: string = ''; let hasDecimal: boolean = false;
  for (let i: number = 0; i < ungrouped.length; i++) {
    const character: string = ungrouped.charAt(i);
    if (/[0-9]/.test(character)) { result += character; }
    else if (character === '-' && i === 0) { result += character; }
    else if (character === decimal && !hasDecimal) { result += '.'; hasDecimal = true; }
  }
  return result;
}

/** Canonical input contains '.', never grouping; it is not converted to a Number. */
export function sxxwNumberDisplay(canonical: string, options: SxxwNumberFormatOptions = new SxxwNumberFormatOptions()): string {
  const normalized: string = canonicalNumber(canonical, '.', '\u0000');
  const negative: boolean = normalized.startsWith('-');
  const unsigned: string = negative ? normalized.substring(1) : normalized;
  const parts: string[] = unsigned.split('.');
  let integer: string = '';
  for (let i: number = 0; i < parts[0].length; i++) {
    if (i > 0 && (parts[0].length - i) % 3 === 0) { integer += options.groupSeparator; }
    integer += parts[0].charAt(i);
  }
  return (negative ? '-' : '') + integer + (parts.length > 1 ? options.decimalSeparator + parts[1] : '');
}

export function sxxwFormatNumberEdit(editing: SxxwTextEdit, options: SxxwNumberFormatOptions = new SxxwNumberFormatOptions()): SxxwNumberFormatResult {
  return sxxwReformatNumberEdit(editing, options, options);
}

/** Maps canonical endpoints back through an explicitly chosen display format. */
export function sxxwNumberEditFromCanonical(canonical: string, startCount: number, endCount: number, options: SxxwNumberFormatOptions = new SxxwNumberFormatOptions()): SxxwTextEdit {
  const display: string = sxxwNumberDisplay(canonical, options);
  const canonicalLength: number = canonicalNumber(canonical, '.', '\u0000').length;
  startCount = Math.max(0, Math.min(canonicalLength, startCount)); endCount = Math.max(0, Math.min(canonicalLength, endCount));
  let start: number = 0; let end: number = 0; let count: number = 0;
  for (let i: number = 0; i <= display.length; i++) {
    if (count === startCount) { start = i; }
    if (count === endCount) { end = i; }
    if (i < display.length && display.charAt(i) !== options.groupSeparator) { count++; }
  }
  return new SxxwTextEdit(display, start, end);
}

function retainGroupingSide(oldText: string, oldOffset: number, oldGroup: string,
  newText: string, newOffset: number, newGroup: string): number {
  // Both sides of the display-only character have the same canonical offset.
  return oldText.charAt(oldOffset) === oldGroup && newText.charAt(newOffset - 1) === newGroup ? newOffset - 1 : newOffset;
}

/** Interpret the selection with its source separators, then render the latest format and optional host value. */
export function sxxwReformatNumberEdit(editing: SxxwTextEdit, source: SxxwNumberFormatOptions,
  display: SxxwNumberFormatOptions, canonicalValue?: string): SxxwNumberFormatResult {
  if (editing.isComposing) { return new SxxwNumberFormatResult(editing.text, editing); }
  const canonical: string = canonicalValue ?? canonicalNumber(editing.text, source.decimalSeparator, source.groupSeparator);
  const startCount: number = canonicalNumber(editing.text.substring(0, editing.selectionStart), source.decimalSeparator, source.groupSeparator).length;
  const endCount: number = canonicalNumber(editing.text.substring(0, editing.selectionEnd), source.decimalSeparator, source.groupSeparator).length;
  const mapped: SxxwTextEdit = sxxwNumberEditFromCanonical(canonical, startCount, endCount, display);
  const start: number = retainGroupingSide(editing.text, editing.selectionStart, source.groupSeparator, mapped.text, mapped.selectionStart, display.groupSeparator);
  const end: number = retainGroupingSide(editing.text, editing.selectionEnd, source.groupSeparator, mapped.text, mapped.selectionEnd, display.groupSeparator);
  return new SxxwNumberFormatResult(canonical, new SxxwTextEdit(mapped.text, start, end), startCount, endCount);
}

/** A single native delete can cross a presentation delimiter without changing the text. */
export function sxxwNumberGroupingDeleteCaret(editing: SxxwTextEdit, format: SxxwNumberFormatOptions, forward: boolean): number | undefined {
  if (editing.isComposing) { return undefined; }
  const start: number = Math.min(editing.selectionStart, editing.selectionEnd);
  const end: number = Math.max(editing.selectionStart, editing.selectionEnd);
  if (start !== end) {
    if (end - start !== 1 || editing.text.charAt(start) !== format.groupSeparator) { return undefined; }
    return forward ? end : start;
  }
  const caret: number = editing.selectionStart;
  const separator: number = forward ? caret : caret - 1;
  return editing.text.charAt(separator) === format.groupSeparator ? (forward ? caret + 1 : caret - 1) : undefined;
}

/** Keep a collapsed caret on the leading side when Backspace removes only a grouping separator. */
export function sxxwReformatUserNumberEdit(previous: SxxwTextEdit | undefined, editing: SxxwTextEdit, source: SxxwNumberFormatOptions, display: SxxwNumberFormatOptions): SxxwNumberFormatResult {
  const result: SxxwNumberFormatResult = sxxwReformatNumberEdit(editing, source, display);
  const caret: number = editing.selectionStart;
  const restored: number = result.editing.selectionStart;
  if (previous !== undefined && !previous.isComposing && !editing.isComposing && caret === editing.selectionEnd &&
      previous.selectionStart === caret + 1 && previous.selectionEnd === caret + 1 &&
      previous.text.charAt(caret) === source.groupSeparator &&
      editing.text === previous.text.substring(0, caret) + previous.text.substring(caret + 1) &&
      result.editing.text.charAt(restored - 1) === display.groupSeparator) {
    return new SxxwNumberFormatResult(result.canonical, new SxxwTextEdit(result.editing.text, restored - 1),
      result.canonicalSelectionStart, result.canonicalSelectionEnd);
  }
  return result;
}
