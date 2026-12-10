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
  @State private focusedOption: string = '';
  @State private hoveredOption: string = '';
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
              .onFocus((): void => { this.focusedOption = option.id; })
              .onBlur((): void => { if (this.focusedOption === option.id) { this.focusedOption = ''; } })
            Rect().radius(999).width(16).height(16)
              .fill(elementRole(this.theme, SxxwComponentColorToken.checkboxBackground))
              .stroke(elementRole(this.theme, option.id === this.value ? SxxwComponentColorToken.checkboxFill : this.hoveredOption === option.id ? SxxwComponentColorToken.checkboxHoverBorder : SxxwComponentColorToken.checkboxBorder)).strokeWidth(1.2)
              .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
              .animation({ duration: this.reduceMotion ? 0 : 120, curve: Curve.EaseOut })
            Rect().radius(999).width(8).height(8).fill(elementRole(this.theme, SxxwComponentColorToken.checkboxFill))
              .scale({ x: this.paints.get(option.id) ?? 0, y: this.paints.get(option.id) ?? 0 })
              .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
            if (this.focusedOption === option.id && !this.isDisabled && !option.disabled) {
              Rect().radius(999).width(22).height(22).fill('transparent')
                .stroke(elementRole(this.theme, SxxwComponentColorToken.checkboxFocusOutline)).strokeWidth(2)
                .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
            }
          }.width(16).height(16).clip(false).opacity(this.isDisabled || option.disabled ? 0.5 : 1)
          Text(option.label).fontSize(12).fontWeight(elementWeight(this.theme)).fontColor(elementColor(this.theme, SxxwColorToken.contentPrimary))
            .margin({ start: LengthMetrics.vp(6) }).opacity(this.isDisabled || option.disabled ? 0.5 : 1)
            .accessibilityLevel('no').onClick((): void => { this.activate(option); })
        }.width('100%').constraintSize({ minHeight: 48 })
          .onHover((hovered: boolean): void => { this.hoveredOption = hovered && !this.isDisabled && !option.disabled ? option.id : ''; })
      }, (option: SxxwElementOption): string => sxxwOptionRenderKey(option))
    }.alignItems(HorizontalAlign.Start).accessibilityDescription(this.label).direction(this.rtl ? Direction.Rtl : Direction.Ltr)
      .onVisibleAreaChange([0, 1], (_expanding: boolean, ratio: number): void => { this.visible = ratio > 0; if (!this.visible) { this.snap(); } })
  }
}

/** Same drawing model, hosted through API12 contentModifier so native Button's
 * disabled alpha cannot multiply the dedicated disabled palette a second time. */
@Observed
class SxxwMixedVisual {
  theme: SxxwTheme = new SxxwTheme();
  value: SxxwCheckState = SxxwCheckState.Unchecked;
  label: string = '';
  isDisabled: boolean = false;
  mark: number = 0;
  bounce: number = 1;
  fill: string = 'transparent';
  line: string = 'transparent';
  ink: string = 'transparent';
  focused: boolean = false;
  onHoverChanged: (hovered: boolean) => void = (_hovered: boolean): void => {};
}

class SxxwMixedButtonContent implements ContentModifier<ButtonConfiguration> {
  state: SxxwMixedVisual;
  constructor(state: SxxwMixedVisual) { this.state = state; }
  applyContent(): WrappedBuilder<[ButtonConfiguration]> { return wrapBuilder(sxxwMixedButtonDrawing); }
}

@Builder
function sxxwMixedButtonDrawing(configuration: ButtonConfiguration) {
  SxxwMixedDrawing({ state: (configuration.contentModifier as SxxwMixedButtonContent).state,
    onActivate: (x: number, y: number): void => { configuration.triggerClick(x, y); } })
}

@Component
struct SxxwMixedDrawing {
  @ObjectLink state: SxxwMixedVisual;
  onActivate: (x: number, y: number) => void = (_x: number, _y: number): void => {};
  private markPath(): string {
    const scale: number = this.getUIContext().vp2px(1);
    const x: number = 3.625, y: number = 8;
    if (this.state.value === SxxwCheckState.Mixed) { return `M${x * scale} ${y * scale} L${(x + 8.75 * this.state.mark) * scale} ${y * scale}`; }
    const first: number = Math.sqrt(3.5 * 3.5 * 2), second: number = Math.sqrt(6.5 * 6.5 * 2);
    const length: number = Math.min(first + second, 14.2 * this.state.mark);
    if (length < first) { return `M${x * scale} ${y * scale} L${(x + 3.0625 * length / first) * scale} ${(y + 3.0625 * length / first) * scale}`; }
    return `M${x * scale} ${y * scale} L${6.6875 * scale} ${11.0625 * scale} L${(6.6875 + 5.6875 * (length - first) / second) * scale} ${(11.0625 - 5.6875 * (length - first) / second) * scale}`;
  }
  build() {
    Row({ space: 6 }) {
      Stack() {
        Rect().width(16).height(16).radius(this.state.theme.appearance === SxxwAppearance.Dark ? 4 : 2).fill(this.state.fill).stroke(this.state.line).strokeWidth(1.2)
        if (this.state.mark > 0) { Path().commands(this.markPath()).width(16).height(16).fill('transparent').stroke(this.state.ink).strokeWidth(1.4) }
        if (this.state.focused && !this.state.isDisabled) { Rect().width(22).height(22).radius(this.state.theme.appearance === SxxwAppearance.Dark ? 7 : 5).fill('transparent').stroke(elementRole(this.state.theme, SxxwComponentColorToken.checkboxFocusOutline)).strokeWidth(2) }
      }.width(16).height(16).clip(false).scale({ x: this.state.bounce, y: this.state.bounce })
        .onMouse((event: MouseEvent): void => { this.state.onHoverChanged(!this.state.isDisabled && event.x >= 0 && event.x <= 16 && event.y >= 0 && event.y <= 16); })
        .onHover((hovered: boolean): void => { if (!hovered) { this.state.onHoverChanged(false); } })
      Text(this.state.label).fontSize(12).fontWeight(elementWeight(this.state.theme)).fontColor(elementColor(this.state.theme, this.state.isDisabled ? SxxwColorToken.contentDisabled : SxxwColorToken.contentPrimary))
    }.width('100%').constraintSize({ minHeight: 48 }).accessibilityLevel('no-hide-descendants')
      .gesture(TapGesture().onAction((event: GestureEvent): void => {
        const point: FingerInfo | undefined = event.fingerList[0];
        if (!this.state.isDisabled && point !== undefined) { this.onActivate(point.localX, point.localY); }
      }))
  }
}

@Component
export struct SxxwMixedCheckbox {
  @Prop @Watch('paint') theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('changed') value: SxxwCheckState = SxxwCheckState.Unchecked;
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @Prop @Watch('paint') isDisabled: boolean = false;
  @Prop @Watch('syncVisual') label: string = '';
  @Prop uncheckedLabel: string = 'Unchecked';
  @Prop checkedLabel: string = 'Checked';
  @Prop mixedLabel: string = 'Mixed';
  onValueChange: (value: SxxwCheckState) => void = (_value: SxxwCheckState): void => {};
  @State private visual: SxxwMixedVisual = new SxxwMixedVisual();
  private modifier: SxxwMixedButtonContent = new SxxwMixedButtonContent(this.visual);
  @State private hovered: boolean = false;
  private motion: SxxwMotion | undefined = undefined;
  private colors: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  aboutToAppear(): void { this.visual.onHoverChanged = (hovered: boolean): void => { if (hovered !== this.hovered) { this.hovered = hovered; this.paint(); } }; this.motion = new SxxwMotion(this.getUIContext()); this.colors = new SxxwMotion(this.getUIContext()); this.snap(); }
  aboutToDisappear(): void { this.motion?.dispose(); this.colors?.dispose(); this.motion = undefined; this.colors = undefined; }
  private syncVisual(): void { this.visual.theme = this.theme; this.visual.value = this.value; this.visual.label = this.label; this.visual.isDisabled = this.isDisabled; }
  private selected(): boolean { return this.value !== SxxwCheckState.Unchecked; }
  private targetFill(): string { return this.isDisabled ? elementColor(this.theme, SxxwColorToken.backgroundDisable) : elementRole(this.theme, this.selected() ? (this.hovered ? SxxwComponentColorToken.checkboxHoverFill : SxxwComponentColorToken.checkboxFill) : (this.hovered ? SxxwComponentColorToken.checkboxHoverBackground : SxxwComponentColorToken.checkboxBackground)); }
  private targetLine(): string { return this.isDisabled ? elementColor(this.theme, SxxwColorToken.contentDisabled) : this.selected() ? this.targetFill() : elementRole(this.theme, this.hovered ? SxxwComponentColorToken.checkboxHoverBorder : SxxwComponentColorToken.checkboxBorder); }
  private targetInk(): string { return this.isDisabled ? elementColor(this.theme, SxxwColorToken.contentDisabled) : elementRole(this.theme, SxxwComponentColorToken.checkboxMark); }
  private stateText(): string { return this.value === SxxwCheckState.Mixed ? this.mixedLabel : this.value === SxxwCheckState.Checked ? this.checkedLabel : this.uncheckedLabel; }
  private paint(): void {
    this.syncVisual();
    if (this.colors === undefined || this.reduceMotion || !this.visible) { this.visual.fill = this.targetFill(); this.visual.line = this.targetLine(); this.visual.ink = this.targetInk(); return; }
    const fill: SxxwMotionColor = new SxxwMotionColor(this.visual.fill), line: SxxwMotionColor = new SxxwMotionColor(this.visual.line);
    const ink: SxxwMotionColor = new SxxwMotionColor(this.visual.ink), toInk: SxxwMotionColor = new SxxwMotionColor(this.targetInk());
    const toFill: SxxwMotionColor = new SxxwMotionColor(this.targetFill()), toLine: SxxwMotionColor = new SxxwMotionColor(this.targetLine());
    this.colors.run(120, (p: number): void => { this.visual.fill = fill.towards(toFill, motionStandard(p)); this.visual.line = line.towards(toLine, motionStandard(p)); this.visual.ink = ink.towards(toInk, motionStandard(p)); });
  }
  private snap(): void { this.syncVisual(); this.motion?.stop(); this.colors?.stop(); this.visual.mark = this.selected() ? 1 : 0; this.visual.bounce = 1; this.visual.fill = this.targetFill(); this.visual.line = this.targetLine(); this.visual.ink = this.targetInk(); }
  private changed(): void {
    this.paint(); if (this.motion === undefined || this.reduceMotion || !this.visible) { this.snap(); return; }
    const mark: number = this.visual.mark, bounce: number = this.visual.bounce;
    const selected: boolean = this.selected(); const duration: number = selected ? 240 : 220;
    this.motion.run(duration, (p: number): void => {
      const elapsed: number = duration * p; const delay: number = selected && mark <= 0 ? 80 : 0;
      const draw: number = motionClamp((elapsed - delay) / (selected ? 160 : 120));
      this.visual.mark = motionLerp(mark, selected ? 1 : 0, selected ? motionOut(draw) : motionEaseIn(draw));
      const t: number = motionClamp(elapsed / 220), peak: number = selected ? 1.18 : 0.88;
      this.visual.bounce = t < 0.4 ? motionLerp(bounce, peak, motionOut(t / 0.4)) : motionLerp(peak, 1, motionOut((t - 0.4) / 0.6));
    });
  }
  build() {
    Button({ type: ButtonType.Normal }).contentModifier(this.modifier)
      .width('100%').constraintSize({ minHeight: 48 }).padding(0).backgroundColor('transparent').borderRadius(4).clip(false).enabled(!this.isDisabled)
      .accessibilityText(`${this.label}, ${this.stateText()}`)
      .onClick((): void => { if (!this.isDisabled) { this.onValueChange(nextSxxwCheckState(this.value)); } })
      .onFocus((): void => { this.visual.focused = true; }).onBlur((): void => { this.visual.focused = false; })
      .onVisibleAreaChange([0, 1], (_expanding: boolean, ratio: number): void => { this.visible = ratio > 0; if (!this.visible) { this.snap(); } })
  }
}

const sliderTrackInset: number = 5;
const sliderThumbRadius: number = 7;
const sliderTapSlop: number = 5;
const sliderNativeMaximum: number = 1000000;
// ArkUI stores native positions as float32. This step remains distinct at the upper bound.
const sliderNativeStep: number = 0.125;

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
  @State private labelHeight: number = 12;
  @State private thumbScale: number = 1;
  @State private haloOpacity: number = 0;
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
  private activePointer: TouchObject | undefined = undefined;
  private pointerPastSlop: boolean = false;
  private pointerAdjusting: boolean = false;
  private pointerTap: boolean = false;
  private accessibilityStart: number | undefined = undefined;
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
  private cleanup(): void { this.generation++; this.dragging = false; this.hovered = false; this.activePointer = undefined; this.accessibilityStart = undefined; this.accessibilityHandled = false; this.snap(); }
  private configKey(): string { return `${this.configuration.minimum}/${this.configuration.maximum}/${this.configuration.step}`; }
  private configurationChanged(): void { const key: string = this.configKey(); if (key !== this.configurationKey) { this.configurationKey = key; this.cleanup(); } }
  private availabilityChanged(): void { if (!this.allowed()) { this.cleanup(); } else { this.externalValue(); } }
  private snap(): void {
    this.motion?.stop(); this.feedback?.stop(); this.colors?.stop();
    this.preview = this.configuration.normalize(this.value); this.fraction = this.configuration.fraction(this.value); this.nativePosition = this.fraction * sliderNativeMaximum; this.thumbScale = this.dragging && this.allowed() ? 1.2 : 1;
    this.haloOpacity = this.theme.appearance === SxxwAppearance.Dark && this.allowed() && (this.dragging || this.hovered) ? 1 : 0;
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
    const halo: number = this.haloOpacity, targetHalo: number = this.theme.appearance === SxxwAppearance.Dark && this.allowed() && (this.dragging || this.hovered) ? 1 : 0;
    if (this.feedback === undefined || this.reduceMotion || !this.visible) { this.thumbScale = target; this.haloOpacity = targetHalo; return; }
    this.feedback.run(120, (p: number): void => { const t: number = motionStandard(p); this.thumbScale = motionLerp(from, target, t); this.haloOpacity = motionLerp(halo, targetHalo, t); });
  }
  private move(target: number, direct: boolean = false): void {
    const next: number = this.configuration.fraction(target); this.nativePosition = next * sliderNativeMaximum;
    if (direct || this.reduceMotion || !this.visible || this.motion === undefined) { this.motion?.stop(); this.fraction = next; return; }
    const from: number = this.fraction; this.motion.run(160, (p: number): void => { this.fraction = motionLerp(from, next, motionStandard(p)); });
  }
  private externalValue(): void { const normalized: number = this.configuration.normalize(this.value); if (!this.dragging) { this.preview = normalized; this.move(normalized); } }
  private begin(): boolean {
    if (!this.allowed() || this.dragging) { return false; }
    const generation: number = ++this.generation;
    this.dragging = true; this.preview = this.configuration.normalize(this.value);
    this.onStart(this.preview);
    if (generation !== this.generation || !this.dragging) { return false; }
    this.feedbackChanged(); return true;
  }
  private change(next: number): void {
    if (!this.allowed() || !this.dragging) { return; }
    const value: number = this.configuration.normalize(next);
    const changed: boolean = value !== this.preview;
    this.preview = value;
    this.move(value, true);
    if (changed) { this.onValueChange(value); }
  }
  private finish(cancelled: boolean): void {
    if (!this.dragging) { return; }
    const requested: number = this.preview, generation: number = this.generation;
    this.dragging = false;
    if (cancelled) { this.onCancel(requested); } else { this.onEnd(requested); }
    if (generation !== this.generation) { return; }
    this.feedbackChanged();
    motionAfterFrame(this.getUIContext(), (): void => { if (generation === this.generation && !this.dragging) { this.preview = this.configuration.normalize(this.value); this.move(this.value); } });
  }
  private adjust(next: number): void {
    if (!this.begin()) { return; }
    const generation: number = this.generation;
    this.change(next);
    if (generation === this.generation) { this.finish(false); }
  }
  private nativeChange(position: number, mode: SliderChangeMode): void {
    if (!this.allowed() || this.activePointer !== undefined) { return; }
    if (mode === SliderChangeMode.Begin) {
      // The native Slider can report Begin before delivering the matching TouchType.Down.
      this.accessibilityStart = position; this.accessibilityHandled = false; return;
    }
    const start: number | undefined = this.accessibilityStart;
    if (start === undefined) { return; }
    const ending: boolean = mode === SliderChangeMode.End || mode === SliderChangeMode.Click;
    const delta: number = position - start;
    const shouldStep: boolean = !this.accessibilityHandled && delta !== 0;
    const shouldFinish: boolean = shouldStep || (ending && !this.accessibilityHandled);
    if (ending) { this.accessibilityStart = undefined; this.accessibilityHandled = false; }
    else if (shouldStep) { this.accessibilityHandled = true; }
    if (!shouldFinish) { return; }
    this.adjust(shouldStep ? this.configuration.nextValue(this.value, delta > 0) : this.configuration.normalize(this.value));
  }
  private trackLength(): number { return Math.max(0, this.trackWidth - 2 * sliderTrackInset); }
  private trackX(fraction: number): number { return sliderTrackInset + this.trackLength() * fraction; }
  private physical(): number { return this.rtl ? 1 - this.fraction : this.fraction; }
  private changeAtPointer(x: number): void {
    const length: number = this.trackLength();
    if (!Number.isFinite(x) || length === 0) { return; }
    const offset: number = x - sliderTrackInset;
    this.change(this.configuration.fromFraction((this.rtl ? length - offset : offset) / length));
  }
  private touch(event: TouchEvent): void {
    if (!this.allowed()) { return; }
    const active: TouchObject | undefined = this.activePointer;
    const point: TouchObject | undefined = event.changedTouches.find((item: TouchObject): boolean =>
      active === undefined || item.id === active.id);
    if (event.type === TouchType.Down && active === undefined && point !== undefined) {
      this.activePointer = point;
      this.pointerPastSlop = false;
      this.pointerAdjusting = false;
      const thumbX: number = this.trackX(this.physical());
      this.pointerTap = Math.abs(point.x - thumbX) > sliderThumbRadius || Math.abs(point.y - 20) > sliderThumbRadius;
      this.accessibilityStart = undefined;
      this.accessibilityHandled = false;
      if (!this.begin()) { return; }
      try { this.getUIContext().getFocusController().requestFocus(this.controlId); } catch (_error) {}
      return;
    }
    if (active === undefined || (point === undefined && event.changedTouches.length > 0)) { return; }
    if (point !== undefined) {
      const dx: number = point.x - active.x, dy: number = point.y - active.y;
      // Pick a direction once so a vertical scroll cannot turn into a slider change.
      if (!this.pointerPastSlop && dx * dx + dy * dy > sliderTapSlop * sliderTapSlop) {
        this.pointerPastSlop = true;
        this.pointerAdjusting = Math.abs(dx) > Math.abs(dy);
        this.pointerTap = false;
      }
      if ((event.type === TouchType.Move && this.pointerAdjusting) ||
          (event.type === TouchType.Up && (this.pointerAdjusting || this.pointerTap))) {
        this.changeAtPointer(point.x);
      }
    }
    if (this.activePointer === active && (event.type === TouchType.Up || event.type === TouchType.Cancel)) {
      this.activePointer = undefined;
      this.finish(event.type === TouchType.Cancel);
    }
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
    this.adjust(next); return true;
  }
  private visualHeight(): number { return this.labels.length > 0 ? Math.max(46, 34 + this.labelHeight) : 40; }
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
        Rect().radius(999).width(this.trackLength()).height(2).fill(this.track).position({ x: sliderTrackInset, y: 19 }).accessibilityLevel('no')
        Rect().radius(999).width(this.trackLength() * this.fraction).height(2).fill('transparent')
          .linearGradient({ angle: this.rtl ? 270 : 90, colors: [[this.progressStart, 0], [this.progressEnd, 1]] })
          .position({ x: this.trackX(this.rtl ? 1 - this.fraction : 0), y: 19 }).accessibilityLevel('no')
        if (this.showSpots) {
          ForEach([0, 1, 2, 3, 4], (index: number) => {
            Rect().radius(999).width(8).height(8).fill(this.fraction >= index / 4 ? this.progressEnd : this.thumb)
              .stroke(this.fraction >= index / 4 ? this.progressEnd : this.track).strokeWidth(0.8)
              .position({ x: this.trackX(this.rtl ? 1 - index / 4 : index / 4) - 4, y: 16 }).accessibilityLevel('no')
          })
        }
        Rect().radius(999).width(20).height(20).fill(elementRole(this.theme, SxxwComponentColorToken.sliderHalo))
          .position({ x: this.trackX(this.physical()) - 10, y: 10 })
          .scale({ x: this.thumbScale, y: this.thumbScale })
          .opacity(this.theme.appearance === SxxwAppearance.Dark ? this.haloOpacity : 0)
          .accessibilityLevel('no').hitTestBehavior(HitTestMode.None)
        Rect().radius(999).width(14).height(14).fill(this.thumb).stroke(this.progressEnd).strokeWidth(2)
          .position({ x: this.trackX(this.physical()) - sliderThumbRadius, y: 13 }).scale({ x: this.thumbScale, y: this.thumbScale }).accessibilityLevel('no')
        if (this.focused && this.allowed()) {
          Rect().radius(999).width(20).height(20).fill('transparent').stroke(elementRole(this.theme, SxxwComponentColorToken.sliderFocus)).strokeWidth(2)
            .position({ x: this.trackX(this.physical()) - 10, y: 10 }).accessibilityLevel('no')
        }
        Slider({ value: this.nativePosition, min: 0, max: sliderNativeMaximum, step: sliderNativeStep, style: SliderStyle.NONE })
          .width('100%').height(40).enabled(this.allowed()).direction(this.rtl ? Direction.Rtl : Direction.Ltr).id(this.controlId)
          // Keep the native accessibility node visible while the custom track and focus ring draw underneath it.
          .trackColor(Color.Transparent).selectedColor(Color.Transparent).focusBox({ strokeWidth: LengthMetrics.vp(0) })
          .sliderInteractionMode(SliderInteraction.SLIDE_AND_CLICK_UP)
          .accessibilityLevel('yes').accessibilityText(`${this.label}, ${this.configuration.normalize(this.value)}, ${this.configuration.minimum}...${this.configuration.maximum}`)
          .onChange((position: number, mode: SliderChangeMode): void => { this.nativeChange(position, mode); })
          .onTouch((event: TouchEvent): void => { this.touch(event); })
          .onFocus((): void => { this.focused = true; }).onBlur((): void => { this.focused = false; })
          .onHover((hover: boolean): void => { this.hovered = hover; this.feedbackChanged(); })
          // Consume the step before the native Slider can also report it through onChange.
          .onKeyPreIme((event: KeyEvent): boolean => this.handleKey(event))
      if (this.labels.length > 0) {
        Row() { ForEach(this.labels, (text: string) => { Text(text).fontSize(12).lineHeight(12).fontWeight(400).fontColor(elementRole(this.theme, SxxwComponentColorToken.sliderLabel)) }) }
          .width('100%').justifyContent(FlexAlign.SpaceBetween).direction(this.rtl ? Direction.Rtl : Direction.Ltr).position({ x: 0, y: 33 })
          .onAreaChange((_old: Area, area: Area): void => { const height: number = Number(area.height); if (Math.abs(height - this.labelHeight) > 0.1) { this.labelHeight = height; } })
      }
    }.width('100%').height(this.visualHeight()).constraintSize({ minHeight: 48 }).opacity(this.isDisabled ? 0.5 : 1)
      .onAreaChange((_old: Area, area: Area): void => { this.trackWidth = Number(area.width); })
      .onVisibleAreaChange([0, 1], (_expanding: boolean, ratio: number): void => { this.visible = ratio > 0; if (!this.visible) { this.cleanup(); } })
  }
}
