import { LengthMetrics } from '@kit.ArkUI';
import { SxxwAppearance, SxxwColorToken, SxxwComponentColorToken, SxxwTheme } from '@sxxw/theme';
import { SxxwElementOption, SxxwSegmentedSize, SxxwSegmentedVariant, SxxwSwitchSize, sxxwOptionRenderKey, validateSxxwOptions } from './ElementModels';
import { elementWeight, elementColor, elementRole } from './ElementStyle';
import { SxxwMotion, SxxwMotionColor, SxxwMotionLabel } from './ElementMotion';
import { motionClamp, motionEaseIn, motionLerp, motionOut, motionRect, motionSpring, motionStandard, SxxwMotionRect } from './ElementMotionMath';

@Component
export struct SxxwCheckbox {
  @Prop @Watch('updateColors') theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('valueChanged') value: boolean = false;
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @State private nativeValue: boolean = false;
  @Prop label: string = '';
  @Prop @Watch('updateColors') isDisabled: boolean = false;
  onValueChange: (value: boolean) => void = (_value: boolean): void => {};
  @State private mark: number = 0;
  @State private bounce: number = 1;
  @State private fill: string = 'transparent';
  @State private line: string = 'transparent';
  @State private ink: string = 'transparent';
  @State private focused: boolean = false;
  @State private hovered: boolean = false;
  private motion: SxxwMotion | undefined = undefined;
  private colorMotion: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  aboutToAppear(): void {
    this.nativeValue = this.value; this.mark = this.value ? 1 : 0;
    this.motion = new SxxwMotion(this.getUIContext()); this.colorMotion = new SxxwMotion(this.getUIContext()); this.snapColors();
  }
  aboutToDisappear(): void { this.motion?.dispose(); this.colorMotion?.dispose(); this.motion = undefined; this.colorMotion = undefined; }
  private targetFill(): string {
    return this.isDisabled ? elementColor(this.theme, SxxwColorToken.backgroundDisable) :
      elementRole(this.theme, this.value ? (this.hovered ? SxxwComponentColorToken.checkboxHoverFill : SxxwComponentColorToken.checkboxFill) :
        (this.hovered ? SxxwComponentColorToken.checkboxHoverBackground : SxxwComponentColorToken.checkboxBackground));
  }
  private targetLine(): string {
    return this.isDisabled ? elementColor(this.theme, SxxwColorToken.contentDisabled) : this.value ? this.targetFill() :
      elementRole(this.theme, this.hovered ? SxxwComponentColorToken.checkboxHoverBorder : SxxwComponentColorToken.checkboxBorder);
  }
  private targetInk(): string { return this.isDisabled ? elementColor(this.theme, SxxwColorToken.contentDisabled) : elementRole(this.theme, SxxwComponentColorToken.checkboxMark); }
  private snapColors(): void { this.colorMotion?.stop(); this.fill = this.targetFill(); this.line = this.targetLine(); this.ink = this.targetInk(); }
  private updateColors(): void {
    if (this.colorMotion === undefined || this.reduceMotion || !this.visible) { this.snapColors(); return; }
    const fromFill: SxxwMotionColor = new SxxwMotionColor(this.fill);
    const fromLine: SxxwMotionColor = new SxxwMotionColor(this.line);
    const fromInk: SxxwMotionColor = new SxxwMotionColor(this.ink);
    const toFill: SxxwMotionColor = new SxxwMotionColor(this.targetFill());
    const toLine: SxxwMotionColor = new SxxwMotionColor(this.targetLine());
    const toInk: SxxwMotionColor = new SxxwMotionColor(this.targetInk());
    this.colorMotion.run(120, (p: number): void => {
      const t: number = motionStandard(p); this.fill = fromFill.towards(toFill, t); this.line = fromLine.towards(toLine, t); this.ink = fromInk.towards(toInk, t);
    });
  }
  private snap(): void { this.motion?.stop(); this.mark = this.value ? 1 : 0; this.bounce = 1; this.snapColors(); }
  private valueChanged(): void {
    this.nativeValue = this.value; this.updateColors();
    if (this.motion === undefined || this.reduceMotion || !this.visible) { this.snap(); return; }
    const fromMark: number = this.mark;
    const fromScale: number = this.bounce;
    const selected: boolean = this.value;
    const duration: number = selected ? 240 : 220;
    this.motion.run(duration, (p: number): void => {
      const elapsed: number = p * duration;
      const draw: number = motionClamp((elapsed - (selected && fromMark <= 0 ? 80 : 0)) / (selected ? 160 : 120));
      this.mark = motionLerp(fromMark, selected ? 1 : 0, selected ? motionOut(draw) : motionEaseIn(draw));
      const t: number = motionClamp(elapsed / 220);
      const peak: number = selected ? 1.18 : 0.88;
      this.bounce = t < 0.4 ? motionLerp(fromScale, peak, motionOut(t / 0.4)) : motionLerp(peak, 1, motionOut((t - 0.4) / 0.6));
    });
  }
  private requestValue(next: boolean): void {
    try { if (!this.isDisabled && next !== this.value) { this.onValueChange(next); } }
    finally { this.nativeValue = next; this.nativeValue = this.value; }
  }
  private markPath(): string {
    const first: number = Math.sqrt(3.4 * 3.4 + 3.3 * 3.3);
    const second: number = Math.sqrt(6.6 * 6.6 + 6.8 * 6.8);
    const length: number = (first + second) * this.mark;
    const scale: number = this.getUIContext().vp2px(1);
    let path: string = 'M' + 3 * scale + ' ' + 8.5 * scale;
    if (length < first) {
      path += ' L' + (3 + 3.4 * length / first) * scale + ' ' + (8.5 + 3.3 * length / first) * scale;
    } else {
      path += ' L' + 6.4 * scale + ' ' + 11.8 * scale + ' L' + (6.4 + 6.6 * (length - first) / second) * scale + ' ' + (11.8 - 6.8 * (length - first) / second) * scale;
    }
    return path;
  }
  build() {
    Row({ space: this.theme.scalar('spacing.s6') }) {
      Stack() {
        Checkbox().select(this.nativeValue).width(16).height(16).padding(0).opacity(0)
          .responseRegion({ x: -16, y: -16, width: 48, height: 48 }).accessibilityLevel('yes')
          .enabled(!this.isDisabled).accessibilityText(this.label)
          .onChange((next: boolean): void => { this.requestValue(next); })
          .onFocus((): void => { this.focused = true; }).onBlur((): void => { this.focused = false; })
        Stack() {
          Rect().width(16).height(16).radius(this.theme.appearance === SxxwAppearance.Dark ? 4 : 2)
            .fill(this.fill).stroke(this.line).strokeWidth(1.2)
          if (this.mark > 0) {
            Path().commands(this.markPath()).width(16).height(16).fill('transparent').stroke(this.ink).strokeWidth(1.4)
              .strokeLineCap(LineCapStyle.Round).strokeLineJoin(LineJoinStyle.Round)
          }
        }.width(16).height(16).scale({ x: this.bounce, y: this.bounce })
          .hitTestBehavior(HitTestMode.Transparent).accessibilityLevel('no-hide-descendants')
        if (this.focused && !this.isDisabled) {
          Rect().width(22).height(22).radius(this.theme.appearance === SxxwAppearance.Dark ? 7 : 5).fill('transparent')
            .stroke(elementRole(this.theme, SxxwComponentColorToken.checkboxFocusOutline)).strokeWidth(2)
            .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        }
      }.width(48).height(48)
        .onMouse((event: MouseEvent): void => {
          const hover: boolean = !this.isDisabled && event.x >= 16 && event.x <= 32 && event.y >= 16 && event.y <= 32;
          if (hover !== this.hovered) { this.hovered = hover; this.updateColors(); }
        })
        .onHover((hover: boolean): void => { if (!hover && this.hovered) { this.hovered = false; this.updateColors(); } })
      Text(this.label).fontSize(this.theme.scalar('font.size.s12')).fontWeight(elementWeight(this.theme))
        .fontColor(elementColor(this.theme, this.isDisabled ? SxxwColorToken.contentDisabled : SxxwColorToken.contentPrimary))
        .margin({ start: LengthMetrics.vp(-16) }).accessibilityLevel('no')
        .onClick((): void => { if (!this.isDisabled) { this.onValueChange(!this.value); } })
    }.constraintSize({ minHeight: 48 })
      .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => { const visible: boolean = ratio > 0; this.visible = visible; if (!visible) { this.snap(); } })
  }
}

@Component
export struct SxxwSwitch {
  @Prop @Watch('updateColors') theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('valueChanged') value: boolean = false;
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @State private nativeValue: boolean = false;
  @Prop label: string = '';
  @Prop @Watch('sizeChanged') controlSize: SxxwSwitchSize = SxxwSwitchSize.MD;
  @Prop @Watch('updateColors') isDisabled: boolean = false;
  onValueChange: (value: boolean) => void = (_value: boolean): void => {};
  @State private thumbPosition: number = 0;
  @State private thumbWidth: number = 18;
  @State private trackColor: string = 'transparent';
  @State private thumbColor: string = 'transparent';
  @State private trackLine: string = 'transparent';
  @State private focused: boolean = false;
  @State private hovered: boolean = false;
  private motion: SxxwMotion | undefined = undefined;
  private colorMotion: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  private small(): boolean { return this.controlSize === SxxwSwitchSize.SM; }
  private diameter(): number { return this.small() ? 12 : 18; }
  private targetTrack(): string { return elementRole(this.theme, this.value ? this.hovered && !this.isDisabled ? SxxwComponentColorToken.switchOnHoverTrack : SxxwComponentColorToken.switchOnTrack : SxxwComponentColorToken.switchOffTrack); }
  private targetThumb(): string { return elementRole(this.theme, this.value ? SxxwComponentColorToken.switchOnThumb : this.hovered && !this.focused && !this.isDisabled ? SxxwComponentColorToken.switchOffHoverThumb : SxxwComponentColorToken.switchOffThumb); }
  private targetLine(): string { return this.focused ? 'transparent' : elementRole(this.theme, this.value ? SxxwComponentColorToken.switchOnOutline : this.hovered && !this.isDisabled ? SxxwComponentColorToken.switchOffHoverOutline : SxxwComponentColorToken.switchOffOutline); }
  aboutToAppear(): void {
    this.nativeValue = this.value; this.thumbPosition = this.value ? 1 : 0; this.thumbWidth = this.diameter();
    this.motion = new SxxwMotion(this.getUIContext()); this.colorMotion = new SxxwMotion(this.getUIContext());
    this.trackColor = this.targetTrack(); this.thumbColor = this.targetThumb(); this.trackLine = this.targetLine(); this.valueChanged();
  }
  aboutToDisappear(): void { this.motion?.dispose(); this.colorMotion?.dispose(); this.motion = undefined; this.colorMotion = undefined; }
  private snap(): void {
    this.motion?.stop(); this.colorMotion?.stop(); this.thumbPosition = this.value ? 1 : 0; this.thumbWidth = this.diameter();
    this.trackColor = this.targetTrack(); this.thumbColor = this.targetThumb(); this.trackLine = this.targetLine();
  }
  private sizeChanged(): void { this.snap(); }
  private updateColors(): void {
    if (this.colorMotion === undefined || this.reduceMotion || !this.visible) { this.colorMotion?.stop(); this.trackColor = this.targetTrack(); this.thumbColor = this.targetThumb(); this.trackLine = this.targetLine(); return; }
    const track: SxxwMotionColor = new SxxwMotionColor(this.trackColor);
    const thumb: SxxwMotionColor = new SxxwMotionColor(this.thumbColor);
    const line: SxxwMotionColor = new SxxwMotionColor(this.trackLine);
    const targetTrack: SxxwMotionColor = new SxxwMotionColor(this.targetTrack());
    const targetThumb: SxxwMotionColor = new SxxwMotionColor(this.targetThumb());
    const targetLine: SxxwMotionColor = new SxxwMotionColor(this.targetLine());
    this.colorMotion.run(120, (p: number): void => { const t: number = motionStandard(p); this.trackColor = track.towards(targetTrack, t); this.thumbColor = thumb.towards(targetThumb, t); this.trackLine = line.towards(targetLine, t); });
  }
  private valueChanged(): void {
    this.nativeValue = this.value; this.updateColors();
    if (this.motion === undefined || this.reduceMotion || !this.visible) { this.snap(); return; }
    const from: number = this.thumbPosition;
    const fromWidth: number = this.thumbWidth;
    const target: number = this.value ? 1 : 0;
    const diameter: number = this.diameter();
    const peak: number = this.small() ? 14 : 21;
    this.motion.run(220, (p: number): void => {
      this.thumbPosition = motionLerp(from, target, motionSpring(p));
      this.thumbWidth = p < 0.45 ? motionLerp(fromWidth, peak, motionOut(p / 0.45)) : motionLerp(peak, diameter, motionOut((p - 0.45) / 0.55));
    });
  }
  private requestValue(next: boolean): void {
    try { if (!this.isDisabled && next !== this.value) { this.onValueChange(next); } }
    finally { this.nativeValue = next; this.nativeValue = this.value; }
  }
  build() {
    Row({ space: this.theme.scalar('spacing.s8') }) {
      Stack() {
        Toggle({ type: ToggleType.Switch, isOn: this.nativeValue }).opacity(0)
          .width(this.small() ? 28 : 40).height(this.small() ? 16 : 24)
          .responseRegion({ x: this.small() ? -10 : -4, y: this.small() ? -16 : -12, width: 48, height: 48 })
          .enabled(!this.isDisabled).accessibilityLevel('yes').accessibilityText(this.label)
          .onFocus((): void => { this.focused = true; this.updateColors(); }).onBlur((): void => { this.focused = false; this.updateColors(); })
          .onChange((next: boolean): void => { this.requestValue(next); })
        Stack({ alignContent: Alignment.TopStart }) {
          Rect().width('100%').height('100%').radius(999).fill(this.trackColor).stroke(this.trackLine).strokeWidth(1)
          Rect().width(this.thumbWidth).height(this.diameter()).radius(this.diameter() / 2).fill(this.thumbColor)
            .strokeWidth(0).borderRadius(999)
            .position({ x: (this.small() ? 2 : 3) + (this.small() ? 12 : 16) * this.thumbPosition, y: this.small() ? 2 : 3 })
            .shadow({ radius: 4, color: 'rgba(0,0,0,0.35)', offsetX: 0, offsetY: 1 })
          if (this.focused && !this.isDisabled) {
            Rect().width((this.small() ? 28 : 40) + 6).height((this.small() ? 16 : 24) + 6).radius(999)
              .position({ x: -3, y: -3 }).fill('transparent').stroke(elementRole(this.theme, SxxwComponentColorToken.switchFocusOutline)).strokeWidth(2)
          }
        }.width(this.small() ? 28 : 40).height(this.small() ? 16 : 24).opacity(this.isDisabled ? 0.5 : 1)
          .hitTestBehavior(HitTestMode.Transparent).accessibilityLevel('no-hide-descendants')
      }.width(48).height(48)
        .onMouse((event: MouseEvent): void => {
          const w: number = this.small() ? 28 : 40;
          const h: number = this.small() ? 16 : 24;
          const hover: boolean = !this.isDisabled && event.x >= (48 - w) / 2 && event.x <= (48 + w) / 2 && event.y >= (48 - h) / 2 && event.y <= (48 + h) / 2;
          if (hover !== this.hovered) { this.hovered = hover; this.updateColors(); }
        })
        .onHover((hover: boolean): void => { if (!hover && this.hovered) { this.hovered = false; this.updateColors(); } })
      Text(this.label).fontSize(this.theme.scalar('font.size.s14')).fontWeight(elementWeight(this.theme)).accessibilityLevel('no')
        .fontColor(elementColor(this.theme, SxxwColorToken.contentPrimary)).opacity(this.isDisabled ? 0.5 : 1)
        .onClick((): void => { if (!this.isDisabled) { this.onValueChange(!this.value); } })
    }.constraintSize({ minHeight: 48 })
      .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => { const visible: boolean = ratio > 0; this.visible = visible; if (!visible) { this.snap(); } })
  }
}

@Component
export struct SxxwSegmented {
  @Prop @Watch('updateItemPaints') theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('optionsChanged') options: SxxwElementOption[] = [];
  @Prop @Watch('selectionChanged') value: string = '';
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @Prop selectedLabel: string = 'Selected';
  @Prop label: string = '';
  @Prop controlSize: SxxwSegmentedSize = SxxwSegmentedSize.SM;
  @Prop variant: SxxwSegmentedVariant = SxxwSegmentedVariant.Brand;
  onSelect: (option: SxxwElementOption) => void = (_option: SxxwElementOption): void => {};
  onReselect: (option: SxxwElementOption) => void = (_option: SxxwElementOption): void => {};
  @State private indicator: SxxwMotionRect = new SxxwMotionRect();
  @State private hasIndicator: boolean = false;
  @State private hoveredId: string = '';
  @State private focusedId: string = '';
  @State private fills: Map<string, string> = new Map<string, string>();
  @State private focusLines: Map<string, string> = new Map<string, string>();
  @State private trackWidth: number = 0;
  @State private trackHeight: number = 0;
  private areas: Map<string, SxxwMotionRect> = new Map<string, SxxwMotionRect>();
  private target: SxxwMotionRect = new SxxwMotionRect();
  private motion: SxxwMotion | undefined = undefined;
  private itemMotion: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  aboutToAppear(): void { validateSxxwOptions(this.options); this.motion = new SxxwMotion(this.getUIContext()); this.itemMotion = new SxxwMotion(this.getUIContext()); this.snapItemPaints(); }
  aboutToDisappear(): void { this.motion?.dispose(); this.itemMotion?.dispose(); this.motion = undefined; this.itemMotion = undefined; this.areas.clear(); }
  private optionsChanged(): void {
    validateSxxwOptions(this.options);
    const ids: Set<string> = new Set<string>(); this.options.forEach((option: SxxwElementOption): void => { ids.add(option.id); });
    Array.from(this.areas.keys()).forEach((id: string): void => { if (!ids.has(id)) { this.areas.delete(id); } });
    this.selectionChanged(); this.updateItemPaints();
  }
  private snap(): void { this.motion?.stop(); this.indicator = this.target; this.snapItemPaints(); }
  private highlighted(option: SxxwElementOption): boolean { return !option.disabled && option.id !== this.value && option.id === this.hoveredId; }
  private itemFill(option: SxxwElementOption): string { return this.highlighted(option) ? elementRole(this.theme, SxxwComponentColorToken.segmentedHoverBackground) : 'transparent'; }
  private itemFocus(option: SxxwElementOption): string { return !option.disabled && option.id === this.focusedId ? elementRole(this.theme, SxxwComponentColorToken.segmentedFocusOutline) : 'transparent'; }
  private snapItemPaints(): void {
    this.itemMotion?.stop();
    const fills: Map<string, string> = new Map<string, string>(); const lines: Map<string, string> = new Map<string, string>();
    this.options.forEach((option: SxxwElementOption): void => { fills.set(option.id, this.itemFill(option)); lines.set(option.id, this.itemFocus(option)); });
    this.fills = fills; this.focusLines = lines;
  }
  private updateItemPaints(): void {
    if (this.itemMotion === undefined || this.reduceMotion || !this.visible) { this.snapItemPaints(); return; }
    const fromFills: Map<string, SxxwMotionColor> = new Map<string, SxxwMotionColor>();
    const toFills: Map<string, SxxwMotionColor> = new Map<string, SxxwMotionColor>();
    const fromLines: Map<string, SxxwMotionColor> = new Map<string, SxxwMotionColor>();
    const toLines: Map<string, SxxwMotionColor> = new Map<string, SxxwMotionColor>();
    this.options.forEach((option: SxxwElementOption): void => {
      fromFills.set(option.id, new SxxwMotionColor(this.fills.get(option.id) ?? this.itemFill(option))); toFills.set(option.id, new SxxwMotionColor(this.itemFill(option)));
      fromLines.set(option.id, new SxxwMotionColor(this.focusLines.get(option.id) ?? this.itemFocus(option))); toLines.set(option.id, new SxxwMotionColor(this.itemFocus(option)));
    });
    this.itemMotion.run(120, (p: number): void => {
      const fills: Map<string, string> = new Map<string, string>(); const lines: Map<string, string> = new Map<string, string>(); const t: number = motionStandard(p);
      this.options.forEach((option: SxxwElementOption): void => {
        const fromFill: SxxwMotionColor | undefined = fromFills.get(option.id); const toFill: SxxwMotionColor | undefined = toFills.get(option.id);
        const fromLine: SxxwMotionColor | undefined = fromLines.get(option.id); const toLine: SxxwMotionColor | undefined = toLines.get(option.id);
        if (fromFill !== undefined && toFill !== undefined) { fills.set(option.id, fromFill.towards(toFill, t)); }
        if (fromLine !== undefined && toLine !== undefined) { lines.set(option.id, fromLine.towards(toLine, t)); }
      }); this.fills = fills; this.focusLines = lines;
    });
  }
  private selectionChanged(): void {
    this.updateItemPaints();
    const area: SxxwMotionRect | undefined = this.areas.get(this.value);
    if (area === undefined || !this.options.some((option: SxxwElementOption): boolean => option.id === this.value)) {
      this.motion?.stop(); this.hasIndicator = false; return;
    }
    this.target = area;
    if (!this.hasIndicator || this.reduceMotion || !this.visible || this.motion === undefined) { this.hasIndicator = true; this.snap(); return; }
    if (this.indicator.same(area)) { return; }
    const from: SxxwMotionRect = this.indicator;
    this.motion.run(220, (p: number): void => { this.indicator = motionRect(from, area, motionSpring(p)); });
  }
  private recordArea(id: string, area: Area): void {
    const next: SxxwMotionRect = new SxxwMotionRect(Number.parseFloat(String(area.position.x)), Number.parseFloat(String(area.position.y)),
      Number.parseFloat(String(area.width)), Number.parseFloat(String(area.height)));
    const old: SxxwMotionRect | undefined = this.areas.get(id);
    if (old === undefined || !old.same(next)) { this.areas.set(id, next); if (id === this.value) { this.selectionChanged(); } }
  }
  private selectedFill(): SxxwComponentColorToken {
    return this.variant === SxxwSegmentedVariant.Brand ? SxxwComponentColorToken.segmentedBrandFill :
      this.variant === SxxwSegmentedVariant.Neutral ? SxxwComponentColorToken.segmentedNeutralFill : SxxwComponentColorToken.segmentedGhostFill;
  }
  private selectedForeground(): SxxwComponentColorToken {
    return this.variant === SxxwSegmentedVariant.Brand ? SxxwComponentColorToken.segmentedBrandForeground :
      this.variant === SxxwSegmentedVariant.Neutral ? SxxwComponentColorToken.segmentedNeutralForeground : SxxwComponentColorToken.segmentedGhostForeground;
  }
  build() {
    if (this.options.length > 0) {
      Column() {
        Stack({ alignContent: Alignment.TopStart }) {
          if (this.hasIndicator) {
            Rect().width(this.indicator.width).height(this.indicator.height).radius(6)
              .position({ x: this.indicator.x, y: this.indicator.y }).fill(elementRole(this.theme, this.selectedFill())).strokeWidth(0)
              .stroke(elementRole(this.theme, SxxwComponentColorToken.segmentedIndicatorOutline)).strokeWidth(this.variant === SxxwSegmentedVariant.Brand ? 0 : 1)
              .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
          }
          Row({ space: 0 }) {
            ForEach(this.options, (option: SxxwElementOption) => {
              Button({ type: ButtonType.Normal }) {
                SxxwMotionLabel({ text: option.label, color: elementRole(this.theme, option.disabled ? SxxwComponentColorToken.segmentedDisabled : this.highlighted(option) ?
                  (this.variant === SxxwSegmentedVariant.Ghost ? SxxwComponentColorToken.segmentedGhostHoverForeground : SxxwComponentColorToken.segmentedHoverForeground) :
                  option.id === this.value ? this.selectedForeground() : SxxwComponentColorToken.segmentedInactive),
                  fontSize: this.theme.scalar('font.size.s12'), fontWeight: elementWeight(this.theme, true), reduceMotion: this.reduceMotion,
                  horizontalPadding: this.controlSize === SxxwSegmentedSize.SM ? 8 : 0, verticalPadding: 0,
                  fullWidth: this.controlSize === SxxwSegmentedSize.MD,
                  minHeight: this.controlSize === SxxwSegmentedSize.SM ? 24 : this.variant === SxxwSegmentedVariant.Ghost ? 32 : 28 })
              }.constraintSize({ minWidth: 48 }).layoutWeight(this.controlSize === SxxwSegmentedSize.MD ? 1 : 0)
                .responseRegion({ x: 0, y: -10, width: '100%', height: 48 }).backgroundColor(this.fills.get(option.id) ?? this.itemFill(option)).borderRadius(6).padding(0)
                .outline({ width: 2, color: this.focusLines.get(option.id) ?? this.itemFocus(option), radius: 6 })
                .enabled(!option.disabled).accessibilityText(option.label)
                .accessibilityDescription(option.id === this.value ? this.selectedLabel : '')
                .onAreaChange((_old: Area, area: Area): void => { this.recordArea(option.id, area); })
                .onHover((hover: boolean): void => { this.hoveredId = hover && !option.disabled ? option.id : this.hoveredId === option.id ? '' : this.hoveredId; this.updateItemPaints(); })
                .onFocus((): void => { this.focusedId = option.id; this.updateItemPaints(); })
                .onBlur((): void => { if (this.focusedId === option.id) { this.focusedId = ''; this.updateItemPaints(); } })
                .onClick((): void => { if (!option.disabled) { if (option.id === this.value) { this.onReselect(option); } else { this.onSelect(option); } } })
            }, (option: SxxwElementOption): string => sxxwOptionRenderKey(option))
          }.padding(this.variant === SxxwSegmentedVariant.Ghost ? 0 : 2)
            .width(this.controlSize === SxxwSegmentedSize.MD ? '100%' : undefined)
          if (this.variant !== SxxwSegmentedVariant.Ghost && this.trackWidth > 0 && this.trackHeight > 0) {
            Rect().width(this.trackWidth).height(this.trackHeight).position({ x: 0, y: 0 })
              .radius(this.theme.appearance === SxxwAppearance.Dark ? 8 : 6).fill('transparent')
              .stroke(elementRole(this.theme, SxxwComponentColorToken.segmentedOutline)).strokeWidth(1)
              .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
          }
        }.backgroundColor(this.variant === SxxwSegmentedVariant.Ghost ? 'transparent' : elementRole(this.theme, SxxwComponentColorToken.segmentedTrack))
          .borderRadius(this.theme.appearance === SxxwAppearance.Dark && this.variant !== SxxwSegmentedVariant.Ghost ? 8 : 6)
          .accessibilityDescription(this.label).width(this.controlSize === SxxwSegmentedSize.MD ? '100%' : undefined)
          .onAreaChange((_old: Area, area: Area): void => {
            const width: number = Number.parseFloat(String(area.width)); const height: number = Number.parseFloat(String(area.height));
            if (width !== this.trackWidth) { this.trackWidth = width; } if (height !== this.trackHeight) { this.trackHeight = height; }
          })
      }.padding({ top: 10, bottom: 10 }).constraintSize({ minHeight: 48 })
        .width(this.controlSize === SxxwSegmentedSize.MD ? '100%' : undefined)
        .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => { const visible: boolean = ratio > 0; this.visible = visible; if (!visible) { this.snap(); } })
    }
  }
}
