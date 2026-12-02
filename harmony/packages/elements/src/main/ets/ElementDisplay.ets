import { LengthMetrics } from '@kit.ArkUI';
import { SxxwAppearance, SxxwColorToken, SxxwComponentColorToken, SxxwTheme } from '@sxxw/theme';
import { SxxwStateKind, SxxwStatusTone } from './ElementModels';
import { SxxwElementStyle, elementWeight, elementColor, elementRole, elementToneColor, elementToneFill } from './ElementStyle';
import { SxxwButton } from './ElementActions';
import { SxxwMotion } from './ElementMotion';
import { motionLerp } from './ElementMotionMath';

@Component
export struct SxxwCard {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop style: SxxwElementStyle = new SxxwElementStyle();
  @Prop clipContent: boolean = false;
  @BuilderParam content: () => void = this.empty;
  @Builder private empty() { Column() {} }
  build() {
    Column() { this.content() }.alignItems(HorizontalAlign.Start).width('100%')
      .padding(this.style.padding ?? this.theme.scalar('spacing.base'))
      .backgroundColor(this.style.background ?? elementColor(this.theme, SxxwColorToken.backgroundCard))
      .borderRadius(this.style.radius ?? this.theme.scalar('radius.card'))
      .border({ width: this.style.outline === undefined ? 0 : 1, color: this.style.outline ?? 'transparent' })
      .clip(this.clipContent)
  }
}

@Component
export struct SxxwBadge {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop label: string = '';
  @Prop tone: SxxwStatusTone = SxxwStatusTone.Info;
  @Prop style: SxxwElementStyle = new SxxwElementStyle();
  build() {
    Text(this.label).fontSize(this.style.fontSize ?? this.theme.scalar('font.size.s12')).fontWeight(elementWeight(this.theme))
      .fontColor(this.style.foreground ?? elementToneColor(this.theme, this.tone))
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .backgroundColor(this.style.background ?? elementToneFill(this.theme, this.tone))
      .borderRadius(this.style.radius ?? this.theme.scalar('radius.badge'))
  }
}

@Component
export struct SxxwDivider {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop vertical: boolean = false;
  @Prop thickness: number = 1;
  @Prop length: number = 48;
  @Prop insetStart: number = 0;
  @Prop insetEnd: number = 0;
  build() {
    Divider().vertical(this.vertical).strokeWidth(this.thickness)
      .color(elementColor(this.theme, SxxwColorToken.borderPrimary))
      .width(this.vertical ? this.thickness : '100%').height(this.vertical ? this.length : this.thickness)
      .margin({ start: LengthMetrics.vp(this.insetStart), end: LengthMetrics.vp(this.insetEnd) }).accessibilityLevel('no')
  }
}

@Component
export struct SxxwProgress {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop label: string = 'Loading';
  @Prop diameter: number = 24;
  @Prop reduceMotion: boolean = false;
  build() {
    if (this.reduceMotion) {
      // enableLoading(false) hides the native indicator; use a visible static arc.
      Shape() {
        Circle().width(this.diameter).height(this.diameter).strokeWidth(2)
          .strokeDashArray([this.diameter * 2.4, this.diameter]).strokeLineCap(LineCapStyle.Round).rotate({ angle: -90 })
      }.width(this.diameter).height(this.diameter).fill('transparent')
        .stroke(elementColor(this.theme, SxxwColorToken.brandDefault)).accessibilityText(this.label)
    } else {
      LoadingProgress().color(elementColor(this.theme, SxxwColorToken.brandDefault))
        .width(this.diameter).height(this.diameter).accessibilityText(this.label)
    }
  }
}

@Component
export struct SxxwStateView {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop kind: SxxwStateKind = SxxwStateKind.Empty;
  @Prop title: string = '';
  @Prop message: string = '';
  @Prop actionLabel: string = '';
  @Prop reduceMotion: boolean = false;
  onAction: () => void = (): void => {};
  build() {
    Column({ space: this.theme.scalar('spacing.s12') }) {
      if (this.kind === SxxwStateKind.Loading) {
        SxxwProgress({ theme: this.theme, label: this.title, reduceMotion: this.reduceMotion })
      } else {
        Text(this.kind === SxxwStateKind.Error ? '!' : '◇').fontSize(32).accessibilityLevel('no')
          .fontColor(elementRole(this.theme, SxxwComponentColorToken.emptyForeground))
      }
      Text(this.title).fontSize(this.theme.scalar('font.size.s16')).fontWeight(elementWeight(this.theme, true))
        .fontColor(elementColor(this.theme, SxxwColorToken.contentPrimary)).textAlign(TextAlign.Center)
      if (this.message.length > 0) {
        Text(this.message).fontSize(this.theme.scalar('font.size.s14')).textAlign(TextAlign.Center)
          .fontColor(elementColor(this.theme, SxxwColorToken.contentSecondary))
      }
      if (this.actionLabel.length > 0) {
        SxxwButton({ theme: this.theme, reduceMotion: this.reduceMotion, label: this.actionLabel, onAction: this.onAction })
      }
    }.width('100%').padding(this.theme.scalar('spacing.base'))
  }
}

@Component
export struct SxxwEmpty {
  @Prop reduceMotion: boolean = false;
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop title: string = '';
  @Prop message: string = '';
  @Prop actionLabel: string = '';
  onAction: () => void = (): void => {};
  build() { SxxwStateView({ theme: this.theme, reduceMotion: this.reduceMotion, title: this.title, message: this.message, actionLabel: this.actionLabel, onAction: this.onAction }) }
}

/** A group-owned, read-only signal avoids V1 primitive snapshots across builders. */
export interface SxxwSkeletonClock {
  readonly phase: number;
  readonly active: boolean;
  subscribe(listener: () => void): () => void;
}
class SxxwSkeletonClockSource implements SxxwSkeletonClock {
  private currentPhase: number = 0;
  private running: boolean = false;
  private listeners: Set<() => void> = new Set<() => void>();
  get phase(): number { return this.currentPhase; }
  get active(): boolean { return this.running; }
  publish(phase: number, active: boolean): void {
    this.currentPhase = phase; this.running = active;
    Array.from(this.listeners).forEach((listener: () => void): void => { try { listener(); } catch (_error) {} });
  }
  subscribe(listener: () => void): () => void { this.listeners.add(listener); return (): void => { this.listeners.delete(listener); }; }
  clear(): void { this.listeners.clear(); }
}

/** One builder reference carries a stable clock without API20 optional @Consume. */
export interface SxxwSkeletonContent {
  clock?: SxxwSkeletonClock;
  phase: number;
  active: boolean;
  theme: SxxwTheme;
}

/** Standalone blocks own a clock; Group consumers forward its reactive reference fields. */
@Component
export struct SxxwSkeleton {
  clock: SxxwSkeletonClock | undefined = undefined;
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop blockWidth: number = 120;
  @Prop blockHeight: number = 16;
  @Prop radius: number = 4;
  @Prop phase: number = 0;
  @Prop @Watch('syncLocalClock') shimmering: boolean | undefined = undefined;
  @Prop @Watch('syncLocalClock') reduceMotion: boolean = false;
  @Prop @Watch('syncLocalClock') isActive: boolean = true;
  @State private localPhase: number = 0;
  @State private localActive: boolean = false;
  @State private sharedPhase: number = 0;
  @State private sharedActive: boolean = false;
  private localMotion: SxxwMotion | undefined = undefined;
  private unsubscribeClock: (() => void) | undefined = undefined;
  private mounted: boolean = false;
  @State private visible: boolean = true;
  aboutToAppear(): void {
    if (!Number.isFinite(this.blockWidth) || this.blockWidth <= 0 || !Number.isFinite(this.blockHeight) || this.blockHeight <= 0) {
      throw new Error('Skeleton dimensions must be positive and finite');
    }
    this.mounted = true;
    if (this.clock !== undefined) {
      this.readSharedClock(); this.unsubscribeClock = this.clock.subscribe((): void => { if (this.mounted) { this.readSharedClock(); } });
    }
    if (this.clock === undefined) { this.localMotion = new SxxwMotion(this.getUIContext()); }
    this.syncLocalClock();
  }
  aboutToDisappear(): void { this.mounted = false; this.unsubscribeClock?.(); this.unsubscribeClock = undefined; this.localMotion?.dispose(); this.localMotion = undefined; }
  private readSharedClock(): void { this.sharedPhase = this.clock?.phase ?? 0; this.sharedActive = this.clock?.active ?? false; }
  private renderedPhase(): number { return this.clock !== undefined ? this.sharedPhase : this.shimmering === undefined ? this.localPhase : this.phase; }
  private painting(): boolean { return this.clock !== undefined ? this.sharedActive : this.shimmering === true || this.localActive; }
  private syncLocalClock(): void {
    this.localMotion?.stop(); this.localPhase = 0;
    this.localActive = this.clock === undefined && this.shimmering === undefined && !this.reduceMotion && this.isActive && this.visible;
    if (this.localActive) { this.localMotion?.run(1400, (phase: number): void => { this.localPhase = phase; }, (): void => { this.syncLocalClock(); }); }
  }
  private shine(): string {
    return this.theme.color(SxxwColorToken.contentInverse)
      .withAlpha(this.theme.appearance === SxxwAppearance.Dark ? 0.07 : 0.7).toRGBA();
  }
  private transparentShine(): string { return this.theme.color(SxxwColorToken.contentInverse).withAlpha(0).toRGBA(); }
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Rect().width('100%').height('100%').fill(elementColor(this.theme, SxxwColorToken.backgroundControl)).strokeWidth(0)
      if (this.visible && !this.reduceMotion && this.isActive && this.painting()) {
        Rect().width(this.blockWidth).height(this.blockHeight)
          .fill('transparent').strokeWidth(0)
          .linearGradient({ angle: 90, colors: [[this.transparentShine(), 0], [this.shine(), 0.5], [this.transparentShine(), 1]] })
          .translate({ x: this.blockWidth * (2 * this.renderedPhase() - 1) })
      }
    }.width(this.blockWidth).height(this.blockHeight).borderRadius(this.radius).clip(true)
      .hitTestBehavior(HitTestMode.None).focusable(false).accessibilityLevel('no-hide-descendants')
      .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => { const visible: boolean = ratio > 0; if (this.visible !== visible) { this.visible = visible; this.syncLocalClock(); } })
  }
}

@Component
export struct SxxwSkeletonGroup {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('syncClock') isActive: boolean = true;
  @Prop @Watch('syncClock') reduceMotion: boolean = false;
  @BuilderParam content: ($$: SxxwSkeletonContent) => void = this.empty;
  @State private phase: number = 0;
  @State private painting: boolean = false;
  private motion: SxxwMotion | undefined = undefined;
  private clockSource: SxxwSkeletonClockSource = new SxxwSkeletonClockSource();
  private mounted: boolean = false;
  private visible: boolean = true;
  @Builder private empty(_values: SxxwSkeletonContent) { Column() {} }
  aboutToAppear(): void { this.mounted = true; this.motion = new SxxwMotion(this.getUIContext()); this.syncClock(); }
  aboutToDisappear(): void { this.mounted = false; this.motion?.dispose(); this.motion = undefined; this.clockSource.publish(0, false); this.clockSource.clear(); }
  private syncClock(): void {
    this.motion?.stop(); this.phase = 0;
    this.painting = this.mounted && this.visible && this.isActive && !this.reduceMotion;
    this.clockSource.publish(this.phase, this.painting);
    if (this.painting) { this.motion?.run(1400, (phase: number): void => { this.phase = phase; this.clockSource.publish(phase, this.painting); }, (): void => { this.syncClock(); }); }
  }
  build() {
    Column() { this.content({ clock: this.clockSource, phase: this.phase, active: this.painting, theme: this.theme }); }
      .enabled(false).hitTestBehavior(HitTestMode.None).focusable(false).accessibilityLevel('no-hide-descendants')
      .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => { const visible: boolean = ratio > 0; if (this.visible !== visible) { this.visible = visible; this.syncClock(); } })
  }
}

/** Retains content through both directions; interaction is isolated before drawing fades. */
@Component
export struct SxxwSkeletonView {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('loadingChanged') isLoading: boolean = false;
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @BuilderParam content: () => void = this.empty;
  @BuilderParam skeleton: ($$: SxxwSkeletonContent) => void = this.emptySkeleton;
  @State private contentOpacity: number = 1;
  @State private showSkeleton: boolean = false;
  private motion: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  @Builder private empty() { Column() {} }
  @Builder private emptySkeleton(_values: SxxwSkeletonContent) { Column() {} }
  aboutToAppear(): void { this.motion = new SxxwMotion(this.getUIContext()); this.snap(); }
  aboutToDisappear(): void { this.motion?.dispose(); this.motion = undefined; }
  private snap(): void {
    this.motion?.stop(); this.contentOpacity = this.isLoading ? 0 : 1; this.showSkeleton = this.isLoading;
  }
  private loadingChanged(): void {
    if (this.motion === undefined || this.reduceMotion || !this.visible) { this.snap(); return; }
    const from: number = this.contentOpacity;
    const target: number = this.isLoading ? 0 : 1;
    this.showSkeleton = true;
    this.motion.run(180, (p: number): void => { this.contentOpacity = motionLerp(from, target, p); }, (): void => { this.showSkeleton = this.isLoading; });
  }
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() { this.content() }.opacity(this.contentOpacity).enabled(!this.isLoading && this.contentOpacity >= 1)
        .hitTestBehavior(this.isLoading || this.contentOpacity < 1 ? HitTestMode.None : HitTestMode.Default)
        .accessibilityLevel(this.isLoading || this.contentOpacity < 1 ? 'no-hide-descendants' : 'auto')
      if (this.showSkeleton) {
        SxxwSkeletonGroup({ theme: this.theme, reduceMotion: this.reduceMotion,
          content: ($$: SxxwSkeletonContent): void => { this.skeleton($$); } }).opacity(1 - this.contentOpacity)
      }
    }.width('100%')
      .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => { const visible: boolean = ratio > 0; this.visible = visible; if (!visible) { this.snap(); } })
  }
}

@Component
export struct SxxwOverlay {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop isBlurred: boolean = false;
  onBackdrop: () => void = (): void => {};
  build() {
    Column() {}.width('100%').height('100%')
      .backgroundColor(elementColor(this.theme, SxxwColorToken.backgroundDialog)).backdropBlur(this.isBlurred ? 16 : 0)
      .onClick((): void => this.onBackdrop()).focusable(false).accessibilityLevel('no')
  }
}

@Component
export struct SxxwLayerStack {
  @BuilderParam content: () => void = this.empty;
  @BuilderParam layers: () => void = this.empty;
  @Builder private empty() { Column() {} }
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      this.content()
      this.layers()
    }
  }
}
