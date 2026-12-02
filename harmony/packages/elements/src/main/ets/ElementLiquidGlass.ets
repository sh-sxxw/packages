import { PathShape, window } from '@kit.ArkUI';
import { SxxwAppearance, SxxwTheme } from '@sxxw/theme';
import { SxxwElementIcon, SxxwElementIconKind } from './ElementIcons';
import { SxxwMotion, motionAfterFrame } from './ElementMotion';
import { SxxwGlassPill, SxxwGlassSample, SxxwGlassSpring, glassAlignment, glassAlignmentAt, glassContentScale,
  glassIndexAt, glassInversePath, glassPill, glassPillPath, glassReleaseIndex, glassSelectedIndex, validateGlassTabs } from './ElementGlassMath';

/** Host-owned, localized destinations. None deliberately draws no icon. */
export class SxxwLiquidGlassTab {
  readonly id: string;
  readonly label: string;
  readonly iconKind: SxxwElementIconKind;
  readonly imageSource: ResourceStr | undefined;
  constructor(id: string, label: string, iconKind: SxxwElementIconKind = SxxwElementIconKind.None, imageSource: ResourceStr | undefined = undefined) {
    this.id = id; this.label = label; this.iconKind = iconKind; this.imageSource = imageSource;
  }
}

/** API12 compatibility material, not API26 immersive glass or a Flutter shader.
 * UIKit and ArkUI independently follow the same classic geometry/oscillators.
 * The host owns committed value; this element never builds pages or routes. */
@Component
export struct SxxwLiquidGlassTabBar {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('tabsChanged') tabs: SxxwLiquidGlassTab[] = [];
  @Prop @Watch('hostChanged') value: string = '';
  @Prop @Watch('motionChanged') reduceMotion: boolean = false;
  @Prop @Watch('activeChanged') isActive: boolean = true;
  @Prop @Watch('activeChanged') isDisabled: boolean = false;
  @Prop @Watch('directionChanged') rtl: boolean = false;
  @Prop reduceTransparency: boolean = false;
  @Prop selectedLabel: string = 'Selected';
  onSelect: (tab: SxxwLiquidGlassTab) => void = (_tab: SxxwLiquidGlassTab): void => {};
  @State private trackWidth: number = 0;
  @State private alignment: number = 0;
  @State private intensity: number = 0;
  @State private sway: number = 0;
  @State private positionVelocity: number = 0;
  private intensityVelocity: number = 0;
  private swayVelocity: number = 0;
  private positionSpring: SxxwGlassSpring | undefined = undefined;
  private intensitySpring: SxxwGlassSpring | undefined = undefined;
  private swaySpring: SxxwGlassSpring | undefined = undefined;
  private positionClock: SxxwMotion | undefined = undefined;
  private intensityClock: SxxwMotion | undefined = undefined;
  private swayClock: SxxwMotion | undefined = undefined;
  private hostWindow: window.Window | undefined = undefined;
  private windowListener: ((event: window.WindowEventType) => void) | undefined = undefined;
  private mounted: boolean = false;
  private visible: boolean = true;
  private showing: boolean = true;
  private down: boolean = false;
  private dragging: boolean = false;
  private pointer: number = -1;
  private startX: number = 0;
  private startY: number = 0;
  private previousX: number = 0;
  private previousTime: number = 0;
  private pointerVelocity: number = 0;
  private dragTarget: number = 0;
  private gestureGeneration: number = 0;
  private acceptedHostAlignment: number = 0;
  private hostUpdatePending: boolean = false;
  private hostResetPending: boolean = false;
  private hostUpdateEpoch: number = 0;

  aboutToAppear(): void {
    this.validate(); this.acceptedHostAlignment = this.resolveHostAlignment(); this.mounted = true;
    this.positionClock = new SxxwMotion(this.getUIContext(), false);
    this.intensityClock = new SxxwMotion(this.getUIContext(), false);
    this.swayClock = new SxxwMotion(this.getUIContext(), false);
    this.snap();
    try {
      const host: window.Window = window.findWindow(this.getUIContext().getWindowName());
      const listener: (event: window.WindowEventType) => void = (event: window.WindowEventType): void => {
        if (!this.mounted) { return; }
        if (event === window.WindowEventType.WINDOW_HIDDEN) { this.showing = false; this.cancel(); }
        else if (event === window.WindowEventType.WINDOW_SHOWN) { this.showing = true; this.snap(); }
      };
      this.hostWindow = host; this.windowListener = listener; this.showing = host.isWindowShowing(); host.on('windowEvent', listener);
    } catch (_error) { /* Preview: explicit isActive/visibility still govern lifetime. */ }
  }
  aboutToDisappear(): void {
    this.mounted = false; this.hostUpdateEpoch++; this.hostUpdatePending = false; this.hostResetPending = false; this.cancel();
    this.positionClock?.dispose(); this.intensityClock?.dispose(); this.swayClock?.dispose();
    this.positionClock = undefined; this.intensityClock = undefined; this.swayClock = undefined;
    if (this.hostWindow !== undefined && this.windowListener !== undefined) {
      try { this.hostWindow.off('windowEvent', this.windowListener); } catch (_error) {}
    }
    this.hostWindow = undefined; this.windowListener = undefined;
  }
  private validate(): void {
    validateGlassTabs(this.tabs.map((tab: SxxwLiquidGlassTab): string => tab.id), this.tabs.map((tab: SxxwLiquidGlassTab): string => tab.label), this.value);
  }
  private selectedIndex(): number { return glassSelectedIndex(this.tabs.map((tab: SxxwLiquidGlassTab): string => tab.id), this.value); }
  private resolveHostAlignment(): number { return glassAlignment(this.selectedIndex(), this.tabs.length, this.rtl); }
  private hostAlignment(): number { return this.acceptedHostAlignment; }
  private interactive(): boolean { return this.mounted && !this.hostUpdatePending && this.isActive && !this.isDisabled && this.visible && this.showing; }
  private animate(): boolean { return this.mounted && this.isActive && !this.isDisabled && this.visible && this.showing && !this.reduceMotion; }
  private tabsChanged(): void { this.queueHostUpdate(true); }
  private hostChanged(): void { this.queueHostUpdate(false); }
  private activeChanged(): void { if (!this.interactive()) { this.cancel(); } }
  private directionChanged(): void { this.queueHostUpdate(true); }
  private queueHostUpdate(reset: boolean): void {
    if (!this.mounted) { return; }
    this.hostResetPending = this.hostResetPending || reset;
    if (this.hostUpdatePending) { return; }
    this.hostUpdatePending = true;
    const epoch: number = ++this.hostUpdateEpoch;
    // ArkUI V1 resets @Prop fields separately. Validate the complete host
    // update after its render, rather than rejecting new tabs + the old value.
    // Until then, motion uses the last validated target and input is suspended.
    motionAfterFrame(this.getUIContext(), (): void => {
      if (!this.mounted || epoch !== this.hostUpdateEpoch) { return; }
      this.validate(); this.acceptedHostAlignment = this.resolveHostAlignment();
      const shouldReset: boolean = this.hostResetPending;
      this.hostUpdatePending = false; this.hostResetPending = false;
      if (shouldReset) { this.cancel(); }
      else { this.move(this.hostAlignment(), this.dragging); }
    });
  }
  private motionChanged(): void {
    if (this.reduceMotion) {
      this.positionClock?.stop(); this.intensityClock?.stop(); this.swayClock?.stop();
      this.positionSpring = undefined; this.intensitySpring = undefined; this.swaySpring = undefined;
      this.alignment = this.dragging ? this.dragTarget : this.hostAlignment(); this.positionVelocity = 0;
      this.intensity = 0; this.intensityVelocity = 0; this.sway = 0; this.swayVelocity = 0;
    } else { this.updateIntensity(); }
  }
  private snap(): void {
    this.positionClock?.stop(); this.intensityClock?.stop(); this.swayClock?.stop();
    this.positionSpring = undefined; this.intensitySpring = undefined; this.swaySpring = undefined;
    this.alignment = this.hostAlignment(); this.positionVelocity = 0;
    this.intensity = 0; this.intensityVelocity = 0; this.sway = 0; this.swayVelocity = 0;
  }
  private cancel(): void { this.gestureGeneration++; this.down = false; this.dragging = false; this.pointer = -1; this.snap(); }
  private move(target: number, active: boolean): void {
    if (!this.animate() || this.positionClock === undefined) {
      this.positionClock?.stop(); this.positionSpring = undefined; this.alignment = target; this.positionVelocity = 0; return;
    }
    const response: number = active ? 150 : 350, bounce: number = active ? 0.14 : 0.15;
    if (this.positionSpring !== undefined && this.positionSpring.to === target &&
      this.positionSpring.response === response && this.positionSpring.bounce === bounce) { return; }
    // Retarget from the last native progress frame, including its velocity.
    // Sampling a wall clock here would jump through time never presented by UI.
    const spring: SxxwGlassSpring = new SxxwGlassSpring(this.alignment, target, this.positionVelocity, response, bounce);
    this.positionSpring = spring;
    this.positionClock.run(spring.lifetime, (progress: number): void => {
      if (!this.mounted) { return; }
      const sample: SxxwGlassSample = spring.sample(progress * spring.lifetime);
      this.alignment = sample.value; this.positionVelocity = sample.velocity; this.updateIntensity();
    }, (): void => { if (this.positionSpring === spring) { this.positionSpring = undefined; } });
    this.updateIntensity();
  }
  private updateIntensity(): void {
    const target: number = this.animate() && (this.down || this.dragging || Math.abs(this.alignment - this.hostAlignment()) > 0.05) ? 1 : 0;
    if (!this.animate() || this.intensityClock === undefined) {
      this.intensityClock?.stop(); this.intensitySpring = undefined; this.intensity = 0; this.intensityVelocity = 0; return;
    }
    if (this.intensitySpring !== undefined && this.intensitySpring.to === target || this.intensitySpring === undefined && this.intensity === target) { return; }
    const spring: SxxwGlassSpring = new SxxwGlassSpring(this.intensity, target, this.intensityVelocity, 300, 0.15);
    this.intensitySpring = spring;
    this.intensityClock.run(spring.lifetime, (progress: number): void => {
      if (!this.mounted) { return; }
      const sample: SxxwGlassSample = spring.sample(progress * spring.lifetime); this.intensity = sample.value; this.intensityVelocity = sample.velocity;
    }, (): void => { if (this.intensitySpring === spring) { this.intensitySpring = undefined; } });
  }
  private moveSway(target: number): void {
    if (!this.animate() || this.swayClock === undefined) { this.swayClock?.stop(); this.swaySpring = undefined; this.sway = 0; this.swayVelocity = 0; return; }
    if (this.swaySpring !== undefined && this.swaySpring.to === target || this.swaySpring === undefined && this.sway === target) { return; }
    const spring: SxxwGlassSpring = new SxxwGlassSpring(this.sway, target, this.swayVelocity, 250, 0);
    this.swaySpring = spring;
    this.swayClock.run(spring.lifetime, (progress: number): void => {
      if (!this.mounted) { return; }
      const sample: SxxwGlassSample = spring.sample(progress * spring.lifetime); this.sway = sample.value; this.swayVelocity = sample.velocity;
    }, (): void => { if (this.swaySpring === spring) { this.swaySpring = undefined; } });
  }
  private request(index: number): void {
    if (!this.interactive() || index < 0 || index >= this.tabs.length) { return; }
    this.onSelect(this.tabs[index]);
    this.queueHostUpdate(false);
  }
  private begin(point: TouchObject, timestamp: number): void {
    if (!this.interactive() || this.down || point.y < 20 || point.y > 84 || !Number.isFinite(point.x) || !Number.isFinite(point.y)) { return; }
    this.gestureGeneration++; this.down = true; this.dragging = false; this.pointer = point.id;
    this.startX = point.x; this.startY = point.y; this.previousX = point.x; this.previousTime = timestamp; this.pointerVelocity = 0;
    this.move(glassAlignment(glassIndexAt(point.x, this.trackWidth, this.tabs.length, this.rtl), this.tabs.length, this.rtl), true);
    this.updateIntensity();
  }
  private drag(point: TouchObject, timestamp: number): void {
    if (!this.down || !Number.isFinite(point.x)) { return; }
    if (!this.dragging && Math.abs(point.y - this.startY) > 6 && Math.abs(point.y - this.startY) > Math.abs(point.x - this.startX)) { this.cancel(); return; }
    const delta: number = point.x - this.previousX, elapsed: number = (timestamp - this.previousTime) / 1e9;
    const velocity: number = Number.isFinite(elapsed) && elapsed > 0 ? delta / elapsed : 0;
    this.pointerVelocity = Number.isFinite(velocity) ? velocity : 0;
    this.previousX = point.x; this.previousTime = timestamp;
    if (!this.dragging && Math.abs(point.x - this.startX) >= 3) { this.dragging = true; }
    if (!this.dragging) { return; }
    this.dragTarget = glassAlignmentAt(point.x, this.trackWidth, this.tabs.length); this.move(this.dragTarget, true);
    this.moveSway(Math.abs(delta) > 4 ? Math.max(-0.75, Math.min(0.75, delta * 0.08)) : 0);
  }
  private end(timestamp: number, cancelled: boolean): void {
    if (!this.down) { return; }
    if (cancelled && !this.dragging) { this.cancel(); return; }
    const age: number = timestamp - this.previousTime;
    const velocity: number = cancelled || !Number.isFinite(age) || age < 0 || age > 100000000 ? 0 : this.pointerVelocity;
    const index: number = this.dragging ? glassReleaseIndex(this.dragTarget, velocity, this.trackWidth, this.tabs.length, this.rtl) : glassIndexAt(this.startX, this.trackWidth, this.tabs.length, this.rtl);
    this.down = false; this.dragging = false; this.pointer = -1;
    this.move(glassAlignment(index, this.tabs.length, this.rtl), false); this.moveSway(0);
    // One pointer sequence reports one host request. Press preview is immediate;
    // the host commit is resolved at tap-up/drag-release, including reselection.
    this.request(index); this.updateIntensity();
  }
  private touch(event: TouchEvent): void {
    // BaseEvent.timestamp is declared since API8 in ns. Some SDK device
    // metadata still warns for phone targets; do not assume a native payload.
    // Missing/nonfinite timestamps retain drag-to-nearest without a fling.
    const nativeTime: number = event.timestamp;
    const timestamp: number = Number.isFinite(nativeTime) && nativeTime >= 0 ? nativeTime : Number.NaN;
    const point: TouchObject | undefined = event.changedTouches.find((touch: TouchObject): boolean => this.pointer < 0 || touch.id === this.pointer);
    if (event.type === TouchType.Down && point !== undefined) { this.begin(point, timestamp); }
    else if (event.type === TouchType.Move && point !== undefined) { this.drag(point, timestamp); }
    else if (event.type === TouchType.Up && point !== undefined) { this.end(timestamp, false); }
    else if (event.type === TouchType.Cancel && (point !== undefined || event.changedTouches.length === 0)) { this.end(timestamp, true); }
  }
  private physicalTabs(): SxxwLiquidGlassTab[] { const tabs: SxxwLiquidGlassTab[] = this.tabs.slice(); return this.rtl ? tabs.reverse() : tabs; }
  private labelSize(): number { return this.theme.config.overrides.scalar('typography.labelSmall.size') ?? this.theme.config.overrides.scalar('font.size.s12') ?? 11; }
  private labelWeight(selected: boolean): number { return this.theme.config.overrides.scalar('typography.labelSmall.weight') ?? this.theme.config.overrides.scalar('font.weight.body') ?? (selected ? 600 : 500); }
  private foreground(selected: boolean): string { return this.theme.semanticColor(selected ? 'brand.normal' : 'content.primary').toRGBA(); }
  private pill(): SxxwGlassPill { return glassPill(this.trackWidth, this.tabs.length, this.alignment, this.intensity, this.positionVelocity, 0, this.animate()); }
  private currentTab(id: string): SxxwLiquidGlassTab {
    return this.tabs.find((tab: SxxwLiquidGlassTab): boolean => tab.id === id) ?? new SxxwLiquidGlassTab(id, '');
  }
  private currentImage(id: string): ResourceStr { return this.currentTab(id).imageSource ?? ''; }
  private pillClip(selected: boolean): PathShape {
    const scale: number = this.getUIContext().vp2px(1);
    return new PathShape({ commands: selected ? glassPillPath(this.pill(), scale) : glassInversePath(this.trackWidth, this.pill(), scale) });
  }
  private contentScale(tab: SxxwLiquidGlassTab, selected: boolean): number {
    return selected ? glassContentScale(this.alignment, this.tabs.findIndex((item: SxxwLiquidGlassTab): boolean => item.id === tab.id), this.tabs.length, this.intensity, this.rtl) : 1;
  }
  @Builder private tabContent(selected: boolean) {
    Row({ space: 0 }) {
      ForEach(this.physicalTabs(), (tab: SxxwLiquidGlassTab) => {
        Column({ space: 4 }) {
          if (this.currentTab(tab.id).imageSource !== undefined) {
            Image(this.currentImage(tab.id)).width(24).height(24).objectFit(ImageFit.Contain).fillColor(this.foreground(selected))
              .accessibilityLevel('no').hitTestBehavior(HitTestMode.None)
          } else if (this.currentTab(tab.id).iconKind !== SxxwElementIconKind.None) {
            SxxwElementIcon({ kind: this.currentTab(tab.id).iconKind, iconSize: 24, color: this.foreground(selected) })
              .hitTestBehavior(HitTestMode.None)
          }
          Text(this.currentTab(tab.id).label).fontSize(this.labelSize()).fontWeight(this.labelWeight(selected)).fontColor(this.foreground(selected))
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
            .accessibilityLevel('no').hitTestBehavior(HitTestMode.None)
        }.layoutWeight(1).height(56).justifyContent(FlexAlign.Center)
          .scale({ x: this.contentScale(tab, selected), y: this.contentScale(tab, selected) })
          .hitTestBehavior(HitTestMode.Transparent).accessibilityLevel('no-hide-descendants')
      }, (tab: SxxwLiquidGlassTab): string => tab.id)
    }.width('100%').height(64).padding(4).position({ x: 0, y: 20 }).direction(Direction.Ltr)
      .hitTestBehavior(HitTestMode.Transparent)
  }
  build() {
    Column() {
      Stack({ alignContent: Alignment.TopStart }) {
        Stack() {}.width('100%').height(64).position({ x: 0, y: 20 }).borderRadius(32).clip(true)
          .backgroundBlurStyle(this.reduceTransparency ? BlurStyle.NONE : BlurStyle.Thin, { colorMode: this.theme.appearance === SxxwAppearance.Dark ? ThemeColorMode.DARK : ThemeColorMode.LIGHT })
          .backgroundColor(this.theme.semanticColor('container.primary').withAlpha(this.reduceTransparency ? 1 : this.theme.appearance === SxxwAppearance.Dark ? 0.06 : 0.1).toRGBA())
          .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        Stack() {}.width('100%').height(104).backgroundColor(this.theme.semanticColor('content.primary').withAlpha(0.06).toRGBA())
          .clipShape(this.pillClip(true)).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        Shape() { Circle().width(84).height(84).strokeWidth(0) }
          .width(84).height(84).fill(this.theme.semanticColor('content.primary').withAlpha(0.04).toRGBA()).strokeWidth(0)
          .position({ x: this.pill().x + this.pill().width / 2 - 42, y: 10 }).blur(8)
          .opacity(Math.max(0, Math.min(1, this.intensity))).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        Stack({ alignContent: Alignment.TopStart }) { this.tabContent(false) }.width('100%').height(104)
          .clipShape(this.pillClip(false)).hitTestBehavior(HitTestMode.Transparent)
        Stack({ alignContent: Alignment.TopStart }) { this.tabContent(true) }.width('100%').height(104)
          .clipShape(this.pillClip(true)).hitTestBehavior(HitTestMode.Transparent)
        Row({ space: 0 }) {
          ForEach(this.physicalTabs(), (tab: SxxwLiquidGlassTab) => {
            Button({ type: ButtonType.Normal }) { Row() {}.width('100%').height(56) }
              .layoutWeight(1).height(56).padding(0).backgroundColor('transparent').borderRadius(12)
              .enabled(this.isActive && !this.isDisabled).accessibilityText(this.currentTab(tab.id).label)
              .accessibilityDescription(tab.id === this.value ? this.selectedLabel : '')
              .onClick((): void => { this.request(this.tabs.findIndex((item: SxxwLiquidGlassTab): boolean => item.id === tab.id)); })
              .hitTestBehavior(HitTestMode.None)
          }, (tab: SxxwLiquidGlassTab): string => tab.id)
        }.width('100%').height(64).padding(4).position({ x: 0, y: 20 }).direction(Direction.Ltr)
          .hitTestBehavior(HitTestMode.Transparent)
      }.width('100%').height(104).clip(false).translate({ x: this.sway })
        .onAreaChange((_old: Area, area: Area): void => { this.trackWidth = Math.max(0, Number.parseFloat(String(area.width))); })
        .onTouch((event: TouchEvent): void => { this.touch(event); })
        .gesture(PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 3 }).onActionStart((_event: GestureEvent): void => {}))
        .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => { this.visible = ratio > 0; if (!this.visible) { this.cancel(); } })
    }.width('100%').height(104).padding({ left: 20, right: 20 })
  }
}
