import { KeyCode } from '@kit.InputKit';
import { SxxwAppearance, SxxwTheme, SxxwColorToken, SxxwComponentColorToken } from '@sxxw/theme';
import { SxxwPresentationSession, SxxwPresentationKind, SxxwPresentationResult, SxxwDismissReason } from './ElementModels';
import { SxxwCivilDate, SxxwCivilDateRange, SxxwDateConstraints, SxxwDateRangeDraft } from './ElementP1Models';
import { SxxwPopover, SxxwPopoverMotion, SxxwPopoverPlacement } from './ElementPopover';
import { elementColor, elementRole, elementWeight } from './ElementStyle';
import { motionAfterFrame } from './ElementMotion';
import { SxxwElementIcon, SxxwElementIconKind } from './ElementIcons';

class SxxwCalendarCell {
  readonly index: number;
  readonly date: SxxwCivilDate | undefined;
  constructor(index: number, date?: SxxwCivilDate) { this.index = index; this.date = date; }
}

/** Private stable bridge lets cached native Popup content observe the latest theme and draft. */
@Observed
class SxxwCalendarMotionPolicy {
  reduceMotion: boolean = false;
}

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
  readonly motionPolicy: SxxwCalendarMotionPolicy = new SxxwCalendarMotionPolicy();
  private constraintsKey: string | undefined = undefined;
  private weekLabelsKey: string | undefined = undefined;
  session: SxxwPresentationSession = new SxxwPresentationSession();
  committedKey: string = '';
  revision: number = 0;
  onSingleDraft: (date: SxxwCivilDate) => void = (_date: SxxwCivilDate): void => {};
  onRangeDraft: (range: SxxwDateRangeDraft) => void = (_range: SxxwDateRangeDraft): void => {};
  inline: boolean = false;
  onInlineConfirm: () => void = (): void => {};
  onInlineCancel: () => void = (): void => {};
  syncConstraints(value: SxxwDateConstraints): boolean {
    const disabled: string[] = [];
    const seen: Set<string> = new Set<string>();
    value.disabledDates.forEach((date: SxxwCivilDate): void => {
      if (!seen.has(date.key)) { seen.add(date.key); disabled.push(date.key); }
    });
    disabled.sort();
    const key: string = `${value.minimum?.key ?? ''}/${value.maximum?.key ?? ''}/${disabled.join(',')}`;
    if (this.constraintsKey === key) { return false; }
    this.constraintsKey = key; this.constraints = value; return true;
  }
  syncWeekLabels(value: string[]): boolean {
    const key: string = JSON.stringify(value);
    if (this.weekLabelsKey === key) { return false; }
    this.weekLabelsKey = key; this.weekLabels = value.slice(); return true;
  }
  reset(single: SxxwCivilDate | undefined, range: SxxwCivilDateRange | undefined, initialMonth: SxxwCivilDate, clearPending: boolean = false): void {
    this.revision++; this.single = single; this.dates = new SxxwDateRangeDraft(range?.start, range?.end);
    const first: SxxwCivilDate = (this.range ? range?.start : single) ?? initialMonth;
    this.month = new SxxwCivilDate(first.year, first.month, 1);
    if (clearPending) { this.pendingSingle = undefined; this.pendingRange = undefined; }
  }
  choose(date: SxxwCivilDate): void {
    if (!this.constraints.allows(date)) { return; }
    if (this.range) {
      const next: SxxwDateRangeDraft = this.dates.selecting(date, this.constraints);
      if (next.start?.key === this.dates.start?.key && next.end?.key === this.dates.end?.key) { return; }
      this.revision++; this.dates = next;
      // Publish the immutable snapshot after the state change; reentrant host updates win.
      this.onRangeDraft(new SxxwDateRangeDraft(next.start, next.end));
    } else {
      if (date.equals(this.single)) { return; }
      this.revision++; this.single = date; this.onSingleDraft(date);
    }
  }
  canConfirm(): boolean {
    if (this.range) { const range: SxxwCivilDateRange | undefined = this.dates.complete; return range !== undefined && this.constraints.allowsRange(range); }
    return this.single !== undefined && this.constraints.allows(this.single);
  }
  confirm(): void {
    if (this.inline) { if (this.canConfirm()) { this.onInlineConfirm(); } return; }
    if (!this.canConfirm() || !this.session.isPresented) { return; }
    this.pendingSingle = this.single; this.pendingRange = this.dates.complete;
    const sequence: number = this.session.presentationSequence;
    if (this.single !== undefined) { this.singleResults.set(sequence, this.single); }
    const range: SxxwCivilDateRange | undefined = this.dates.complete;
    if (range !== undefined) { this.rangeResults.set(sequence, range); }
    this.session.action('confirm');
  }
  cancel(): void { if (this.inline) { this.onInlineCancel(); } else { this.session.cancel(SxxwDismissReason.Cancel); } }
  takeSingle(sequence: number): SxxwCivilDate | undefined { const date: SxxwCivilDate | undefined = this.singleResults.get(sequence); this.singleResults.delete(sequence); return date; }
  takeRange(sequence: number): SxxwCivilDateRange | undefined { const range: SxxwCivilDateRange | undefined = this.rangeResults.get(sequence); this.rangeResults.delete(sequence); return range; }
  previous(): boolean { return this.month.year > 1 || this.month.month > 1; }
  next(): boolean { return this.month.year < 9999 || this.month.month < 12; }
  moveMonth(offset: number): void { if ((offset < 0 && this.previous()) || (offset > 0 && this.next())) { this.revision++; this.month = this.month.addingMonths(offset); } }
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
    this.state.revision++; this.state.month = new SxxwCivilDate(target.year, target.month, 1);
    const id: string = `${this.state.focusPrefix}-${target.key}`;
    motionAfterFrame(this.getUIContext(), (): void => { try { this.getUIContext().getFocusController().requestFocus(id); } catch (_error) {} }); return true;
  }
  build() {
    Column({ space: 0 }) {
      Row() {
        Button('‹', { type: ButtonType.Normal }).fontSize(16).fontColor(elementColor(this.state.theme, SxxwColorToken.contentSecondary))
          .width(22).height(22).padding(0).responseRegion({ x: -13, y: -13, width: 48, height: 48 }).backgroundColor('transparent').borderRadius(4).enabled(this.state.previous()).accessibilityText(this.state.previousLabel)
          .onClick((): void => { this.state.moveMonth(-1); })
        Text(`${this.state.month.year}-${this.state.month.month.toString().padStart(2, '0')}`).fontSize(13).fontWeight(500).layoutWeight(1).textAlign(TextAlign.Center)
          .fontColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerValue))
        Button('›', { type: ButtonType.Normal }).fontSize(16).fontColor(elementColor(this.state.theme, SxxwColorToken.contentSecondary))
          .width(22).height(22).padding(0).responseRegion({ x: -13, y: -13, width: 48, height: 48 }).backgroundColor('transparent').borderRadius(4).enabled(this.state.next()).accessibilityText(this.state.nextLabel)
          .onClick((): void => { this.state.moveMonth(1); })
      }.width('100%').constraintSize({ minHeight: 22 })
      Blank().height(8)
      Row() {
        ForEach([0, 1, 2, 3, 4, 5, 6], (index: number) => {
          Text(this.state.weekLabels[index] ?? '').fontSize(11).fontWeight(elementWeight(this.state.theme)).padding({ top: 4, bottom: 4 }).constraintSize({ minHeight: 24 }).layoutWeight(1).textAlign(TextAlign.Center)
            .fontColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerFaint)).accessibilityLevel('no')
        })
      }.width('100%')
      Blank().height(2)
      Column({ space: 0 }) {
        ForEach([0, 1, 2, 3, 4, 5], (row: number) => {
          Row({ space: 0 }) {
            ForEach(this.state.cells(row), (cell: SxxwCalendarCell) => {
              if (cell.date !== undefined) {
                Button({ type: ButtonType.Normal })
                  .contentModifier(new SxxwCalendarButtonContent(this.state, SxxwCalendarButtonKind.Day, cell.date, this.hoveredDate === cell.date.key))
                  .padding(0).constraintSize({ minHeight: 30 }).layoutWeight(1).backgroundColor('transparent').clip(false)
                  .opacity(!this.state.constraints.allows(cell.date) ? 0.3 : cell.date.month !== this.state.month.month ? 0.5 : 1)
                  .enabled(this.state.constraints.allows(cell.date)).accessibilityText(`${cell.date.key}${this.state.endpoint(cell.date) ? ', selected' : ''}`)
                  .id(`${this.state.focusPrefix}-${cell.date.key}`)
                  .onClick((): void => { if (cell.date !== undefined) { this.state.choose(cell.date); } })
                  .onHover((hovered: boolean): void => { if (cell.date !== undefined) { this.hoveredDate = hovered ? cell.date.key : ''; } })
                  .onKeyEvent((event: KeyEvent): boolean => cell.date !== undefined ? this.handleCalendarKey(cell.date, event) : false)
              } else { Blank().height(30).layoutWeight(1) }
            }, (cell: SxxwCalendarCell): string => cell.date?.key ?? `blank-${row}-${cell.index}`)
          }.width('100%')
        })
      }.width('100%')
      Blank().height(8)
      Row({ space: 8 }) {
        Button({ type: ButtonType.Normal }).contentModifier(new SxxwCalendarButtonContent(this.state, SxxwCalendarButtonKind.Cancel))
          .padding(0).backgroundColor('transparent').constraintSize({ minHeight: 48 }).layoutWeight(1)
          .onClick((): void => { this.state.cancel(); })
        Button({ type: ButtonType.Normal }).contentModifier(new SxxwCalendarButtonContent(this.state, SxxwCalendarButtonKind.Confirm))
          .padding(0).backgroundColor('transparent').constraintSize({ minHeight: 48 }).layoutWeight(1).opacity(this.state.canConfirm() ? 1 : 0.3).enabled(this.state.canConfirm())
          .onClick((): void => { this.state.confirm(); })
      }.width('100%')
    }.width(248).constraintSize({ maxWidth: '100%' }).alignItems(HorizontalAlign.Start)
      .backgroundColor(elementRole(this.state.theme, SxxwComponentColorToken.datePickerPanel))
  }
}

/** API12 content keeps the real disabled Button while avoiding its additional
 * system alpha. Day/footer share this one Text drawing and the original draft. */
enum SxxwCalendarButtonKind { Day, Confirm, Cancel }

class SxxwCalendarButtonContent implements ContentModifier<ButtonConfiguration> {
  state: SxxwCalendarDraft;
  kind: SxxwCalendarButtonKind;
  date: SxxwCivilDate | undefined;
  hovered: boolean;
  constructor(state: SxxwCalendarDraft, kind: SxxwCalendarButtonKind, date: SxxwCivilDate | undefined = undefined, hovered: boolean = false) {
    this.state = state; this.kind = kind; this.date = date; this.hovered = hovered;
  }
  applyContent(): WrappedBuilder<[ButtonConfiguration]> { return sxxwCalendarButtonBuilder; }
}

@Builder
function sxxwCalendarButtonDrawing(configuration: ButtonConfiguration) {
  SxxwCalendarButtonVisual({ state: (configuration.contentModifier as SxxwCalendarButtonContent).state,
    motionPolicy: (configuration.contentModifier as SxxwCalendarButtonContent).state.motionPolicy,
    kind: (configuration.contentModifier as SxxwCalendarButtonContent).kind, date: (configuration.contentModifier as SxxwCalendarButtonContent).date,
    hovered: (configuration.contentModifier as SxxwCalendarButtonContent).hovered,
    onActivate: (x: number, y: number): void => { configuration.triggerClick(x, y); } })
}

// ArkUI uses WrappedBuilder identity to choose update versus rebuilding its
// BuilderNode. Keep it stable across modifier instances and retain the same
// ObjectLink-backed drawing when selection, theme or motion policy changes.
const sxxwCalendarButtonBuilder: WrappedBuilder<[ButtonConfiguration]> = wrapBuilder(sxxwCalendarButtonDrawing);

@Component
struct SxxwCalendarButtonVisual {
  @ObjectLink state: SxxwCalendarDraft;
  @ObjectLink motionPolicy: SxxwCalendarMotionPolicy;
  @Prop kind: SxxwCalendarButtonKind = SxxwCalendarButtonKind.Day;
  @Prop date: SxxwCivilDate | undefined = undefined;
  @Prop hovered: boolean = false;
  onActivate: (x: number, y: number) => void = (_x: number, _y: number): void => {};
  private label(): string { return this.kind === SxxwCalendarButtonKind.Day ? this.date?.day.toString() ?? '' : this.kind === SxxwCalendarButtonKind.Confirm ? this.state.confirmLabel : this.state.cancelLabel; }
  private foreground(): string {
    if (this.kind !== SxxwCalendarButtonKind.Day) { return elementRole(this.state.theme, this.kind === SxxwCalendarButtonKind.Confirm ? SxxwComponentColorToken.datePickerEndpointForeground : SxxwComponentColorToken.datePickerValue); }
    const date: SxxwCivilDate | undefined = this.date;
    return elementRole(this.state.theme, date === undefined || !this.state.constraints.allows(date) ? SxxwComponentColorToken.datePickerMuted :
      this.state.endpoint(date) ? SxxwComponentColorToken.datePickerEndpointForeground :
        date.month !== this.state.month.month ? SxxwComponentColorToken.datePickerMuted : SxxwComponentColorToken.datePickerValue);
  }
  private visualBackground(): string {
    if (this.kind !== SxxwCalendarButtonKind.Day) { return elementRole(this.state.theme, this.kind === SxxwCalendarButtonKind.Confirm ? SxxwComponentColorToken.datePickerEndpoint : SxxwComponentColorToken.datePickerControl); }
    const date: SxxwCivilDate | undefined = this.date;
    if (date === undefined) { return 'transparent'; }
    return this.state.endpoint(date) ? elementRole(this.state.theme, this.hovered ? SxxwComponentColorToken.datePickerEndpointHover : SxxwComponentColorToken.datePickerEndpoint) :
      this.state.inRange(date) ? elementRole(this.state.theme, SxxwComponentColorToken.datePickerRange) :
        this.hovered ? elementRole(this.state.theme, SxxwComponentColorToken.datePickerHover) : 'transparent';
  }
  private radius(): BorderRadiuses {
    if (this.kind !== SxxwCalendarButtonKind.Day) { return { topLeft: 4, bottomLeft: 4, topRight: 4, bottomRight: 4 }; }
    const date: SxxwCivilDate | undefined = this.date;
    const start: boolean = this.state.range ? date?.equals(this.state.dates.start) ?? false : date?.equals(this.state.single) ?? false;
    const end: boolean = this.state.range ? date?.equals(this.state.dates.end) ?? false : start;
    return { topLeft: start ? 4 : 0, bottomLeft: start ? 4 : 0, topRight: end ? 4 : 0, bottomRight: end ? 4 : 0 };
  }
  build() {
    Text(this.label()).fontSize(this.kind === SxxwCalendarButtonKind.Day ? 12 : 13).fontWeight(elementWeight(this.state.theme)).fontColor(this.foreground())
      .padding({ top: 6, bottom: 6 }).constraintSize({ minHeight: this.kind === SxxwCalendarButtonKind.Day ? 30 : 32 }).width('100%').textAlign(TextAlign.Center)
      .backgroundColor(this.visualBackground()).borderRadius(this.radius())
      .animation({ duration: this.kind !== SxxwCalendarButtonKind.Day || this.motionPolicy.reduceMotion ? 0 : 120, curve: Curve.FastOutSlowIn })
      .gesture(TapGesture().onAction((event: GestureEvent): void => {
        const point: FingerInfo | undefined = event.fingerList[0];
        if (point !== undefined) { this.onActivate(point.localX, point.localY); }
      }))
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
  @Prop @Watch('motionPolicyChanged') reduceMotion: boolean = false;
  /** Inline uses the same production panel and draft; the default remains an anchored picker. */
  @Prop @Watch('external') inline: boolean = false;
  session: SxxwPresentationSession = new SxxwPresentationSession();
  onConfirm: (date: SxxwCivilDate) => void = (_date: SxxwCivilDate): void => {};
  onDraftChange: (date: SxxwCivilDate) => void = (_date: SxxwCivilDate): void => {};
  onCancel: (reason: SxxwDismissReason) => void = (_reason: SxxwDismissReason): void => {};
  @State private draft: SxxwCalendarDraft = new SxxwCalendarDraft();
  @State private triggerFocused: boolean = false;
  @State private triggerHovered: boolean = false;
  @State private triggerExpanded: boolean = false;
  private unsubscribe: (() => void) | undefined = undefined;
  private handledSequence: number = -1;
  private mounted: boolean = false;
  private draftInitialized: boolean = false;
  private inlineConfirmation: number = 0;
  aboutToAppear(): void { this.mounted = true; this.draft.focusPrefix = `sxxw-date-${this.getUniqueId()}`; this.draft.session = this.session; this.draft.onSingleDraft = (date: SxxwCivilDate): void => { this.onDraftChange(date); }; this.draft.onInlineConfirm = (): void => { this.confirmInline(); }; this.draft.onInlineCancel = (): void => { this.cancelInline(); }; this.external(); this.unsubscribe = this.session.subscribe((): void => { this.watchSession(); }); this.watchSession(); }
  aboutToDisappear(): void { this.mounted = false; this.inlineConfirmation++; this.unsubscribe?.(); this.unsubscribe = undefined; }
  private external(): void {
    this.draft.theme = this.theme; this.draft.syncConstraints(this.constraints); this.motionPolicyChanged(); this.draft.inline = this.inline;
    this.draft.confirmLabel = this.confirmLabel; this.draft.cancelLabel = this.cancelLabel; this.draft.syncWeekLabels(this.weekLabels); this.draft.previousLabel = this.previousMonthLabel; this.draft.nextLabel = this.nextMonthLabel;
    const key: string = this.value?.key ?? '';
    if (!this.draftInitialized || key !== this.draft.committedKey) { this.draftInitialized = true; this.draft.committedKey = key; this.draft.reset(this.value, undefined, this.initialMonth); }
  }
  private motionPolicyChanged(): void { this.draft.motionPolicy.reduceMotion = this.reduceMotion; }
  private watchSession(): void {
    this.triggerExpanded = this.session.isPresented;
    if (this.inline) { return; }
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
  private confirmInline(): void {
    const date: SxxwCivilDate | undefined = this.draft.single;
    if (this.isDisabled || !this.draft.canConfirm() || date === undefined) { return; }
    const request: number = ++this.inlineConfirmation, revision: number = this.draft.revision;
    this.onConfirm(date);
    // Resolve the host's latest @Prop after its render. Same-value refusal must restore
    // the committed highlight; a newer user draft, cancellation or reentrant rewrite wins.
    motionAfterFrame(this.getUIContext(), (): void => {
      if (this.mounted && this.inline && request === this.inlineConfirmation && revision === this.draft.revision) {
        this.draft.committedKey = this.value?.key ?? ''; this.draft.reset(this.value, undefined, this.initialMonth);
      }
    });
  }
  private cancelInline(): void { this.inlineConfirmation++; this.draft.reset(this.value, undefined, this.initialMonth); this.onCancel(SxxwDismissReason.Cancel); }
  @Builder private panel() { SxxwCalendarPanel({ state: this.draft }) }
  @Builder private trigger() {
    Row({ space: 6 }) {
      Text(this.value?.key ?? this.placeholder).fontSize(13).fontWeight(elementWeight(this.theme)).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).flexShrink(1)
        .fontColor(elementRole(this.theme, this.value === undefined ? SxxwComponentColorToken.datePickerFaint : SxxwComponentColorToken.datePickerValue))
      SxxwElementIcon({ kind: SxxwElementIconKind.Calendar, iconSize: 14, color: elementRole(this.theme, SxxwComponentColorToken.datePickerFaint) })
    }.padding({ left: 10, right: 10 }).constraintSize({ minHeight: 32 }).backgroundColor(elementRole(this.theme, SxxwComponentColorToken.datePickerControl))
      .border({ width: this.triggerFocused && this.theme.appearance === SxxwAppearance.Light ? 2 : 1, color: elementRole(this.theme, this.triggerFocused || (this.triggerExpanded && this.theme.appearance === SxxwAppearance.Dark) ? SxxwComponentColorToken.datePickerFocus : this.triggerHovered ? SxxwComponentColorToken.datePickerHoverBorder : SxxwComponentColorToken.datePickerBorder) })
      .animation({ duration: this.reduceMotion ? 0 : 120, curve: Curve.FastOutSlowIn }).borderRadius(this.theme.appearance === SxxwAppearance.Dark ? 8 : 4).opacity(this.isDisabled ? 0.5 : 1)
  }
  build() {
    if (this.inline) {
      SxxwCalendarPanel({ state: this.draft }).padding(10).width(268).constraintSize({ maxWidth: '100%' })
        .backgroundColor(elementRole(this.theme, SxxwComponentColorToken.datePickerPanel)).borderRadius(this.theme.appearance === SxxwAppearance.Dark ? 8 : 6)
        .border({ width: 1, color: elementRole(this.theme, SxxwComponentColorToken.datePickerBorder) }).enabled(!this.isDisabled).opacity(this.isDisabled ? 0.5 : 1)
    } else {
      SxxwPopover({ theme: this.theme, session: this.session, trigger: (): void => { this.trigger(); }, content: (): void => { this.panel(); }, label: this.label, isDisabled: this.isDisabled,
      surfaceColor: elementRole(this.theme, SxxwComponentColorToken.datePickerPanel), cornerRadius: this.theme.appearance === SxxwAppearance.Dark ? 8 : 6,
      onFocusChange: (focused: boolean): void => { this.triggerFocused = focused; }, onHoverChange: (hovered: boolean): void => { this.triggerHovered = hovered; },
      placement: SxxwPopoverPlacement.Below, maxWidth: 268, maxHeight: 460, gap: 6, minimumTriggerTouchHeight: 48, contentPadding: 10, showArrow: false, motion: SxxwPopoverMotion.DatePanel, reduceMotion: this.reduceMotion })
    }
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
  @Prop @Watch('motionPolicyChanged') reduceMotion: boolean = false;
  @Prop @Watch('external') inline: boolean = false;
  session: SxxwPresentationSession = new SxxwPresentationSession();
  onConfirm: (range: SxxwCivilDateRange) => void = (_range: SxxwCivilDateRange): void => {};
  onDraftChange: (range: SxxwDateRangeDraft) => void = (_range: SxxwDateRangeDraft): void => {};
  onCancel: (reason: SxxwDismissReason) => void = (_reason: SxxwDismissReason): void => {};
  @State private draft: SxxwCalendarDraft = new SxxwCalendarDraft();
  @State private triggerFocused: boolean = false;
  @State private triggerHovered: boolean = false;
  @State private triggerExpanded: boolean = false;
  private unsubscribe: (() => void) | undefined = undefined;
  private handledSequence: number = -1;
  private mounted: boolean = false;
  private draftInitialized: boolean = false;
  private inlineConfirmation: number = 0;
  aboutToAppear(): void { this.mounted = true; this.draft.range = true; this.draft.focusPrefix = `sxxw-range-${this.getUniqueId()}`; this.draft.session = this.session; this.draft.onRangeDraft = (range: SxxwDateRangeDraft): void => { this.onDraftChange(range); }; this.draft.onInlineConfirm = (): void => { this.confirmInline(); }; this.draft.onInlineCancel = (): void => { this.cancelInline(); }; this.external(); this.unsubscribe = this.session.subscribe((): void => { this.watchSession(); }); this.watchSession(); }
  aboutToDisappear(): void { this.mounted = false; this.inlineConfirmation++; this.unsubscribe?.(); this.unsubscribe = undefined; }
  private external(): void {
    this.draft.theme = this.theme; this.draft.syncConstraints(this.constraints); this.motionPolicyChanged(); this.draft.inline = this.inline;
    this.draft.confirmLabel = this.confirmLabel; this.draft.cancelLabel = this.cancelLabel; this.draft.syncWeekLabels(this.weekLabels); this.draft.previousLabel = this.previousMonthLabel; this.draft.nextLabel = this.nextMonthLabel;
    const key: string = this.value === undefined ? '' : `${this.value.start.key}/${this.value.end.key}`;
    if (!this.draftInitialized || key !== this.draft.committedKey) { this.draftInitialized = true; this.draft.committedKey = key; this.draft.reset(undefined, this.value, this.initialMonth); }
  }
  private motionPolicyChanged(): void { this.draft.motionPolicy.reduceMotion = this.reduceMotion; }
  private watchSession(): void {
    this.triggerExpanded = this.session.isPresented;
    if (this.inline) { return; }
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
  private confirmInline(): void {
    const range: SxxwCivilDateRange | undefined = this.draft.dates.complete;
    if (this.isDisabled || !this.draft.canConfirm() || range === undefined) { return; }
    const request: number = ++this.inlineConfirmation, revision: number = this.draft.revision;
    this.onConfirm(range);
    motionAfterFrame(this.getUIContext(), (): void => {
      if (this.mounted && this.inline && request === this.inlineConfirmation && revision === this.draft.revision) {
        this.draft.committedKey = this.value === undefined ? '' : `${this.value.start.key}/${this.value.end.key}`;
        this.draft.reset(undefined, this.value, this.initialMonth);
      }
    });
  }
  private cancelInline(): void { this.inlineConfirmation++; this.draft.reset(undefined, this.value, this.initialMonth); this.onCancel(SxxwDismissReason.Cancel); }
  @Builder private panel() { SxxwCalendarPanel({ state: this.draft }) }
  @Builder private trigger() {
    Row({ space: 6 }) {
      Text(this.value === undefined ? this.placeholder : `${this.value.start.key} → ${this.value.end.key}`).fontSize(13).fontWeight(elementWeight(this.theme))
        .fontColor(elementRole(this.theme, this.value === undefined ? SxxwComponentColorToken.datePickerFaint : SxxwComponentColorToken.datePickerValue)).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).flexShrink(1)
      SxxwElementIcon({ kind: SxxwElementIconKind.Calendar, iconSize: 14, color: elementRole(this.theme, SxxwComponentColorToken.datePickerFaint) })
    }.padding({ left: 10, right: 10 }).constraintSize({ minHeight: 32 }).backgroundColor(elementRole(this.theme, SxxwComponentColorToken.datePickerControl))
      .border({ width: this.triggerFocused && this.theme.appearance === SxxwAppearance.Light ? 2 : 1, color: elementRole(this.theme, this.triggerFocused || (this.triggerExpanded && this.theme.appearance === SxxwAppearance.Dark) ? SxxwComponentColorToken.datePickerFocus : this.triggerHovered ? SxxwComponentColorToken.datePickerHoverBorder : SxxwComponentColorToken.datePickerBorder) })
      .animation({ duration: this.reduceMotion ? 0 : 120, curve: Curve.FastOutSlowIn }).borderRadius(this.theme.appearance === SxxwAppearance.Dark ? 8 : 4).opacity(this.isDisabled ? 0.5 : 1)
  }
  build() {
    if (this.inline) {
      SxxwCalendarPanel({ state: this.draft }).padding(10).width(268).constraintSize({ maxWidth: '100%' })
        .backgroundColor(elementRole(this.theme, SxxwComponentColorToken.datePickerPanel)).borderRadius(this.theme.appearance === SxxwAppearance.Dark ? 8 : 6)
        .border({ width: 1, color: elementRole(this.theme, SxxwComponentColorToken.datePickerBorder) }).enabled(!this.isDisabled).opacity(this.isDisabled ? 0.5 : 1)
    } else {
      SxxwPopover({ theme: this.theme, session: this.session, trigger: (): void => { this.trigger(); }, content: (): void => { this.panel(); }, label: this.label, isDisabled: this.isDisabled,
      surfaceColor: elementRole(this.theme, SxxwComponentColorToken.datePickerPanel), cornerRadius: this.theme.appearance === SxxwAppearance.Dark ? 8 : 6,
      onFocusChange: (focused: boolean): void => { this.triggerFocused = focused; }, onHoverChange: (hovered: boolean): void => { this.triggerHovered = hovered; },
      placement: SxxwPopoverPlacement.Below, maxWidth: 268, maxHeight: 460, gap: 6, minimumTriggerTouchHeight: 48, contentPadding: 10, showArrow: false, motion: SxxwPopoverMotion.DatePanel, reduceMotion: this.reduceMotion })
    }
  }
}
