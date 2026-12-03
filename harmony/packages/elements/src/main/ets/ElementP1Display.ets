import { SxxwColorToken, SxxwTheme } from '@sxxw/theme';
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
  @Prop shape: SxxwProgressShape = SxxwProgressShape.Linear;
  @Prop label: string = '';
  @Prop diameter: number = 32;
  @State private presented: number = 0;
  @State private phase: number = 0;
  private motion: SxxwMotion | undefined = undefined;
  private indeterminate: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  aboutToAppear(): void { this.motion = new SxxwMotion(this.getUIContext()); this.indeterminate = new SxxwMotion(this.getUIContext()); this.snap(); }
  aboutToDisappear(): void { this.motion?.dispose(); this.indeterminate?.dispose(); this.motion = undefined; this.indeterminate = undefined; }
  private waiting(): void {
    this.indeterminate?.stop();
    if (this.value === undefined && !this.reduceMotion && this.visible) { this.indeterminate?.run(1400, (p: number): void => { this.phase = p; }, (): void => {}, -1); }
    else { this.phase = 0; }
  }
  private snap(): void { this.motion?.stop(); this.presented = sxxwProgressValue(this.value) ?? 0; this.waiting(); }
  private changed(): void {
    const next: number | undefined = sxxwProgressValue(this.value); this.waiting();
    if (next === undefined) { this.motion?.stop(); this.presented = 0; return; }
    if (this.motion === undefined || this.reduceMotion || !this.visible) { this.presented = next; return; }
    const from: number = this.presented; this.motion.run(160, (p: number): void => { this.presented = motionLerp(from, next, motionStandard(p)); });
  }
  private semantics(): string { return this.value === undefined ? this.label : `${this.label} ${Math.round((sxxwProgressValue(this.value) ?? 0) * 100)}%`; }
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.shape === SxxwProgressShape.Linear) {
        Stack({ alignContent: Alignment.TopStart }) {
          Rect().width('100%').height(4).radius(2).fill(elementColor(this.theme, SxxwColorToken.borderSecondary))
          if (this.value !== undefined) {
            Rect().width(`${this.presented * 100}%`).height(4).radius(2).fill(elementColor(this.theme, SxxwColorToken.brandDefault))
          } else {
            Rect().width('30%').height(4).radius(2).fill(elementColor(this.theme, SxxwColorToken.brandDefault)).position({ x: `${this.phase * 70}%`, y: 0 })
          }
        }.width('100%').height(4).clip(true)
      } else {
        if (this.value === undefined) {
          Rect().radius(999).width(this.diameter).height(this.diameter).fill('transparent').stroke(elementColor(this.theme, SxxwColorToken.brandDefault))
            .strokeWidth(2).strokeDashArray([this.diameter * Math.PI * 0.72, this.diameter * Math.PI * 0.28]).rotate({ angle: this.phase * 360 })
        } else {
          Progress({ value: this.presented * 100, total: 100, type: ProgressType.Ring }).width(this.diameter).height(this.diameter)
            .color(elementColor(this.theme, SxxwColorToken.brandDefault)).backgroundColor(elementColor(this.theme, SxxwColorToken.borderSecondary)).style({ strokeWidth: 2, enableSmoothEffect: false })
        }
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
      Text(sxxwCountBadgeText(this.count, this.cap, this.showZero)).fontSize(11).fontWeight(elementWeight(this.theme, true))
        .fontColor(elementColor(this.theme, SxxwColorToken.contentInverse)).backgroundColor(elementColor(this.theme, SxxwColorToken.brandDefault))
        .padding({ left: 5, right: 5, top: 2, bottom: 2 }).constraintSize({ minHeight: 18, minWidth: 18 }).borderRadius(999).textAlign(TextAlign.Center)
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
      Rect().radius(999).width(6).height(6).fill(elementColor(this.theme, SxxwColorToken.brandDefault)).accessibilityText(this.label).accessibilityLevel('yes')
    }
  }
}
