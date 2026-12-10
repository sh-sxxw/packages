import { PathShape, window } from '@kit.ArkUI';
import { SxxwAppearance, SxxwTheme } from '@sxxw/theme';
import { SxxwElementIcon, SxxwElementIconKind } from './ElementIcons';
import { SxxwMotion, motionAfterFrame } from './ElementMotion';
import { SXXW_GLASS_BAR_HEIGHT, SXXW_GLASS_EXTENT, SXXW_GLASS_PADDING, SXXW_GLASS_PILL_PAINT_HEIGHT, SxxwGlassDragSample, SxxwGlassPill,
  SxxwGlassSample, SxxwGlassSelectionCue, SxxwGlassSpring, glassAlignment, glassAlignmentAt, glassContentScale,
  glassIndexAt, glassInversePath, glassPill, glassPillPath, glassSelectedIndex, validateGlassTabs } from './ElementGlassMath';
import { motionBezier } from './ElementMotionMath';

/** Host-owned, localized destinations. None deliberately draws no icon. */
export class SxxwLiquidGlassTab {
  readonly id: string;
  readonly label: string;
  readonly iconKind: SxxwElementIconKind;
  readonly imageSource: ResourceStr | undefined;
  readonly selectedIconKind: SxxwElementIconKind;
  readonly selectedImageSource: ResourceStr | undefined;
  constructor(id: string, label: string, iconKind: SxxwElementIconKind = SxxwElementIconKind.None, imageSource: ResourceStr | undefined = undefined,
    selectedIconKind: SxxwElementIconKind = SxxwElementIconKind.None, selectedImageSource: ResourceStr | undefined = undefined) {
    this.id = id; this.label = label; this.iconKind = iconKind; this.imageSource = imageSource;
    this.selectedIconKind = selectedIconKind; this.selectedImageSource = selectedImageSource;
  }
  hasSelectedIcon(): boolean { return this.selectedImageSource !== undefined || this.selectedIconKind !== SxxwElementIconKind.None; }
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
  @State private icons: number[] = [];
  private intensityVelocity: number = 0;
  private swayVelocity: number = 0;
  private positionSpring: SxxwGlassSpring | undefined = undefined;
  private intensitySpring: SxxwGlassSpring | undefined = undefined;
  private swaySpring: SxxwGlassSpring | undefined = undefined;
  private positionClock: SxxwMotion | undefined = undefined;
  private intensityClock: SxxwMotion | undefined = undefined;
  private swayClock: SxxwMotion | undefined = undefined;
  private iconClock: SxxwMotion | undefined = undefined;
  private iconTarget: number = -1;
  private pendingCue: SxxwGlassSelectionCue | undefined = undefined;
  private queuedCue: SxxwGlassSelectionCue | undefined = undefined;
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
  private dragSample: SxxwGlassDragSample | undefined = undefined;
  private dragTarget: number = 0;
  private acceptedHostAlignment: number = 0;
  private acceptedHostIndex: number = 0;
  private hostUpdatePending: boolean = false;
  private hostResetPending: boolean = false;
  private hostUpdateEpoch: number = 0;

  aboutToAppear(): void {
    this.validate(); this.acceptedHostIndex = this.selectedIndex(); this.acceptedHostAlignment = this.resolveHostAlignment(); this.mounted = true;
    this.positionClock = new SxxwMotion(this.getUIContext(), false);
    this.intensityClock = new SxxwMotion(this.getUIContext(), false);
    this.swayClock = new SxxwMotion(this.getUIContext(), false);
    this.iconClock = new SxxwMotion(this.getUIContext(), false);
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
    this.positionClock?.dispose(); this.intensityClock?.dispose(); this.swayClock?.dispose(); this.iconClock?.dispose();
    this.positionClock = undefined; this.intensityClock = undefined; this.swayClock = undefined; this.iconClock = undefined;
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
  private hostChanged(): void { this.pendingCue = undefined; this.queueHostUpdate(false); }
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
      this.validate(); this.acceptedHostIndex = this.selectedIndex(); this.acceptedHostAlignment = this.resolveHostAlignment();
      const shouldReset: boolean = this.hostResetPending;
      this.hostUpdatePending = false; this.hostResetPending = false;
      if (shouldReset) { this.cancel(); }
      else { this.reconcileSelection(); }
    });
  }

  private reconcileSelection(): void {
    this.move(this.dragging ? this.dragTarget : this.hostAlignment(), this.dragging);
    this.transitionIcons(this.acceptedHostIndex);
  }
  private motionChanged(): void {
    if (this.reduceMotion) {
      this.positionClock?.stop(); this.intensityClock?.stop(); this.swayClock?.stop();
      this.positionSpring = undefined; this.intensitySpring = undefined; this.swaySpring = undefined;
      const cue: SxxwGlassSelectionCue | undefined = this.pendingCue;
      this.alignment = this.dragging ? this.dragTarget : cue?.alignment ?? this.hostAlignment(); this.positionVelocity = 0;
      this.snapIcons(cue?.index ?? this.acceptedHostIndex);
      this.intensity = 0; this.intensityVelocity = 0; this.sway = 0; this.swayVelocity = 0;
      this.queueCueDelivery();
    } else { this.updateIntensity(); }
  }
  private snap(): void {
    this.positionClock?.stop(); this.intensityClock?.stop(); this.swayClock?.stop();
    this.positionSpring = undefined; this.intensitySpring = undefined; this.swaySpring = undefined;
    this.alignment = this.hostAlignment(); this.positionVelocity = 0;
    this.intensity = 0; this.intensityVelocity = 0; this.sway = 0; this.swayVelocity = 0;
    this.snapIcons(this.acceptedHostIndex);
  }
  private cancel(): void {
    this.pendingCue = undefined; this.queuedCue = undefined;
    this.down = false; this.dragging = false; this.pointer = -1; this.dragSample = undefined;
    this.snap();
  }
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
      this.alignment = sample.value; this.positionVelocity = sample.velocity; this.updateIntensity(); this.checkCue();
    }, (): void => { if (this.positionSpring === spring) { this.positionSpring = undefined; } });
    this.updateIntensity();
  }
  private updateIntensity(): void {
    const selected: number = this.pendingCue?.alignment ?? this.hostAlignment();
    const target: number = this.animate() && (this.down || this.dragging || Math.abs(this.alignment - selected) > 0.05) ? 1 : 0;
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
  private iconValues(selected: number): number[] {
    return this.tabs.map((tab: SxxwLiquidGlassTab, index: number): number => index === selected && tab.hasSelectedIcon() ? 1 : 0);
  }
  private snapIcons(index: number): void {
    this.iconClock?.stop(); this.iconTarget = index; this.icons = this.iconValues(index);
  }
  private transitionIcons(index: number): void {
    if (this.iconTarget === index && this.animate()) { return; }
    const from: number[] = this.icons.slice();
    const to: number[] = this.iconValues(index);
    if (!this.animate() || this.iconClock === undefined || to.every((value: number, i: number): boolean => from[i] === value)) {
      this.snapIcons(index); return;
    }
    this.iconTarget = index;
    this.iconClock.run(220, (progress: number): void => {
      const eased: number = motionBezier(progress, 0.42, 0, 0.58, 1);
      this.icons = to.map((value: number, i: number): number => from[i] + eased * (value - from[i]));
      this.checkCue();
    });
  }
  private request(index: number): void {
    if (!this.interactive() || index < 0 || index >= this.tabs.length) { return; }
    if (index === this.acceptedHostIndex) {
      if (this.pendingCue !== undefined) { this.pendingCue = undefined; this.reconcileSelection(); }
      else { this.deliver(index); }
      return;
    }
    const target: number = glassAlignment(index, this.tabs.length, this.rtl);
    this.pendingCue = new SxxwGlassSelectionCue(index, target, this.iconValues(index), this.alignment, this.icons.slice());
    this.move(target, false);
    this.transitionIcons(index);
    this.checkCue();
  }
  private checkCue(): void {
    const cue: SxxwGlassSelectionCue | undefined = this.pendingCue;
    if (cue !== undefined && (!this.animate() || this.trackWidth <= 8 || cue.isVisible(this.alignment, this.icons, this.trackWidth))) {
      this.queueCueDelivery();
    }
  }
  private queueCueDelivery(): void {
    const cue: SxxwGlassSelectionCue | undefined = this.pendingCue;
    if (cue === undefined || this.queuedCue === cue) { return; }
    this.queuedCue = cue;
    // Let ArkUI present the capsule or icon movement before changing the host page.
    motionAfterFrame(this.getUIContext(), (): void => {
      if (this.queuedCue === cue) { this.queuedCue = undefined; }
      if (this.pendingCue !== cue || !this.interactive()) { return; }
      this.pendingCue = undefined;
      this.deliver(cue.index);
    });
  }
  private deliver(index: number): void {
    this.onSelect(this.tabs[index]);
    this.queueHostUpdate(false);
  }
  private begin(point: TouchObject, timestamp: number): void {
    if (!this.interactive() || this.down || point.y < SXXW_GLASS_PADDING || point.y > SXXW_GLASS_PADDING + SXXW_GLASS_BAR_HEIGHT ||
      !Number.isFinite(point.x) || !Number.isFinite(point.y)) { return; }
    this.down = true; this.dragging = false; this.pointer = point.id;
    this.startX = point.x; this.startY = point.y; this.dragSample = new SxxwGlassDragSample(point.x, timestamp);
    // An ordinary press changes pressure. Position changes only on drag or activation.
    this.updateIntensity();
  }
  private drag(point: TouchObject, timestamp: number): void {
    const sample: SxxwGlassDragSample | undefined = this.dragSample;
    if (!this.down || sample === undefined || !Number.isFinite(point.x)) { return; }
    if (!this.dragging && Math.abs(point.y - this.startY) > 6 && Math.abs(point.y - this.startY) > Math.abs(point.x - this.startX)) { this.cancel(); return; }
    const delta: number = sample.move(point.x, timestamp);
    if (!this.dragging && Math.abs(point.x - this.startX) >= 3) {
      this.dragging = true;
      if (this.pendingCue !== undefined) { this.pendingCue = undefined; this.transitionIcons(this.acceptedHostIndex); }
    }
    if (!this.dragging) { return; }
    this.dragTarget = glassAlignmentAt(point.x, this.trackWidth, this.tabs.length); this.move(this.dragTarget, true);
    this.moveSway(Math.abs(delta) > 4 ? Math.max(-0.75, Math.min(0.75, delta * 0.08)) : 0);
  }
  private end(point: TouchObject | undefined, timestamp: number, cancelled: boolean): void {
    const sample: SxxwGlassDragSample | undefined = this.dragSample;
    if (!this.down || sample === undefined) { return; }
    if (cancelled && !this.dragging) { this.cancel(); return; }
    const releaseX: number | undefined = !cancelled && point !== undefined && Number.isFinite(point.y) ? point.x : undefined;
    const index: number = this.dragging ? sample.release(releaseX, timestamp, this.dragTarget, this.trackWidth, this.tabs.length, this.rtl)
      : glassIndexAt(this.startX, this.trackWidth, this.tabs.length, this.rtl);
    this.down = false; this.dragging = false; this.pointer = -1; this.dragSample = undefined;
    this.moveSway(0);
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
    else if (event.type === TouchType.Up && (point !== undefined || event.changedTouches.length === 0)) { this.end(point, timestamp, false); }
    else if (event.type === TouchType.Cancel && (point !== undefined || event.changedTouches.length === 0)) { this.end(undefined, timestamp, true); }
  }
  private physicalTabs(): SxxwLiquidGlassTab[] { const tabs: SxxwLiquidGlassTab[] = this.tabs.slice(); return this.rtl ? tabs.reverse() : tabs; }
  private labelSize(): number { return this.theme.config.overrides.scalar('typography.labelSmall.size') ?? this.theme.config.overrides.scalar('font.size.s12') ?? 11; }
  private labelWeight(selected: boolean): number { return this.theme.config.overrides.scalar('typography.labelSmall.weight') ?? this.theme.config.overrides.scalar('font.weight.body') ?? (selected ? 600 : 500); }
  private foreground(selected: boolean): string { return this.theme.semanticColor(selected ? 'brand.normal' : 'content.primary').toRGBA(); }
  private pill(): SxxwGlassPill { return glassPill(this.trackWidth, this.tabs.length, this.alignment, this.intensity, this.positionVelocity, 0, this.animate()); }
  private currentTab(id: string): SxxwLiquidGlassTab {
    return this.tabs.find((tab: SxxwLiquidGlassTab): boolean => tab.id === id) ?? new SxxwLiquidGlassTab(id, '');
  }
  private image(id: string, alternate: boolean): ResourceStr | undefined {
    const tab: SxxwLiquidGlassTab = this.currentTab(id);
    return alternate ? tab.selectedImageSource : tab.imageSource;
  }
  private icon(id: string, alternate: boolean): SxxwElementIconKind {
    const tab: SxxwLiquidGlassTab = this.currentTab(id);
    return alternate ? tab.selectedIconKind : tab.iconKind;
  }
  private iconFraction(id: string): number {
    return this.icons[this.tabs.findIndex((tab: SxxwLiquidGlassTab): boolean => tab.id === id)] ?? 0;
  }
  private pillClip(selected: boolean): PathShape {
    const scale: number = this.getUIContext().vp2px(1);
    return new PathShape({ commands: selected ? glassPillPath(this.pill(), scale) : glassInversePath(this.trackWidth, this.pill(), scale) });
  }
  private contentScale(tab: SxxwLiquidGlassTab, selected: boolean): number {
    return selected ? glassContentScale(this.alignment, this.tabs.findIndex((item: SxxwLiquidGlassTab): boolean => item.id === tab.id), this.tabs.length, this.intensity, this.rtl) : 1;
  }
  @Builder private tabIcon(id: string, selected: boolean, alternate: boolean) {
    Stack() {
      if (this.image(id, alternate) !== undefined) {
        Image(this.image(id, alternate) ?? '').width(24).height(24).objectFit(ImageFit.Contain).fillColor(this.foreground(selected))
      } else if (this.icon(id, alternate) !== SxxwElementIconKind.None) {
        SxxwElementIcon({ kind: this.icon(id, alternate), iconSize: 24, color: this.foreground(selected) })
      }
    }.width(24).height(24).opacity(alternate ? this.iconFraction(id) : 1 - this.iconFraction(id))
      .accessibilityLevel('no-hide-descendants').hitTestBehavior(HitTestMode.None)
  }
  @Builder private tabContent(selected: boolean) {
    Row({ space: 0 }) {
      ForEach(this.physicalTabs(), (tab: SxxwLiquidGlassTab) => {
        Column({ space: 4 }) {
          if (this.image(tab.id, false) !== undefined || this.icon(tab.id, false) !== SxxwElementIconKind.None || this.currentTab(tab.id).hasSelectedIcon()) {
            Stack() {
              this.tabIcon(tab.id, selected, false)
              if (this.currentTab(tab.id).hasSelectedIcon()) { this.tabIcon(tab.id, selected, true) }
            }.width(24).height(24).hitTestBehavior(HitTestMode.None)
          }
          Text(this.currentTab(tab.id).label).fontSize(this.labelSize()).fontWeight(this.labelWeight(selected)).fontColor(this.foreground(selected))
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
            .accessibilityLevel('no').hitTestBehavior(HitTestMode.None)
        }.layoutWeight(1).height(56).justifyContent(FlexAlign.Center)
          .scale({ x: this.contentScale(tab, selected), y: this.contentScale(tab, selected) })
          .hitTestBehavior(HitTestMode.Transparent).accessibilityLevel('no-hide-descendants')
      }, (tab: SxxwLiquidGlassTab): string => tab.id)
    }.width('100%').height(SXXW_GLASS_BAR_HEIGHT).padding(4).position({ x: 0, y: SXXW_GLASS_PADDING }).direction(Direction.Ltr)
      .hitTestBehavior(HitTestMode.Transparent)
  }
  build() {
    Column() {
      Stack({ alignContent: Alignment.TopStart }) {
        Stack() {}.width('100%').height(SXXW_GLASS_BAR_HEIGHT).position({ x: 0, y: SXXW_GLASS_PADDING }).borderRadius(32).clip(true)
          .backgroundBlurStyle(this.reduceTransparency ? BlurStyle.NONE : BlurStyle.Thin, { colorMode: this.theme.appearance === SxxwAppearance.Dark ? ThemeColorMode.DARK : ThemeColorMode.LIGHT })
          .backgroundColor(this.theme.semanticColor('container.primary').withAlpha(this.reduceTransparency ? 1 : this.theme.appearance === SxxwAppearance.Dark ? 0.06 : 0.1).toRGBA())
          .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        Stack() {}.width('100%').height(SXXW_GLASS_PILL_PAINT_HEIGHT).position({ x: 0, y: 0 })
          .backgroundColor(this.theme.semanticColor('content.primary').withAlpha(0.06).toRGBA())
          .clipShape(this.pillClip(true)).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        Shape() { Circle().width(84).height(84).strokeWidth(0) }
          .width(84).height(84).fill(this.theme.semanticColor('content.primary').withAlpha(0.04).toRGBA()).strokeWidth(0)
          .position({ x: this.pill().x + this.pill().width / 2 - 42, y: 10 }).blur(8)
          .opacity(Math.max(0, Math.min(1, this.intensity))).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        Stack({ alignContent: Alignment.TopStart }) { this.tabContent(false) }.width('100%').height(SXXW_GLASS_EXTENT)
          .clipShape(this.pillClip(false)).hitTestBehavior(HitTestMode.Transparent)
        Stack({ alignContent: Alignment.TopStart }) { this.tabContent(true) }.width('100%').height(SXXW_GLASS_EXTENT)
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
        }.width('100%').height(SXXW_GLASS_BAR_HEIGHT).padding(4).position({ x: 0, y: SXXW_GLASS_PADDING }).direction(Direction.Ltr)
          .hitTestBehavior(HitTestMode.Transparent)
      }.width('100%').height(SXXW_GLASS_EXTENT).clip(false).translate({ x: this.sway })
        .onAreaChange((_old: Area, area: Area): void => {
          this.trackWidth = Math.max(0, Number.parseFloat(String(area.width))); this.checkCue();
        })
        .onTouch((event: TouchEvent): void => { this.touch(event); })
        .gesture(PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 3 }).onActionStart((_event: GestureEvent): void => {}))
        .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => { this.visible = ratio > 0; if (!this.visible) { this.cancel(); } })
    }.width('100%').height(SXXW_GLASS_EXTENT).padding({ left: SXXW_GLASS_PADDING, right: SXXW_GLASS_PADDING })
  }
}
