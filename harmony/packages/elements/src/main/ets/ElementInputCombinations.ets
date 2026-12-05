import { LengthMetrics } from '@kit.ArkUI';
import { KeyCode } from '@kit.InputKit';
import { SxxwTheme } from '@sxxw/theme';
import { SxxwInput } from './ElementInputs';
import { SxxwIconButton } from './ElementActions';
import { SxxwElementIconKind } from './ElementIcons';
import { SxxwTextEdit, SxxwNumberFormatOptions, SxxwNumberFormatResult, sxxwNumberDisplay, sxxwFormatNumberEdit,
  sxxwReformatNumberEdit, sxxwReformatUserNumberEdit, sxxwNumberGroupingDeleteCaret } from './ElementP1Models';
import { motionAfterFrame } from './ElementMotion';

/** Canonical strings stay ungrouped; the same P0 TextInput is retained for every edit and theme update. */
@Component
export struct SxxwNumberInput {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('externalValue') value: string = '';
  @Prop @Watch('formatChanged') format: SxxwNumberFormatOptions = new SxxwNumberFormatOptions();
  @Prop label: string = '';
  @Prop placeholder: string = '';
  @Prop isDisabled: boolean = false;
  @Prop isReadOnly: boolean = false;
  @Prop reduceMotion: boolean = false;
  @Prop clearable: boolean = true;
  @Prop clearLabel: string = 'Clear';
  @Prop actionLabel: string = '';
  @Prop actionIcon: SxxwElementIconKind = SxxwElementIconKind.Ellipsis;
  textController: TextInputController = new TextInputController();
  onValueChange: (canonical: string) => void = (_canonical: string): void => {};
  onSelectionChange: (start: number, end: number) => void = (_start: number, _end: number): void => {};
  onClear: () => void = (): void => {};
  onAction: () => void = (): void => {};
  @State private display: string = '';
  private start: number = 0;
  private end: number = 0;
  private composing: boolean = false;
  private mounted: boolean = false;
  private generation: number = 0;
  private requestedCanonical: string | undefined = undefined;
  private focused: boolean = false;
  private appliedFormat: SxxwNumberFormatOptions = new SxxwNumberFormatOptions();
  private editingPending: boolean = false;
  aboutToAppear(): void { this.mounted = true; this.appliedFormat = this.format; this.display = sxxwNumberDisplay(this.value, this.format); }
  aboutToDisappear(): void { this.mounted = false; this.generation++; }
  private externalValue(): void {
    if (this.composing) { return; }
    if (this.requestedCanonical !== undefined && this.value === this.requestedCanonical) {
      this.requestedCanonical = undefined;
      if (!this.hasFormatChange()) { return; }
    }
    this.syncHostEdit();
  }
  private hasFormatChange(): boolean {
    return this.appliedFormat.groupSeparator !== this.format.groupSeparator ||
      this.appliedFormat.decimalSeparator !== this.format.decimalSeparator;
  }
  private formatChanged(): void {
    if (!this.composing && !this.editingPending && this.hasFormatChange()) { this.syncHostEdit(); }
  }
  private syncHostEdit(): void {
    const current: SxxwTextEdit = new SxxwTextEdit(this.display, this.start, this.end);
    const next: SxxwTextEdit = sxxwReformatNumberEdit(current, this.appliedFormat, this.format, this.value).editing;
    const generation: number = ++this.generation;
    this.editingPending = false;
    this.appliedFormat = this.format;
    this.display = next.text;
    // A second prop watcher can run before ArkUI reports the restored selection.
    this.start = next.selectionStart;
    this.end = next.selectionEnd;
    if (!this.mounted || !this.focused) { return; }
    motionAfterFrame(this.getUIContext(), (): void => {
      if (this.mounted && this.focused && !this.composing && !this.isDisabled && !this.isReadOnly && generation === this.generation) {
        this.textController.setTextSelection(next.selectionStart, next.selectionEnd);
      }
    });
  }
  private moveAcrossGroupingSeparator(forward: boolean, reportedOffset?: number): boolean {
    if (!this.mounted || !this.focused || this.composing || this.editingPending || this.isDisabled || this.isReadOnly) { return false; }
    const start: number = this.start;
    const end: number = this.end;
    const target: number | undefined = sxxwNumberGroupingDeleteCaret(new SxxwTextEdit(this.display, start, end), this.appliedFormat, forward);
    if (target === undefined) { return false; }
    // Native versions can report a selection endpoint or the deleted code unit for Backspace.
    if (reportedOffset !== undefined && reportedOffset !== start && reportedOffset !== end &&
        (forward || reportedOffset !== target)) { return false; }
    const generation: number = this.generation;
    // Defer the caret update until ArkUI returns from its deletion dispatch. Since
    // the text stays identical, a layout frame is not guaranteed after this event.
    setTimeout((): void => {
      if (this.mounted && this.focused && !this.composing && !this.isDisabled && !this.isReadOnly &&
          this.generation === generation && this.start === start && this.end === end) {
        this.textController.caretPosition(target);
      }
    }, 0);
    return true;
  }
  private beforeDelete(value: DeleteValue): boolean {
    return value.deleteValue !== this.appliedFormat.groupSeparator ||
      !this.moveAcrossGroupingSeparator(value.direction === TextDeleteDirection.FORWARD, value.deleteOffset);
  }
  private beforeKey(event: KeyEvent): boolean {
    const forward: boolean = event.keyCode === KeyCode.KEYCODE_FORWARD_DEL;
    if (event.type !== KeyType.Down || (!forward && event.keyCode !== KeyCode.KEYCODE_DEL)) { return false; }
    if (event.getModifierKeyState?.(['Ctrl']) || event.getModifierKeyState?.(['Alt']) || event.getModifierKeyState?.(['Shift'])) { return false; }
    return this.moveAcrossGroupingSeparator(forward);
  }
  private edit(editing: SxxwTextEdit): void {
    // ArkUI also reports text assigned by the host. Its echo must not cancel
    // a pending selection restore or be processed as a second user edit.
    if (!this.composing && !editing.isComposing && editing.text === this.display) { return; }
    const previous: SxxwTextEdit | undefined = this.composing ? undefined : new SxxwTextEdit(this.display, this.start, this.end);
    this.composing = editing.isComposing; this.display = editing.text;
    const generation: number = ++this.generation;
    this.editingPending = !this.composing;
    if (this.composing || this.isDisabled || this.isReadOnly) { return; }
    const sourceFormat: SxxwNumberFormatOptions = this.appliedFormat;
    // Selection notifications for this native edit finish before the frame callback.
    motionAfterFrame(this.getUIContext(), (): void => {
      if (!this.mounted || this.composing || this.isDisabled || this.isReadOnly || generation !== this.generation) { return; }
      const result: SxxwNumberFormatResult = sxxwReformatUserNumberEdit(previous, new SxxwTextEdit(editing.text, this.start, this.end), sourceFormat, this.format);
      const next: SxxwTextEdit = result.editing;
      this.editingPending = false; this.appliedFormat = this.format; this.display = next.text;
      if (result.canonical !== this.value) { this.requestedCanonical = result.canonical; this.onValueChange(result.canonical); }
      const requestedDisplay: string = this.display;
      motionAfterFrame(this.getUIContext(), (): void => {
        if (!this.mounted || this.composing || generation !== this.generation || this.display !== requestedDisplay) { return; }
        if (this.value !== result.canonical) { this.requestedCanonical = undefined; this.display = sxxwNumberDisplay(this.value, this.format); return; }
        if (this.isDisabled || this.isReadOnly || !this.focused) { return; }
        this.textController.setTextSelection(next.selectionStart, next.selectionEnd);
      });
    });
  }
  private selection(start: number, end: number): void {
    this.start = start; this.end = end;
    if (!this.composing) {
      const first: string = sxxwFormatNumberEdit(new SxxwTextEdit(this.display.substring(0, start)), this.appliedFormat).canonical;
      const last: string = sxxwFormatNumberEdit(new SxxwTextEdit(this.display.substring(0, end)), this.appliedFormat).canonical;
      this.onSelectionChange(first.length, last.length);
    }
  }
  build() {
    SxxwInput({ theme: this.theme, value: this.display, label: this.label, placeholder: this.placeholder,
      isDisabled: this.isDisabled, isReadOnly: this.isReadOnly, reduceMotion: this.reduceMotion, clearable: this.clearable, clearLabel: this.clearLabel,
      textController: this.textController, actionLabel: this.actionLabel, actionIcon: this.actionIcon, onAction: this.onAction,
      onEditingChange: (editing: SxxwTextEdit): void => { this.edit(editing); },
      onBeforeTextDelete: (value: DeleteValue): boolean => this.beforeDelete(value),
      onBeforeTextKey: (event: KeyEvent): boolean => this.beforeKey(event),
      onSelectionChange: (start: number, end: number): void => { this.selection(start, end); },
      onFocusChange: (focused: boolean): void => { this.focused = focused; }, onClear: this.onClear })
  }
}

/** Width changes keep both native Input children and their host-owned controllers alive. */
@Component
export struct SxxwInputPair {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop firstValue: string = '';
  @Prop secondValue: string = '';
  @Prop firstLabel: string = '';
  @Prop secondLabel: string = '';
  @Prop firstPlaceholder: string = '';
  @Prop secondPlaceholder: string = '';
  @Prop isDisabled: boolean = false;
  @Prop isReadOnly: boolean = false;
  @Prop reduceMotion: boolean = false;
  firstController: TextInputController = new TextInputController();
  secondController: TextInputController = new TextInputController();
  onFirstValueChange: (value: string) => void = (_value: string): void => {};
  onSecondValueChange: (value: string) => void = (_value: string): void => {};
  @State private availableWidth: number = 0;
  build() {
    Flex({ direction: FlexDirection.Row, wrap: FlexWrap.Wrap, alignItems: ItemAlign.Start, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
      SxxwInput({ theme: this.theme, value: this.firstValue, label: this.firstLabel, placeholder: this.firstPlaceholder,
        isDisabled: this.isDisabled, isReadOnly: this.isReadOnly, reduceMotion: this.reduceMotion, textController: this.firstController,
        onValueChange: this.onFirstValueChange })
        .width(Math.min(240, this.availableWidth > 0 ? this.availableWidth : 240)).constraintSize({ maxWidth: '100%' }).flexShrink(0)
      SxxwInput({ theme: this.theme, value: this.secondValue, label: this.secondLabel, placeholder: this.secondPlaceholder,
        isDisabled: this.isDisabled, isReadOnly: this.isReadOnly, reduceMotion: this.reduceMotion, textController: this.secondController,
        onValueChange: this.onSecondValueChange }).width(Math.min(96, this.availableWidth > 0 ? this.availableWidth : 96)).constraintSize({ maxWidth: '100%' }).flexShrink(0)
    }.width('100%').onAreaChange((_old: Area, area: Area): void => { this.availableWidth = Number(area.width); })
  }
}

/** A local action is independent of text ownership and can explicitly opt in to read-only use. */
@Component
export struct SxxwInputAction {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop icon: SxxwElementIconKind = SxxwElementIconKind.None;
  @Prop label: string = '';
  @Prop isDisabled: boolean = false;
  @Prop isReadOnly: boolean = false;
  @Prop allowsReadOnly: boolean = false;
  @Prop reduceMotion: boolean = false;
  onAction: () => void = (): void => {};
  build() {
    SxxwIconButton({ theme: this.theme, icon: this.icon, iconSize: 16, visualWidth: 24, visualHeight: 28, label: this.label,
      preserveInputFocus: true, transitionDuration: 120, isDisabled: this.isDisabled || (this.isReadOnly && !this.allowsReadOnly), reduceMotion: this.reduceMotion,
      onAction: (): void => { if (!this.isDisabled && (!this.isReadOnly || this.allowsReadOnly)) { this.onAction(); } } })
  }
}
