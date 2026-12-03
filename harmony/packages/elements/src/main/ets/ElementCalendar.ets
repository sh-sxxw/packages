import { KeyCode } from '@kit.InputKit';
import { SxxwAppearance, SxxwTheme, SxxwComponentColorToken } from '@sxxw/theme';
import { SxxwPresentationSession, SxxwPresentationKind, SxxwPresentationResult, SxxwDismissReason } from './ElementModels';
import { SxxwCivilDate, SxxwCivilDateRange, SxxwDateConstraints, SxxwDateRangeDraft } from './ElementP1Models';
import { SxxwPopover, SxxwPopoverMotion, SxxwPopoverPlacement } from './ElementPopover';
import { elementRole, elementWeight } from './ElementStyle';
import { motionAfterFrame } from './ElementMotion';

class SxxwCalendarCell {
  readonly index: number;
  readonly date: SxxwCivilDate | undefined;
  constructor(index: number, date?: SxxwCivilDate) { this.index = index; this.date = date; }
}

/** Private stable bridge lets cached native Popup content observe the latest theme and draft. */
@Observed
class SxxwCalendarDraft {
  theme: SxxwTheme = new SxxwTheme();
  range: boolean = false;
  month: SxxwCivilDate = new SxxwCivilDate(2000, 1, 1);
  constraints: SxxwDateConstraints = new SxxwDateConstraints();
  single: SxxwCivilDate | undefined = undefined;
  dates: SxxwDateRangeDraft = new SxxwDateRangeDraft();
  pendingSingle: SxxwCivilDate | undefined = undefined;
  pendingRange: SxxwCivilDateRange | undefined = undefined;
  private singleResults: Map<number, SxxwCivilDate> = new Map<number, SxxwCivilDate>();
  private rangeResults: Map<number, SxxwCivilDateRange> = new Map<number, SxxwCivilDateRange>();
  confirmLabel: string = 'Confirm';
  cancelLabel: string = 'Cancel';
  previousLabel: string = 'Previous month';
  nextLabel: string = 'Next month';
  weekLabels: string[] = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  focusPrefix: string = '';
  reduceMotion: boolean = false;
  session: SxxwPresentationSession = new SxxwPresentationSession();
  committedKey: string = '';
  onSingleDraft: (date: SxxwCivilDate) => void = (_date: SxxwCivilDate): void => {};
  onRangeDraft: (range: SxxwDateRangeDraft) => void = (_range: SxxwDateRangeDraft): void => {};
  reset(single: SxxwCivilDate | undefined, range: SxxwCivilDateRange | undefined, initialMonth: SxxwCivilDate, clearPending: boolean = false): void {
    this.single = single; this.dates = new SxxwDateRangeDraft(range?.start, range?.end);
    const first: SxxwCivilDate = (this.range ? range?.start : single) ?? initialMonth;
    this.month = new SxxwCivilDate(first.year, first.month, 1);
    if (clearPending) { this.pendingSingle = undefined; this.pendingRange = undefined; }
  }
  choose(date: SxxwCivilDate): void {
    if (!this.constraints.allows(date)) { return; }
    if (this.range) {
      const next: SxxwDateRangeDraft = this.dates.selecting(date, this.constraints);
      if (next.start?.key === this.dates.start?.key && next.end?.key === this.dates.end?.key) { return; }
      this.dates = next;
      // Publish the immutable snapshot after the state change; reentrant host updates win.
      this.onRangeDraft(new SxxwDateRangeDraft(next.start, next.end));
    } else {
      if (date.equals(this.single)) { return; }
      this.single = date; this.onSingleDraft(date);
    }
  }
  canConfirm(): boolean {
    if (this.range) { const range: SxxwCivilDateRange | undefined = this.dates.complete; return range !== undefined && this.constraints.allowsRange(range); }
    return this.single !== undefined && this.constraints.allows(this.single);
  }
  confirm(): void {
    if (!this.canConfirm() || !this.session.isPresented) { return; }
    this.pendingSingle = this.single; this.pendingRange = this.dates.complete;
    const sequence: number = this.session.presentationSequence;
    if (this.single !== undefined) { this.singleResults.set(sequence, this.single); }
    const range: SxxwCivilDateRange | undefined = this.dates.complete;
    if (range !== undefined) { this.rangeResults.set(sequence, range); }
    this.session.action('confirm');
  }
  takeSingle(sequence: number): SxxwCivilDate | undefined { const date: SxxwCivilDate | undefined = this.singleResults.get(sequence); this.singleResults.delete(sequence); return date; }
  takeRange(sequence: number): SxxwCivilDateRange | undefined { const range: SxxwCivilDateRange | undefined = this.rangeResults.get(sequence); this.rangeResults.delete(sequence); return range; }
  previous(): boolean { return this.month.year > 1 || this.month.month > 1; }
  next(): boolean { return this.month.year < 9999 || this.month.month < 12; }
  moveMonth(offset: number): void { if ((offset < 0 && this.previous()) || (offset > 0 && this.next())) { this.month = this.month.addingMonths(offset); } }
  cells(row: number): SxxwCalendarCell[] {
    const first: number = this.month.ordinal - this.month.weekday + row * 7;
    const result: SxxwCalendarCell[] = [];
    for (let index: number = 0; index < 7; index++) { const ordinal: number = first + index; result.push(new SxxwCalendarCell(index, ordinal >= 1 && ordinal <= 3652059 ? SxxwCivilDate.fromOrdinal(ordinal) : undefined)); }
    return result;
  }
  endpoint(date: SxxwCivilDate): boolean { return this.range ? date.equals(this.dates.start) || date.equals(this.dates.end) : date.equals(this.single); }
  inRange(date: SxxwCivilDate): boolean { return this.range && this.dates.start !== undefined && this.dates.end !== undefined && date.compare(this.dates.start) >= 0 && date.compare(this.dates.end) <= 0; }
}

@Component
struct SxxwCalendarPanel {
  @ObjectLink state: SxxwCalendarDraft;
  @State private hoveredDate: string = '';
  private handleCalendarKey(date: SxxwCivilDate, event: KeyEvent): boolean {
    if (event.type !== KeyType.Down) { return false; }
    let target: SxxwCivilDate;
    try {
      if (event.keyCode === KeyCode.KEYCODE_DPAD_LEFT) { target = date.addingDays(-1); }
      else if (event.keyCode === KeyCode.KEYCODE_DPAD_RIGHT) { target = date.addingDays(1); }
      else if (event.keyCode === KeyCode.KEYCODE_DPAD_UP) { target = date.addingDays(-7); }
      else if (event.keyCode === KeyCode.KEYCODE_DPAD_DOWN) { target = date.addingDays(7); }
      else if (event.keyCode === KeyCode.KEYCODE_MOVE_HOME) { target = date.addingDays(-date.weekday); }
      else if (event.keyCode === KeyCode.KEYCODE_MOVE_END) { target = date.addingDays(6 - date.weekday); }
      else if (event.keyCode === KeyCode.KEYCODE_PAGE_UP) { target = date.addingMonths(-1); }
      else if (event.keyCode === KeyCode.KEYCODE_PAGE_DOWN) { target = date.addingMonths(1); }
      else { return false; }
    } catch (_error) { return true; }
    if (!this.state.constraints.allows(target)) { return true; }
    this.state.month = new SxxwCivilDate(target.year, target.month, 1);
    const id: string = `${this.state.focusPrefix}-${target.key}`;
    motionAfterFrame(this.getUIContext(), (): void => { try { this.getUIContext().getFocusController().requestFocus(id); } catch (_error) {} }); return true;
  }
  private cellBackground(date: SxxwCivilDate): string {
    return this.state.endpoint(date) ? elementRole(this.state.theme, this.hoveredDate === date.key ? SxxwComponentColorToken.datePickerEndpointHover : SxxwComponentColorToken.datePickerEndpoint) :
      this.state.inRange(date) ? elementRole(this.state.theme, SxxwComponentColorToken.datePickerRange) :
        this.hoveredDate === date.key ? elementRole(this.state.theme, SxxwComponentColorToken.datePickerHover) : 'transparent';
  }
  private cellRadius(date: SxxwCivilDate): BorderRadiuses {
    const start: boolean = this.state.range ? date.equals(this.state.dates.start) : date.equals(this.state.single);
    const end: boolean = this.state.range ? date.equals(this.state.dates.end) : start;
    return { topLeft: start ? 4 : 0, bottomLeft: start ? 4 : 0, topRight: end ? 4 : 0, bottomRight: end ? 4 : 0 };
  }
  private foreground(date: SxxwCivilDate): string {
    return elementRole(this.state.theme, !this.state.constraints.allows(date) ? SxxwComponentColorToken.datePickerFaint :
      this.state.endpoint(date) ? SxxwComponentColorToken.datePickerEndpointForeground :
        date.month !== this.state.month.month ? SxxwComponentColorToken.datePickerMuted : SxxwComponentColorToken.datePickerValue);
  }
  build() {
    Column({ space: 8 }) {
      Row() {
        Button('‹', { type: ButtonType.Normal }).fontSize(16).fontColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerValue))
          .width(32).height(32).padding(0).backgroundColor('transparent').borderRadius(4).enabled(this.state.previous()).accessibilityText(this.state.previousLabel)
          .onClick((): void => { this.state.moveMonth(-1); })
        Text(`${this.state.month.year}-${this.state.month.month.toString().padStart(2, '0')}`).fontSize(13).fontWeight(500).layoutWeight(1).textAlign(TextAlign.Center)
          .fontColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerValue))
        Button('›', { type: ButtonType.Normal }).fontSize(16).fontColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerValue))
          .width(32).height(32).padding(0).backgroundColor('transparent').borderRadius(4).enabled(this.state.next()).accessibilityText(this.state.nextLabel)
          .onClick((): void => { this.state.moveMonth(1); })
      }.width('100%')
      Row() {
        ForEach([0, 1, 2, 3, 4, 5, 6], (index: number) => {
          Text(this.state.weekLabels[index] ?? '').fontSize(11).fontWeight(elementWeight(this.state.theme)).height(24).layoutWeight(1).textAlign(TextAlign.Center)
            .fontColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerMuted)).accessibilityLevel('no')
        })
      }.width('100%')
      Column({ space: 0 }) {
        ForEach([0, 1, 2, 3, 4, 5], (row: number) => {
          Row({ space: 0 }) {
            ForEach(this.state.cells(row), (cell: SxxwCalendarCell) => {
              if (cell.date !== undefined) {
                Button(cell.date.day.toString(), { type: ButtonType.Normal }).fontSize(12).fontWeight(elementWeight(this.state.theme)).height(36).layoutWeight(1).padding(0)
                  .fontColor(this.foreground(cell.date)).backgroundColor(this.cellBackground(cell.date)).borderRadius(this.cellRadius(cell.date))
                  .opacity(!this.state.constraints.allows(cell.date) ? 0.3 : cell.date.month !== this.state.month.month ? 0.5 : 1)
                  .animation({ duration: this.state.reduceMotion ? 0 : 120, curve: Curve.FastOutSlowIn })
                  .enabled(this.state.constraints.allows(cell.date)).accessibilityText(`${cell.date.key}${this.state.endpoint(cell.date) ? ', selected' : ''}`)
                  .id(`${this.state.focusPrefix}-${cell.date.key}`)
                  .onClick((): void => { if (cell.date !== undefined) { this.state.choose(cell.date); } })
                  .onHover((hovered: boolean): void => { if (cell.date !== undefined) { this.hoveredDate = hovered ? cell.date.key : ''; } })
                  .onKeyEvent((event: KeyEvent): boolean => cell.date !== undefined ? this.handleCalendarKey(cell.date, event) : false)
              } else { Blank().height(36).layoutWeight(1) }
            }, (cell: SxxwCalendarCell): string => cell.date?.key ?? `blank-${row}-${cell.index}`)
          }.width('100%')
        })
      }.width('100%')
      Text(this.state.range ? `${this.state.dates.start?.key ?? '—'} / ${this.state.dates.end?.key ?? '—'}` : this.state.single?.key ?? '—')
        .fontSize(12).fontColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerValue)).width('100%').textAlign(TextAlign.Center)
      Row({ space: 8 }) {
        Button(this.state.cancelLabel, { type: ButtonType.Normal }).height(40).layoutWeight(1).fontSize(13).fontColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerValue))
          .backgroundColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerControl)).borderRadius(6)
          .onClick((): void => { this.state.session.cancel(SxxwDismissReason.Cancel); })
        Button(this.state.confirmLabel, { type: ButtonType.Normal }).height(40).layoutWeight(1).fontSize(13)
          .fontColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerEndpointForeground))
          .backgroundColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerEndpoint)).borderRadius(6).enabled(this.state.canConfirm())
          .onClick((): void => { this.state.confirm(); })
      }.width('100%')
    }.width(248).constraintSize({ maxWidth: '100%' }).alignItems(HorizontalAlign.Start)
      .backgroundColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerPanel))
  }
}

@Component
export struct SxxwDatePicker {
  @Prop @Watch('external') theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('external') value: SxxwCivilDate | undefined = undefined;
  @Prop @Watch('external') constraints: SxxwDateConstraints = new SxxwDateConstraints();
  @Prop initialMonth: SxxwCivilDate = new SxxwCivilDate(2000, 1, 1);
  @Prop label: string = 'Date';
  @Prop placeholder: string = 'Select date';
  @Prop @Watch('external') confirmLabel: string = 'Confirm';
  @Prop @Watch('external') cancelLabel: string = 'Cancel';
  @Prop @Watch('external') weekLabels: string[] = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  @Prop @Watch('external') previousMonthLabel: string = 'Previous month';
  @Prop @Watch('external') nextMonthLabel: string = 'Next month';
  @Prop isDisabled: boolean = false;
  @Prop @Watch('external') reduceMotion: boolean = false;
  session: SxxwPresentationSession = new SxxwPresentationSession();
  onConfirm: (date: SxxwCivilDate) => void = (_date: SxxwCivilDate): void => {};
  onDraftChange: (date: SxxwCivilDate) => void = (_date: SxxwCivilDate): void => {};
  onCancel: (reason: SxxwDismissReason) => void = (_reason: SxxwDismissReason): void => {};
  @State private draft: SxxwCalendarDraft = new SxxwCalendarDraft();
  @State private triggerFocused: boolean = false;
  @State private triggerHovered: boolean = false;
  private unsubscribe: (() => void) | undefined = undefined;
  private handledSequence: number = -1;
  private mounted: boolean = false;
  aboutToAppear(): void { this.mounted = true; this.draft.focusPrefix = `sxxw-date-${this.getUniqueId()}`; this.draft.session = this.session; this.draft.onSingleDraft = (date: SxxwCivilDate): void => { this.onDraftChange(date); }; this.external(); this.unsubscribe = this.session.subscribe((): void => { this.watchSession(); }); this.watchSession(); }
  aboutToDisappear(): void { this.mounted = false; this.unsubscribe?.(); this.unsubscribe = undefined; }
  private external(): void {
    this.draft.theme = this.theme; this.draft.constraints = this.constraints; this.draft.reduceMotion = this.reduceMotion;
    this.draft.confirmLabel = this.confirmLabel; this.draft.cancelLabel = this.cancelLabel; this.draft.weekLabels = this.weekLabels; this.draft.previousLabel = this.previousMonthLabel; this.draft.nextLabel = this.nextMonthLabel;
    const key: string = this.value?.key ?? '';
    if (key !== this.draft.committedKey) { this.draft.committedKey = key; this.draft.reset(this.value, undefined, this.initialMonth); }
  }
  private watchSession(): void {
    if (!this.session.isPresented || this.handledSequence === this.session.presentationSequence) { return; }
    const sequence: number = this.session.presentationSequence;
    this.handledSequence = sequence; this.external(); this.draft.reset(this.value, undefined, this.initialMonth, true);
    this.session.open().then((result: SxxwPresentationResult): void => {
      const date: SxxwCivilDate | undefined = this.draft.takeSingle(sequence);
      if (!this.mounted) { return; }
      if (result.kind === SxxwPresentationKind.Action && result.actionId === 'confirm' && date !== undefined) { this.onConfirm(date); }
      else if (result.kind === SxxwPresentationKind.Cancelled) { this.onCancel(result.reason ?? SxxwDismissReason.Programmatic); }
    });
  }
  @Builder private panel() { SxxwCalendarPanel({ state: this.draft }) }
  @Builder private trigger() {
    Text(this.value?.key ?? this.placeholder).fontSize(13).fontWeight(elementWeight(this.theme)).fontColor(elementRole(this.theme, this.value === undefined ? SxxwComponentColorToken.datePickerFaint : SxxwComponentColorToken.datePickerValue))
      .padding({ left: 10, right: 10 }).constraintSize({ minHeight: 32 }).backgroundColor(elementRole(this.theme, SxxwComponentColorToken.datePickerControl))
      .border({ width: 1, color: elementRole(this.theme, this.triggerFocused ? SxxwComponentColorToken.datePickerFocus : this.triggerHovered ? SxxwComponentColorToken.datePickerHoverBorder : SxxwComponentColorToken.datePickerBorder) }).animation({ duration: this.reduceMotion ? 0 : 120, curve: Curve.FastOutSlowIn }).borderRadius(4)
  }
  build() {
    SxxwPopover({ theme: this.theme, session: this.session, trigger: (): void => { this.trigger(); }, content: (): void => { this.panel(); }, label: this.label, isDisabled: this.isDisabled,
      surfaceColor: elementRole(this.theme, SxxwComponentColorToken.datePickerPanel), cornerRadius: this.theme.appearance === SxxwAppearance.Dark ? 8 : 6,
      onFocusChange: (focused: boolean): void => { this.triggerFocused = focused; }, onHoverChange: (hovered: boolean): void => { this.triggerHovered = hovered; },
      placement: SxxwPopoverPlacement.Below, maxWidth: 268, maxHeight: 460, gap: 6, contentPadding: 10, showArrow: false, motion: SxxwPopoverMotion.DatePanel, reduceMotion: this.reduceMotion })
  }
}

@Component
export struct SxxwDateRangePicker {
  @Prop @Watch('external') theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('external') value: SxxwCivilDateRange | undefined = undefined;
  @Prop @Watch('external') constraints: SxxwDateConstraints = new SxxwDateConstraints();
  @Prop initialMonth: SxxwCivilDate = new SxxwCivilDate(2000, 1, 1);
  @Prop label: string = 'Date range';
  @Prop placeholder: string = 'Select range';
  @Prop @Watch('external') confirmLabel: string = 'Confirm';
  @Prop @Watch('external') cancelLabel: string = 'Cancel';
  @Prop @Watch('external') weekLabels: string[] = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  @Prop @Watch('external') previousMonthLabel: string = 'Previous month';
  @Prop @Watch('external') nextMonthLabel: string = 'Next month';
  @Prop isDisabled: boolean = false;
  @Prop @Watch('external') reduceMotion: boolean = false;
  session: SxxwPresentationSession = new SxxwPresentationSession();
  onConfirm: (range: SxxwCivilDateRange) => void = (_range: SxxwCivilDateRange): void => {};
  onDraftChange: (range: SxxwDateRangeDraft) => void = (_range: SxxwDateRangeDraft): void => {};
  onCancel: (reason: SxxwDismissReason) => void = (_reason: SxxwDismissReason): void => {};
  @State private draft: SxxwCalendarDraft = new SxxwCalendarDraft();
  @State private triggerFocused: boolean = false;
  @State private triggerHovered: boolean = false;
  private unsubscribe: (() => void) | undefined = undefined;
  private handledSequence: number = -1;
  private mounted: boolean = false;
  aboutToAppear(): void { this.mounted = true; this.draft.range = true; this.draft.focusPrefix = `sxxw-range-${this.getUniqueId()}`; this.draft.session = this.session; this.draft.onRangeDraft = (range: SxxwDateRangeDraft): void => { this.onDraftChange(range); }; this.external(); this.unsubscribe = this.session.subscribe((): void => { this.watchSession(); }); this.watchSession(); }
  aboutToDisappear(): void { this.mounted = false; this.unsubscribe?.(); this.unsubscribe = undefined; }
  private external(): void {
    this.draft.theme = this.theme; this.draft.constraints = this.constraints; this.draft.reduceMotion = this.reduceMotion;
    this.draft.confirmLabel = this.confirmLabel; this.draft.cancelLabel = this.cancelLabel; this.draft.weekLabels = this.weekLabels; this.draft.previousLabel = this.previousMonthLabel; this.draft.nextLabel = this.nextMonthLabel;
    const key: string = this.value === undefined ? '' : `${this.value.start.key}/${this.value.end.key}`;
    if (key !== this.draft.committedKey) { this.draft.committedKey = key; this.draft.reset(undefined, this.value, this.initialMonth); }
  }
  private watchSession(): void {
    if (!this.session.isPresented || this.handledSequence === this.session.presentationSequence) { return; }
    const sequence: number = this.session.presentationSequence;
    this.handledSequence = sequence; this.external(); this.draft.reset(undefined, this.value, this.initialMonth, true);
    this.session.open().then((result: SxxwPresentationResult): void => {
      const range: SxxwCivilDateRange | undefined = this.draft.takeRange(sequence);
      if (!this.mounted) { return; }
      if (result.kind === SxxwPresentationKind.Action && result.actionId === 'confirm' && range !== undefined) { this.onConfirm(range); }
      else if (result.kind === SxxwPresentationKind.Cancelled) { this.onCancel(result.reason ?? SxxwDismissReason.Programmatic); }
    });
  }
  @Builder private panel() { SxxwCalendarPanel({ state: this.draft }) }
  @Builder private trigger() {
    Text(this.value === undefined ? this.placeholder : `${this.value.start.key} / ${this.value.end.key}`).fontSize(13).fontWeight(elementWeight(this.theme))
      .fontColor(elementRole(this.theme, this.value === undefined ? SxxwComponentColorToken.datePickerFaint : SxxwComponentColorToken.datePickerValue))
      .padding({ left: 10, right: 10 }).constraintSize({ minHeight: 32 }).backgroundColor(elementRole(this.theme, SxxwComponentColorToken.datePickerControl))
      .border({ width: 1, color: elementRole(this.theme, this.triggerFocused ? SxxwComponentColorToken.datePickerFocus : this.triggerHovered ? SxxwComponentColorToken.datePickerHoverBorder : SxxwComponentColorToken.datePickerBorder) }).animation({ duration: this.reduceMotion ? 0 : 120, curve: Curve.FastOutSlowIn }).borderRadius(4)
  }
  build() {
    SxxwPopover({ theme: this.theme, session: this.session, trigger: (): void => { this.trigger(); }, content: (): void => { this.panel(); }, label: this.label, isDisabled: this.isDisabled,
      surfaceColor: elementRole(this.theme, SxxwComponentColorToken.datePickerPanel), cornerRadius: this.theme.appearance === SxxwAppearance.Dark ? 8 : 6,
      onFocusChange: (focused: boolean): void => { this.triggerFocused = focused; }, onHoverChange: (hovered: boolean): void => { this.triggerHovered = hovered; },
      placement: SxxwPopoverPlacement.Below, maxWidth: 268, maxHeight: 460, gap: 6, contentPadding: 10, showArrow: false, motion: SxxwPopoverMotion.DatePanel, reduceMotion: this.reduceMotion })
  }
}
