import { KeyCode } from '@kit.InputKit';
import { LengthMetrics } from '@kit.ArkUI';
import window from '@ohos.window';
import { SxxwAppearance, SxxwColorToken, SxxwComponentColorToken, SxxwTheme } from '@sxxw/theme';
import { SxxwElementOption, validateSxxwOptions, sxxwOptionRenderKey } from './ElementModels';
import { SxxwCheckState, nextSxxwCheckState, SxxwSliderConfiguration } from './ElementP1Models';
import { elementColor, elementRole, elementWeight } from './ElementStyle';
import { SxxwMotion, SxxwMotionColor, motionAfterFrame } from './ElementMotion';
import { motionLerp, motionOut, motionEaseOut, motionEaseIn, motionStandard, motionClamp } from './ElementMotionMath';

@Component
export struct SxxwRadioGroup {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('updateValue') value: string = '';
  @Prop @Watch('updateOptions') options: SxxwElementOption[] = [];
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @Prop isDisabled: boolean = false;
  @Prop label: string = '';
  @Prop selectedLabel: string = 'Selected';
  @Prop rtl: boolean = false;
  onSelect: (option: SxxwElementOption) => void = (_option: SxxwElementOption): void => {};
  onReselect: (option: SxxwElementOption) => void = (_option: SxxwElementOption): void => {};
  @State private nativeValue: string = '';
  @State private paints: Map<string, number> = new Map<string, number>();
  private motion: SxxwMotion | undefined = undefined;
  private group: string = '';
  private ignoreClick: string = '';
  private visible: boolean = true;
  aboutToAppear(): void { validateSxxwOptions(this.options); this.group = `sxxw-radio-${this.getUniqueId()}`; this.nativeValue = this.value; this.motion = new SxxwMotion(this.getUIContext()); this.snap(); }
  aboutToDisappear(): void { this.motion?.dispose(); this.motion = undefined; }
  private updateOptions(): void { validateSxxwOptions(this.options); this.updateValue(); }
  private snap(): void {
    this.motion?.stop(); const paints: Map<string, number> = new Map<string, number>();
    this.options.forEach((option: SxxwElementOption): void => { paints.set(option.id, option.id === this.value ? 1 : 0); }); this.paints = paints;
  }
  private updateValue(): void {
    this.nativeValue = this.value;
    if (this.motion === undefined || this.reduceMotion || !this.visible) { this.snap(); return; }
    const from: Map<string, number> = this.paints;
    this.motion.run(120, (p: number): void => {
      const next: Map<string, number> = new Map<string, number>();
      this.options.forEach((option: SxxwElementOption): void => { next.set(option.id, motionLerp(from.get(option.id) ?? 0, option.id === this.value ? 1 : 0, motionEaseOut(p))); }); this.paints = next;
    });
  }
  private activate(option: SxxwElementOption): void {
    if (this.isDisabled || option.disabled) { return; }
    if (option.id === this.value) { this.onReselect(option); } else { this.onSelect(option); }
    this.nativeValue = option.id; this.nativeValue = this.value;
  }
  private nativeChange(option: SxxwElementOption, selected: boolean): void {
    // ArkUI also emits onChange when controlled .checked follows a label/program
    // update. That is synchronization, not a second selection or a reselect.
    if (!selected || this.isDisabled || option.disabled || option.id === this.value) { return; }
    this.ignoreClick = option.id; this.activate(option);
    motionAfterFrame(this.getUIContext(), (): void => { if (this.ignoreClick === option.id) { this.ignoreClick = ''; } });
  }
  private handleKey(option: SxxwElementOption, event: KeyEvent): boolean {
    if (this.isDisabled || event.type !== KeyType.Down) { return false; }
    const enabled: SxxwElementOption[] = this.options.filter((item: SxxwElementOption): boolean => !item.disabled);
    if (enabled.length === 0) { return false; }
    const code: number = event.keyCode;
    let index: number = enabled.findIndex((item: SxxwElementOption): boolean => item.id === option.id);
    if (code === KeyCode.KEYCODE_MOVE_HOME) { index = 0; }
    else if (code === KeyCode.KEYCODE_MOVE_END) { index = enabled.length - 1; }
    else if (code === KeyCode.KEYCODE_DPAD_LEFT || code === KeyCode.KEYCODE_DPAD_RIGHT || code === KeyCode.KEYCODE_DPAD_UP || code === KeyCode.KEYCODE_DPAD_DOWN) {
      let forward: boolean = code === KeyCode.KEYCODE_DPAD_RIGHT || code === KeyCode.KEYCODE_DPAD_DOWN;
      if (this.rtl && (code === KeyCode.KEYCODE_DPAD_RIGHT || code === KeyCode.KEYCODE_DPAD_LEFT)) { forward = !forward; }
      index = (index + (forward ? 1 : -1) + enabled.length) % enabled.length;
    } else if (code === KeyCode.KEYCODE_SPACE || code === KeyCode.KEYCODE_ENTER) { this.activate(option); return true; }
    else { return false; }
    this.activate(enabled[index]); try { this.getUIContext().getFocusController().requestFocus(`${this.group}-${enabled[index].id}`); } catch (_error) {} return true;
  }
  build() {
    Column({ space: 0 }) {
      ForEach(this.options, (option: SxxwElementOption) => {
        Row({ space: 0 }) {
          Stack() {
            Radio({ value: option.id, group: this.group }).checked(this.nativeValue === option.id).width(16).height(16).padding(0).opacity(0)
              .responseRegion({ x: -16, y: -16, width: 48, height: 48 }).enabled(!this.isDisabled && !option.disabled)
              .accessibilityText(option.label).accessibilityLevel('yes').id(`${this.group}-${option.id}`)
              .onChange((selected: boolean): void => { this.nativeChange(option, selected); })
              .onClick((): void => { if (this.ignoreClick === option.id) { this.ignoreClick = ''; } else { this.activate(option); } })
              .onKeyEvent((event: KeyEvent): boolean => this.handleKey(option, event))
            Rect().radius(999).width(16).height(16).fill('transparent').stroke(elementRole(this.theme, SxxwComponentColorToken.checkboxBorder)).strokeWidth(1.2)
              .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
            Rect().radius(999).width(8).height(8).fill(elementRole(this.theme, SxxwComponentColorToken.checkboxFill))
              .scale({ x: this.paints.get(option.id) ?? 0, y: this.paints.get(option.id) ?? 0 })
              .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
          }.width(48).height(48).opacity(this.isDisabled || option.disabled ? 0.5 : 1)
          Text(option.label).fontSize(14).fontWeight(elementWeight(this.theme)).fontColor(elementColor(this.theme, this.isDisabled || option.disabled ? SxxwColorToken.contentDisabled : SxxwColorToken.contentPrimary))
            .accessibilityLevel('no').onClick((): void => { this.activate(option); })
        }.width('100%').constraintSize({ minHeight: 48 })
      }, (option: SxxwElementOption): string => sxxwOptionRenderKey(option))
    }.alignItems(HorizontalAlign.Start).accessibilityDescription(this.label).direction(this.rtl ? Direction.Rtl : Direction.Ltr)
      .onVisibleAreaChange([0, 1], (_expanding: boolean, ratio: number): void => { this.visible = ratio > 0; if (!this.visible) { this.snap(); } })
  }
}

@Component
export struct SxxwMixedCheckbox {
  @Prop @Watch('paint') theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('changed') value: SxxwCheckState = SxxwCheckState.Unchecked;
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @Prop @Watch('paint') isDisabled: boolean = false;
  @Prop label: string = '';
  @Prop uncheckedLabel: string = 'Unchecked';
  @Prop checkedLabel: string = 'Checked';
  @Prop mixedLabel: string = 'Mixed';
  onValueChange: (value: SxxwCheckState) => void = (_value: SxxwCheckState): void => {};
  @State private mark: number = 0;
  @State private bounce: number = 1;
  @State private fill: string = 'transparent';
  @State private line: string = 'transparent';
  @State private ink: string = 'transparent';
  @State private focused: boolean = false;
  @State private hovered: boolean = false;
  private motion: SxxwMotion | undefined = undefined;
  private colors: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  aboutToAppear(): void { this.motion = new SxxwMotion(this.getUIContext()); this.colors = new SxxwMotion(this.getUIContext()); this.snap(); }
  aboutToDisappear(): void { this.motion?.dispose(); this.colors?.dispose(); this.motion = undefined; this.colors = undefined; }
  private selected(): boolean { return this.value !== SxxwCheckState.Unchecked; }
  private targetFill(): string { return this.isDisabled ? elementColor(this.theme, SxxwColorToken.backgroundDisable) : elementRole(this.theme, this.selected() ? (this.hovered ? SxxwComponentColorToken.checkboxHoverFill : SxxwComponentColorToken.checkboxFill) : (this.hovered ? SxxwComponentColorToken.checkboxHoverBackground : SxxwComponentColorToken.checkboxBackground)); }
  private targetLine(): string { return this.isDisabled ? elementColor(this.theme, SxxwColorToken.contentDisabled) : this.selected() ? this.targetFill() : elementRole(this.theme, this.hovered ? SxxwComponentColorToken.checkboxHoverBorder : SxxwComponentColorToken.checkboxBorder); }
  private targetInk(): string { return this.isDisabled ? elementColor(this.theme, SxxwColorToken.contentDisabled) : elementRole(this.theme, SxxwComponentColorToken.checkboxMark); }
  private stateText(): string { return this.value === SxxwCheckState.Mixed ? this.mixedLabel : this.value === SxxwCheckState.Checked ? this.checkedLabel : this.uncheckedLabel; }
  private paint(): void {
    if (this.colors === undefined || this.reduceMotion || !this.visible) { this.fill = this.targetFill(); this.line = this.targetLine(); this.ink = this.targetInk(); return; }
    const fill: SxxwMotionColor = new SxxwMotionColor(this.fill), line: SxxwMotionColor = new SxxwMotionColor(this.line);
    const ink: SxxwMotionColor = new SxxwMotionColor(this.ink), toInk: SxxwMotionColor = new SxxwMotionColor(this.targetInk());
    const toFill: SxxwMotionColor = new SxxwMotionColor(this.targetFill()), toLine: SxxwMotionColor = new SxxwMotionColor(this.targetLine());
    this.colors.run(120, (p: number): void => { this.fill = fill.towards(toFill, motionStandard(p)); this.line = line.towards(toLine, motionStandard(p)); this.ink = ink.towards(toInk, motionStandard(p)); });
  }
  private snap(): void { this.motion?.stop(); this.colors?.stop(); this.mark = this.selected() ? 1 : 0; this.bounce = 1; this.fill = this.targetFill(); this.line = this.targetLine(); this.ink = this.targetInk(); }
  private changed(): void {
    this.paint(); if (this.motion === undefined || this.reduceMotion || !this.visible) { this.snap(); return; }
    const mark: number = this.mark, bounce: number = this.bounce;
    const selected: boolean = this.selected(); const duration: number = selected ? 240 : 220;
    this.motion.run(duration, (p: number): void => {
      const elapsed: number = duration * p; const delay: number = selected && mark <= 0 ? 80 : 0;
      const draw: number = motionClamp((elapsed - delay) / (selected ? 160 : 120));
      this.mark = motionLerp(mark, selected ? 1 : 0, selected ? motionOut(draw) : motionEaseIn(draw));
      const t: number = motionClamp(elapsed / 220), peak: number = selected ? 1.18 : 0.88;
      this.bounce = t < 0.4 ? motionLerp(bounce, peak, motionOut(t / 0.4)) : motionLerp(peak, 1, motionOut((t - 0.4) / 0.6));
    });
  }
  private markPath(): string {
    const scale: number = this.getUIContext().vp2px(1);
    const x: number = 3.625, y: number = 8;
    if (this.value === SxxwCheckState.Mixed) { return `M${x * scale} ${y * scale} L${(x + 8.75 * this.mark) * scale} ${y * scale}`; }
    const first: number = Math.sqrt(3.5 * 3.5 * 2), second: number = Math.sqrt(6.5 * 6.5 * 2);
    const length: number = Math.min(first + second, 14.2 * this.mark);
    if (length < first) { return `M${x * scale} ${y * scale} L${(x + 3.0625 * length / first) * scale} ${(y + 3.0625 * length / first) * scale}`; }
    return `M${x * scale} ${y * scale} L${6.6875 * scale} ${11.0625 * scale} L${(6.6875 + 5.6875 * (length - first) / second) * scale} ${(11.0625 - 5.6875 * (length - first) / second) * scale}`;
  }
  build() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 0 }) {
        Stack() {
          Rect().width(16).height(16).radius(this.theme.appearance === SxxwAppearance.Dark ? 4 : 2).fill(this.fill).stroke(this.line).strokeWidth(1.2)
          if (this.mark > 0) { Path().commands(this.markPath()).width(16).height(16).fill('transparent').stroke(this.ink).strokeWidth(1.4) }
          if (this.focused && !this.isDisabled) { Rect().width(22).height(22).radius(5).fill('transparent').stroke(elementRole(this.theme, SxxwComponentColorToken.checkboxFocusOutline)).strokeWidth(2) }
        }.width(48).height(48).scale({ x: this.bounce, y: this.bounce })
          .onMouse((event: MouseEvent): void => { const hover: boolean = !this.isDisabled && event.x >= 16 && event.x <= 32 && event.y >= 16 && event.y <= 32; if (hover !== this.hovered) { this.hovered = hover; this.paint(); } })
          .onHover((hover: boolean): void => { if (!hover && this.hovered) { this.hovered = false; this.paint(); } })
        Text(this.label).fontSize(12).fontWeight(elementWeight(this.theme)).fontColor(elementColor(this.theme, this.isDisabled ? SxxwColorToken.contentDisabled : SxxwColorToken.contentPrimary))
          .margin({ start: LengthMetrics.vp(-10) })
      }.constraintSize({ minHeight: 48 }).accessibilityLevel('no-hide-descendants')
    }.padding(0).backgroundColor('transparent').borderRadius(4).enabled(!this.isDisabled)
      .accessibilityText(`${this.label}, ${this.stateText()}`)
      .onClick((): void => { if (!this.isDisabled) { this.onValueChange(nextSxxwCheckState(this.value)); } })
      .onFocus((): void => { this.focused = true; }).onBlur((): void => { this.focused = false; })
      .onVisibleAreaChange([0, 1], (_expanding: boolean, ratio: number): void => { this.visible = ratio > 0; if (!this.visible) { this.snap(); } })
  }
}

@Component
export struct SxxwSlider {
  @Prop @Watch('updatePaints') theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('externalValue') value: number = 0;
  @Prop @Watch('configurationChanged') configuration: SxxwSliderConfiguration = new SxxwSliderConfiguration();
  @Prop @Watch('availabilityChanged') isDisabled: boolean = false;
  @Prop @Watch('availabilityChanged') isActive: boolean = true;
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @Prop label: string = '';
  @Prop rtl: boolean = false;
  @Prop showSpots: boolean = true;
  @Prop labels: string[] = [];
  onStart: (value: number) => void = (_value: number): void => {};
  onValueChange: (value: number) => void = (_value: number): void => {};
  onEnd: (value: number) => void = (_value: number): void => {};
  onCancel: (value: number) => void = (_value: number): void => {};
  @State private fraction: number = 0;
  @State private nativePosition: number = 0;
  @State private trackWidth: number = 0;
  @State private thumbScale: number = 1;
  @State private hovered: boolean = false;
  @State private focused: boolean = false;
  @State private track: string = 'transparent';
  @State private thumb: string = 'transparent';
  @State private progressStart: string = 'transparent';
  @State private progressEnd: string = 'transparent';
  private motion: SxxwMotion | undefined = undefined;
  private feedback: SxxwMotion | undefined = undefined;
  private colors: SxxwMotion | undefined = undefined;
  private dragging: boolean = false;
  private preview: number = 0;
  private visible: boolean = true;
  private generation: number = 0;
  private configurationKey: string = '';
  private controlId: string = '';
  private pointerObserved: boolean = false;
  private physicalGesture: boolean = false;
  private accessibilityOperation: boolean = false;
  private accessibilityHandled: boolean = false;
  private ownerWindow: window.Window | undefined = undefined;
  private windowListener: ((event: window.WindowEventType) => void) | undefined = undefined;
  aboutToAppear(): void {
    this.controlId = `sxxw-slider-${this.getUniqueId()}`; this.configurationKey = this.configKey(); this.motion = new SxxwMotion(this.getUIContext()); this.feedback = new SxxwMotion(this.getUIContext()); this.colors = new SxxwMotion(this.getUIContext()); this.snap();
    try { this.ownerWindow = window.findWindow(this.getUIContext().getWindowName()); this.windowListener = (event: window.WindowEventType): void => { if (event === window.WindowEventType.WINDOW_HIDDEN) { this.cleanup(); } }; this.ownerWindow.on('windowEvent', this.windowListener); } catch (_error) {}
  }
  aboutToDisappear(): void {
    this.cleanup(); this.motion?.dispose(); this.feedback?.dispose(); this.colors?.dispose();
    if (this.ownerWindow !== undefined && this.windowListener !== undefined) { try { this.ownerWindow.off('windowEvent', this.windowListener); } catch (_error) {} }
    this.ownerWindow = undefined; this.windowListener = undefined;
  }
  private allowed(): boolean { return !this.isDisabled && this.isActive && this.visible; }
  private cleanup(): void { this.generation++; this.dragging = false; this.hovered = false; this.pointerObserved = false; this.physicalGesture = false; this.accessibilityOperation = false; this.accessibilityHandled = false; this.snap(); }
  private configKey(): string { return `${this.configuration.minimum}/${this.configuration.maximum}/${this.configuration.step}`; }
  private configurationChanged(): void { const key: string = this.configKey(); if (key !== this.configurationKey) { this.configurationKey = key; this.cleanup(); } }
  private availabilityChanged(): void { if (!this.allowed()) { this.cleanup(); } else { this.externalValue(); } }
  private snap(): void {
    this.motion?.stop(); this.feedback?.stop(); this.colors?.stop();
    this.preview = this.configuration.normalize(this.value); this.fraction = this.configuration.fraction(this.value); this.nativePosition = this.fraction * 1000000; this.thumbScale = this.dragging && this.allowed() ? 1.2 : 1;
    this.track = elementRole(this.theme, SxxwComponentColorToken.sliderTrack); this.thumb = this.targetThumb();
    this.progressStart = elementRole(this.theme, SxxwComponentColorToken.sliderProgressStart); this.progressEnd = elementRole(this.theme, SxxwComponentColorToken.sliderProgressEnd);
  }
  private targetThumb(): string { return elementRole(this.theme, this.theme.appearance === SxxwAppearance.Dark && (this.dragging || this.hovered) && this.allowed() ? SxxwComponentColorToken.sliderThumbHover : SxxwComponentColorToken.sliderThumb); }
  private updatePaints(): void {
    if (this.colors === undefined || this.reduceMotion || !this.visible) { this.track = elementRole(this.theme, SxxwComponentColorToken.sliderTrack); this.thumb = this.targetThumb(); this.progressStart = elementRole(this.theme, SxxwComponentColorToken.sliderProgressStart); this.progressEnd = elementRole(this.theme, SxxwComponentColorToken.sliderProgressEnd); return; }
    const track: SxxwMotionColor = new SxxwMotionColor(this.track), thumb: SxxwMotionColor = new SxxwMotionColor(this.thumb), start: SxxwMotionColor = new SxxwMotionColor(this.progressStart), end: SxxwMotionColor = new SxxwMotionColor(this.progressEnd);
    const toTrack: SxxwMotionColor = new SxxwMotionColor(elementRole(this.theme, SxxwComponentColorToken.sliderTrack)), toThumb: SxxwMotionColor = new SxxwMotionColor(this.targetThumb()), toStart: SxxwMotionColor = new SxxwMotionColor(elementRole(this.theme, SxxwComponentColorToken.sliderProgressStart)), toEnd: SxxwMotionColor = new SxxwMotionColor(elementRole(this.theme, SxxwComponentColorToken.sliderProgressEnd));
    this.colors.run(120, (p: number): void => { const t: number = motionStandard(p); this.track = track.towards(toTrack, t); this.thumb = thumb.towards(toThumb, t); this.progressStart = start.towards(toStart, t); this.progressEnd = end.towards(toEnd, t); });
  }
  private feedbackChanged(): void {
    this.updatePaints(); const from: number = this.thumbScale; const target: number = !this.allowed() ? 1 : this.dragging ? 1.2 : this.hovered ? 1.15 : 1;
    if (this.feedback === undefined || this.reduceMotion || !this.visible) { this.thumbScale = target; return; }
    this.feedback.run(120, (p: number): void => { this.thumbScale = motionLerp(from, target, motionStandard(p)); });
  }
  private move(target: number, direct: boolean = false): void {
    const next: number = this.configuration.fraction(target); this.nativePosition = next * 1000000;
    if (direct || this.reduceMotion || !this.visible || this.motion === undefined) { this.motion?.stop(); this.fraction = next; return; }
    const from: number = this.fraction; this.motion.run(160, (p: number): void => { this.fraction = motionLerp(from, next, motionStandard(p)); });
  }
  private externalValue(): void { const normalized: number = this.configuration.normalize(this.value); if (!this.dragging) { this.preview = normalized; this.move(normalized); } }
  private begin(physical: boolean = false): void { if (!this.allowed() || this.dragging) { return; } this.dragging = true; this.physicalGesture = physical; this.preview = this.configuration.normalize(this.value); this.onStart(this.preview); this.feedbackChanged(); }
  private change(next: number): void { if (!this.allowed() || !this.dragging) { return; } const value: number = this.configuration.normalize(next); if (value !== this.preview) { this.preview = value; this.onValueChange(value); } this.move(value, true); }
  private finish(cancelled: boolean): void {
    if (!this.dragging) { return; } const requested: number = this.preview; this.dragging = false; this.physicalGesture = false;
    if (cancelled) { this.onCancel(requested); } else { this.onEnd(requested); }
    this.feedbackChanged(); const generation: number = ++this.generation;
    motionAfterFrame(this.getUIContext(), (): void => { if (generation === this.generation && !this.dragging) { this.preview = this.configuration.normalize(this.value); this.move(this.value); } });
  }
  private nativeChange(position: number, mode: SliderChangeMode): void {
    if (!this.allowed()) { return; } const requested: number = this.configuration.fromFraction(position / 1000000);
    if (!this.pointerObserved && !this.physicalGesture) {
      if (mode === SliderChangeMode.Begin) { this.accessibilityOperation = true; this.accessibilityHandled = false; this.begin(); return; }
      if (!this.accessibilityOperation || !this.accessibilityHandled) {
        const delta: number = position - this.nativePosition;
        if (delta !== 0) { this.begin(); this.change(this.configuration.nextValue(this.value, delta > 0)); this.finish(false); this.accessibilityHandled = true; }
      }
      if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) { this.accessibilityOperation = false; this.accessibilityHandled = false; }
      return;
    }
    if (mode === SliderChangeMode.Begin) { this.begin(true); }
    else if (mode === SliderChangeMode.Moving) { if (this.dragging) { this.change(requested); } }
    else if (mode === SliderChangeMode.End) { if (this.dragging) { this.change(requested); this.finish(false); } }
    else if (mode === SliderChangeMode.Click) { this.begin(true); this.change(requested); this.finish(false); }
  }
  private handleKey(event: KeyEvent): boolean {
    if (!this.allowed() || event.type !== KeyType.Down) { return false; } let next: number = this.configuration.normalize(this.value);
    if (event.keyCode === KeyCode.KEYCODE_MOVE_HOME) { next = this.configuration.minimum; }
    else if (event.keyCode === KeyCode.KEYCODE_MOVE_END) { next = this.configuration.maximum; }
    else if (event.keyCode === KeyCode.KEYCODE_DPAD_LEFT) { next = this.configuration.nextValue(next, this.rtl); }
    else if (event.keyCode === KeyCode.KEYCODE_DPAD_RIGHT) { next = this.configuration.nextValue(next, !this.rtl); }
    else if (event.keyCode === KeyCode.KEYCODE_DPAD_DOWN) { next = this.configuration.nextValue(next, false); }
    else if (event.keyCode === KeyCode.KEYCODE_DPAD_UP) { next = this.configuration.nextValue(next, true); }
    else if (event.keyCode === KeyCode.KEYCODE_PAGE_DOWN) { next = Math.max(this.configuration.minimum, next - (this.configuration.maximum - this.configuration.minimum) / 10); }
    else if (event.keyCode === KeyCode.KEYCODE_PAGE_UP) { next = Math.min(this.configuration.maximum, next + (this.configuration.maximum - this.configuration.minimum) / 10); }
    else { return false; }
    this.begin(); this.change(next); this.finish(false); return true;
  }
  private physical(): number { return this.rtl ? 1 - this.fraction : this.fraction; }
  build() {
    Column({ space: 0 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        Rect().width(Math.max(0, this.trackWidth - 10)).height(2).fill(this.track).position({ x: 5, y: 19 }).accessibilityLevel('no')
        Rect().width(Math.max(0, this.trackWidth - 10) * this.fraction).height(2).fill('transparent')
          .linearGradient({ angle: this.rtl ? 270 : 90, colors: [[this.progressStart, 0], [this.progressEnd, 1]] })
          .position({ x: this.rtl ? 5 + (this.trackWidth - 10) * (1 - this.fraction) : 5, y: 19 }).accessibilityLevel('no')
        if (this.showSpots) {
          ForEach([0, 1, 2, 3, 4], (index: number) => {
            Rect().radius(999).width(8).height(8).fill(this.fraction >= index / 4 ? this.progressEnd : this.thumb).stroke(this.track).strokeWidth(0.8)
              .position({ x: 1 + Math.max(0, this.trackWidth - 10) * (this.rtl ? 1 - index / 4 : index / 4), y: 16 }).accessibilityLevel('no')
          })
        }
        Rect().radius(999).width(14).height(14).fill(this.thumb).stroke(this.progressEnd).strokeWidth(2)
          .position({ x: 5 + Math.max(0, this.trackWidth - 10) * this.physical() - 7, y: 13 }).scale({ x: this.thumbScale, y: this.thumbScale }).accessibilityLevel('no')
        if (this.focused && this.allowed()) {
          Rect().radius(999).width(20).height(20).fill('transparent').stroke(elementRole(this.theme, SxxwComponentColorToken.sliderFocus)).strokeWidth(2)
            .position({ x: 5 + Math.max(0, this.trackWidth - 10) * this.physical() - 10, y: 10 }).accessibilityLevel('no')
        }
        Slider({ value: this.nativePosition, min: 0, max: 1000000, step: 0.01, style: SliderStyle.OutSet })
          .width('100%').height(40).opacity(0).enabled(this.allowed()).direction(this.rtl ? Direction.Rtl : Direction.Ltr).id(this.controlId)
          .sliderInteractionMode(SliderInteraction.SLIDE_AND_CLICK_UP).accessibilityText(`${this.label}, ${this.configuration.normalize(this.value)}, ${this.configuration.minimum}...${this.configuration.maximum}`)
          .onChange((position: number, mode: SliderChangeMode): void => { this.nativeChange(position, mode); })
          .onTouch((event: TouchEvent): void => {
            if (event.type === TouchType.Down) { this.pointerObserved = true; if (this.dragging) { this.physicalGesture = true; } try { this.getUIContext().getFocusController().requestFocus(this.controlId); } catch (_error) {} }
            else if (event.type === TouchType.Cancel) { this.finish(true); this.pointerObserved = false; }
            else if (event.type === TouchType.Up) { motionAfterFrame(this.getUIContext(), (): void => { this.pointerObserved = false; }); }
          })
          .onMouse((event: MouseEvent): void => { if (event.action === MouseAction.Press) { this.pointerObserved = true; if (this.dragging) { this.physicalGesture = true; } } else if (event.action === MouseAction.Release) { motionAfterFrame(this.getUIContext(), (): void => { this.pointerObserved = false; }); } })
          .onFocus((): void => { this.focused = true; }).onBlur((): void => { this.focused = false; })
          .onHover((hover: boolean): void => { this.hovered = hover; this.feedbackChanged(); })
          .onKeyEvent((event: KeyEvent): boolean => this.handleKey(event))
      }.width('100%').height(40).onAreaChange((_old: Area, area: Area): void => { this.trackWidth = Number(area.width); })
      if (this.labels.length > 0) {
        Row() { ForEach(this.labels, (text: string) => { Text(text).fontSize(12).fontWeight(400).fontColor(elementRole(this.theme, SxxwComponentColorToken.sliderLabel)) }) }
          .width('100%').justifyContent(FlexAlign.SpaceBetween).direction(this.rtl ? Direction.Rtl : Direction.Ltr)
      }
    }.width('100%').constraintSize({ minHeight: 48 }).opacity(this.isDisabled ? 0.5 : 1)
      .onVisibleAreaChange([0, 1], (_expanding: boolean, ratio: number): void => { this.visible = ratio > 0; if (!this.visible) { this.cleanup(); } })
  }
}
