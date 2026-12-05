import { SxxwColorToken, SxxwTheme, SxxwTypography, SxxwTypographyRole } from '@sxxw/theme';
import { elementColor, elementWeight } from './ElementStyle';
import { SxxwMotion } from './ElementMotion';
import { motionLerp, motionStandard } from './ElementMotionMath';
import { sxxwProgressValue, sxxwCountBadgeText } from './ElementP1Models';

export enum SxxwProgressShape { Linear = 'linear', Circular = 'circular' }

@Component
export struct SxxwDeterminateProgress {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('changed') value: number | undefined = undefined;
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @Prop @Watch('snap') isActive: boolean = true;
  @Prop @Watch('snap') shape: SxxwProgressShape = SxxwProgressShape.Linear;
  @Prop label: string = '';
  @Prop diameter: number = 24;
  @State private presented: number = 0;
  @State private phase: number = 0;
  private motion: SxxwMotion | undefined = undefined;
  private indeterminate: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  aboutToAppear(): void { this.motion = new SxxwMotion(this.getUIContext()); this.indeterminate = new SxxwMotion(this.getUIContext()); this.snap(); }
  aboutToDisappear(): void { this.motion?.dispose(); this.indeterminate?.dispose(); this.motion = undefined; this.indeterminate = undefined; }
  private waiting(): void {
    this.indeterminate?.stop();
    if (this.value === undefined && !this.reduceMotion && this.visible && this.isActive) { this.indeterminate?.run(this.shape === SxxwProgressShape.Circular ? 1000 : 1400, (p: number): void => { this.phase = p; }, (): void => {}, -1); }
    else { this.phase = 0; }
  }
  private snap(): void { this.motion?.stop(); this.presented = sxxwProgressValue(this.value) ?? 0; this.waiting(); }
  private changed(): void {
    const next: number | undefined = sxxwProgressValue(this.value); this.waiting();
    if (next === undefined) { this.motion?.stop(); this.presented = 0; return; }
    if (this.motion === undefined || this.reduceMotion || !this.visible || !this.isActive) { this.presented = next; return; }
    const from: number = this.presented; this.motion.run(160, (p: number): void => { this.presented = motionLerp(from, next, motionStandard(p)); });
  }
  private semantics(): string { return this.value === undefined ? this.label : `${this.label} ${Math.round((sxxwProgressValue(this.value) ?? 0) * 100)}%`; }
  private segmentStart(): number { return this.reduceMotion || !this.visible || !this.isActive ? 0 : Math.max(0, this.phase * 1.3 - 0.3); }
  private segmentWidth(): number {
    if (this.reduceMotion || !this.visible || !this.isActive) { return 0.3; }
    const x: number = this.phase * 1.3 - 0.3;
    return Math.max(0, Math.min(1, x + 0.3) - Math.max(0, x));
  }
  private ringPath(fraction: number, start: number = -Math.PI / 2): string {
    const scale: number = this.getUIContext().vp2px(1), radius: number = Math.max(0, this.diameter / 2 - 2), center: number = this.diameter / 2;
    const count: number = Math.max(1, Math.ceil(fraction * 4)), delta: number = fraction * Math.PI * 2 / count;
    let angle: number = start;
    let path: string = `M${(center + radius * Math.cos(angle)) * scale} ${(center + radius * Math.sin(angle)) * scale}`;
    for (let index: number = 0; index < count; index++) {
      const end: number = angle + delta, tangent: number = 4 / 3 * Math.tan(delta / 4);
      path += ` C${(center + radius * (Math.cos(angle) - tangent * Math.sin(angle))) * scale} ${(center + radius * (Math.sin(angle) + tangent * Math.cos(angle))) * scale}` +
        ` ${(center + radius * (Math.cos(end) + tangent * Math.sin(end))) * scale} ${(center + radius * (Math.sin(end) - tangent * Math.cos(end))) * scale}` +
        ` ${(center + radius * Math.cos(end)) * scale} ${(center + radius * Math.sin(end)) * scale}`;
      angle = end;
    }
    return path;
  }
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.shape === SxxwProgressShape.Linear) {
        Stack({ alignContent: Alignment.TopStart }) {
          Rect().width('100%').height(4).radius(2).fill(elementColor(this.theme, SxxwColorToken.borderPrimary))
          if (this.value !== undefined) {
            Rect().width(`${this.presented * 100}%`).height(4).radius(2).fill(elementColor(this.theme, SxxwColorToken.brandDefault))
          } else {
            Rect().width(`${this.segmentWidth() * 100}%`).height(4).radius(2).fill(elementColor(this.theme, SxxwColorToken.brandDefault)).position({ x: `${this.segmentStart() * 100}%`, y: 0 })
          }
        }.width('100%').height(4).clip(true)
      } else {
        Stack({ alignContent: Alignment.TopStart }) {
          Path().commands(this.ringPath(1)).width(this.diameter).height(this.diameter).fill('transparent')
            .stroke(elementColor(this.theme, SxxwColorToken.borderPrimary)).strokeWidth(2.4)
          if (this.value === undefined || this.presented > 0) {
            Path().commands(this.ringPath(this.value === undefined ? 0.75 : this.presented, -Math.PI / 2 + (this.value === undefined ? this.phase * Math.PI * 2 : 0)))
              .width(this.diameter).height(this.diameter).fill('transparent')
              .stroke(elementColor(this.theme, SxxwColorToken.brandDefault)).strokeWidth(2.4).strokeLineCap(LineCapStyle.Round)
          }
        }.width(this.diameter).height(this.diameter)
      }
    }.width(this.shape === SxxwProgressShape.Linear ? '100%' : this.diameter).height(this.shape === SxxwProgressShape.Linear ? 4 : this.diameter)
      .accessibilityText(this.semantics()).accessibilityLevel('yes')
      .onVisibleAreaChange([0, 1], (_expanding: boolean, ratio: number): void => { this.visible = ratio > 0; this.snap(); })
  }
}

@Component
export struct SxxwCountBadge {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('validate') count: number = 0;
  @Prop @Watch('validate') cap: number = 99;
  @Prop showZero: boolean = false;
  @Prop label: string = '';
  aboutToAppear(): void { this.validate(); }
  private validate(): void { sxxwCountBadgeText(this.count, this.cap, this.showZero); }
  build() {
    if (sxxwCountBadgeText(this.count, this.cap, this.showZero).length > 0) {
      Text(sxxwCountBadgeText(this.count, this.cap, this.showZero)).fontSize(new SxxwTypography(this.theme, SxxwTypographyRole.LabelMedium).sizeFp).fontWeight(elementWeight(this.theme))
        .fontColor(elementColor(this.theme, SxxwColorToken.contentInverse)).backgroundColor(elementColor(this.theme, SxxwColorToken.brandDefault))
        .padding({ left: 4, right: 4, top: 1, bottom: 1 }).constraintSize({ minHeight: 18, minWidth: 18 }).borderRadius(999).textAlign(TextAlign.Center)
        .accessibilityText(this.label.length > 0 ? this.label : this.count.toString())
    }
  }
}

@Component
export struct SxxwDotBadge {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop visible: boolean = true;
  @Prop label: string = '';
  aboutToAppear(): void { if (this.label.trim().length === 0) { throw new Error('A dot badge requires an accessible name'); } }
  build() {
    if (this.visible) {
      Rect().radius(999).width(8).height(8).fill(elementColor(this.theme, SxxwColorToken.brandDefault)).accessibilityText(this.label).accessibilityLevel('yes')
    }
  }
}
