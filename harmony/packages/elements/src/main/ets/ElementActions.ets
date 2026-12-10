import { UIContext, window } from '@kit.ArkUI';
import { SxxwColorToken, SxxwTheme } from '@sxxw/theme';
import { SxxwElementIcon, SxxwElementIconKind } from './ElementIcons';
import { SxxwButtonVariant, SxxwElementSize } from './ElementModels';
import { SxxwElementStyle, elementButtonBackground, elementButtonForeground, elementButtonFont, elementButtonPadding, elementButtonRadius, elementButtonWeight, elementColor } from './ElementStyle';
import { SxxwMotion, SxxwMotionColor } from './ElementMotion';
import { motionLerp } from './ElementMotionMath';

// Popup visibility payload predates the API18 named SDK interface (onStateChange is API8).
interface SxxwTooltipVisibility { isVisible: boolean; }

/** Observes only this UIContext's window; another window cannot mute this control. */
class SxxwActionWindowObserver {
  private host: window.Window | undefined = undefined;
  private changed: ((showing: boolean) => void) | undefined;
  private listener: (event: window.WindowEventType) => void = (event: window.WindowEventType): void => {
    if (event === window.WindowEventType.WINDOW_SHOWN) { this.changed?.(true); }
    else if (event === window.WindowEventType.WINDOW_HIDDEN) { this.changed?.(false); }
  };
  constructor(changed: (showing: boolean) => void) { this.changed = changed; }
  bind(context: UIContext): void {
    if (this.host !== undefined) { return; }
    const name: string | undefined = context.getWindowName();
    if (name === undefined) { return; }
    let showing: boolean = true;
    try {
      const host: window.Window = window.findWindow(name);
      showing = host.isWindowShowing();
      host.on('windowEvent', this.listener); this.host = host;
    } catch (_error) { return; }
    this.changed?.(showing);
  }
  dispose(): void {
    const host: window.Window | undefined = this.host; this.host = undefined;
    if (host !== undefined) { try { host.off('windowEvent', this.listener); } catch (_error) {} }
    this.changed = undefined;
  }
}

class SxxwButtonPaint {
  readonly background: string;
  readonly foreground: string;
  readonly outline: string;
  readonly radius: number;
  readonly borderWidth: number;
  readonly fontSize: number;
  readonly fontWeight: number;
  constructor(background: string = 'transparent', foreground: string = 'transparent', outline: string = 'transparent',
    radius: number = 0, borderWidth: number = 0, fontSize: number = 14, fontWeight: number = 400) {
    this.background = background; this.foreground = foreground; this.outline = outline; this.radius = radius;
    this.borderWidth = borderWidth; this.fontSize = fontSize; this.fontWeight = fontWeight;
  }
  same(other: SxxwButtonPaint): boolean {
    return this.background === other.background && this.foreground === other.foreground && this.outline === other.outline &&
      this.radius === other.radius && this.borderWidth === other.borderWidth && this.fontSize === other.fontSize && this.fontWeight === other.fontWeight;
  }
}

@Component
export struct SxxwButton {
  @Prop @Watch('updateVisuals') theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('validateLabel') label: string = '';
  @Prop leading: string = '';
  @Prop leadingIcon: SxxwElementIconKind = SxxwElementIconKind.None;
  @Prop imageSource: ResourceStr | undefined = undefined;
  @Prop @Watch('updateVisuals') variant: SxxwButtonVariant = SxxwButtonVariant.Filled;
  @Prop @Watch('updateVisuals') controlSize: SxxwElementSize | undefined = undefined;
  @Prop @Watch('updateVisuals') isDisabled: boolean = false;
  @Prop @Watch('updateVisuals') isLoading: boolean = false;
  @Prop @Watch('updateVisuals') style: SxxwElementStyle = new SxxwElementStyle();
  @Prop @Watch('snapVisuals') reduceMotion: boolean = false;
  @Prop @Watch('updateVisuals') isActive: boolean = true;
  onAction: () => void = (): void => {};
  @State private hovered: boolean = false;
  @State private focused: boolean = false;
  @State private pressed: boolean = false;
  @State private paint: SxxwButtonPaint = new SxxwButtonPaint();
  private target: SxxwButtonPaint = new SxxwButtonPaint();
  private motion: SxxwMotion | undefined = undefined;
  private windowObserver: SxxwActionWindowObserver | undefined = undefined;
  @State private showing: boolean = true;
  @State private visible: boolean = true;
  aboutToAppear(): void {
    this.validateLabel(); this.motion = new SxxwMotion(this.getUIContext(), false); this.snapVisuals();
    this.windowObserver = new SxxwActionWindowObserver((showing: boolean): void => {
      this.showing = showing;
      if (!showing) { this.pressed = false; }
      this.snapVisuals();
    });
    this.windowObserver.bind(this.getUIContext());
  }
  aboutToDisappear(): void {
    this.windowObserver?.dispose(); this.windowObserver = undefined; this.motion?.dispose(); this.motion = undefined;
  }
  private validateLabel(): void { if (this.label.length === 0) { throw new Error('Button requires an accessible label'); } }
  private iconSize(): number { return this.controlSize === undefined ? this.theme.scalar('control.iconSize') : this.controlSize <= 32 ? 12 : this.controlSize === 36 ? 14 : this.controlSize === 40 ? 16 : 20; }
  private targetPaint(): SxxwButtonPaint {
    const highlighted: boolean = this.isActive && (this.hovered || this.pressed);
    return new SxxwButtonPaint(this.style.background ?? elementButtonBackground(this.theme, this.variant, this.isDisabled, this.isLoading, highlighted),
      this.style.foreground ?? elementButtonForeground(this.theme, this.variant, this.isDisabled, this.isLoading),
      this.style.outline ?? elementColor(this.theme, this.focused ? SxxwColorToken.brandDefault : SxxwColorToken.borderPrimary),
      this.style.radius ?? elementButtonRadius(this.theme, this.controlSize), this.focused ? 2 : this.variant === SxxwButtonVariant.Outlined ? 1 : 0,
      this.style.fontSize ?? elementButtonFont(this.theme, this.controlSize), elementButtonWeight(this.theme, this.controlSize));
  }
  private snapVisuals(): void { this.motion?.stop(); this.target = this.targetPaint(); this.paint = this.target; }
  private updateVisuals(): void {
    if (this.isDisabled || this.isLoading || !this.isActive) { this.pressed = false; }
    const next: SxxwButtonPaint = this.targetPaint();
    if (this.motion === undefined || this.reduceMotion || !this.isActive || !this.showing || !this.visible) { this.snapVisuals(); return; }
    if (this.target.same(next)) { return; }
    const from: SxxwButtonPaint = this.paint; this.target = next;
    const background: SxxwMotionColor = new SxxwMotionColor(from.background);
    const foreground: SxxwMotionColor = new SxxwMotionColor(from.foreground);
    const outline: SxxwMotionColor = new SxxwMotionColor(from.outline);
    const nextBackground: SxxwMotionColor = new SxxwMotionColor(next.background);
    const nextForeground: SxxwMotionColor = new SxxwMotionColor(next.foreground);
    const nextOutline: SxxwMotionColor = new SxxwMotionColor(next.outline);
    this.motion.run(200, (p: number): void => {
      this.paint = p >= 1 ? next : new SxxwButtonPaint(background.towards(nextBackground, p), foreground.towards(nextForeground, p),
        outline.towards(nextOutline, p), motionLerp(from.radius, next.radius, p), motionLerp(from.borderWidth, next.borderWidth, p),
        motionLerp(from.fontSize, next.fontSize, p), Math.round(motionLerp(from.fontWeight, next.fontWeight, p) / 100) * 100);
    });
  }
  build() {
    Button({ type: ButtonType.Normal }) {
      Stack() {
        Row({ space: this.theme.scalar('spacing.s8') }) {
          if (this.imageSource !== undefined) {
            Image(this.imageSource).width(this.iconSize()).height(this.iconSize()).objectFit(ImageFit.Contain).accessibilityLevel('no')
          } else if (this.leadingIcon !== SxxwElementIconKind.None) {
            SxxwElementIcon({ kind: this.leadingIcon, color: this.paint.foreground, iconSize: this.iconSize() })
          } else if (this.leading.length > 0) { Text(this.leading).fontSize(this.iconSize()).fontColor(this.paint.foreground).accessibilityLevel('no') }
          Text(this.label).fontColor(this.paint.foreground).fontSize(this.paint.fontSize)
            .fontWeight(this.paint.fontWeight).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).flexShrink(1).textAlign(TextAlign.Center)
        }.opacity(this.isLoading ? 0 : 1)
        if (this.isLoading) {
          if (this.reduceMotion || !this.isActive || !this.visible || !this.showing) {
            Shape() { Circle().width(12).height(12).strokeWidth(2).strokeDashArray([24, 14]).rotate({ angle: -90 }) }
              .width(16).height(16).fill('transparent').stroke(this.paint.foreground)
              .accessibilityLevel('no').hitTestBehavior(HitTestMode.None)
          } else {
            LoadingProgress().width(16).height(16).color(this.paint.foreground).accessibilityLevel('no')
          }
        }
      }
      .padding({ left: this.style.padding ?? elementButtonPadding(this.theme, this.controlSize), right: this.style.padding ?? elementButtonPadding(this.theme, this.controlSize) })
      .constraintSize({ minHeight: this.controlSize ?? this.theme.scalar('control.height'), minWidth: 48 })
      .backgroundColor(this.paint.background).borderRadius(this.paint.radius)
      .border({ width: this.paint.borderWidth, color: this.paint.outline })
      .opacity(this.style.background !== undefined && this.pressed ? 0.8 : 1)
    }
    .stateEffect(false)
    .fontColor(this.paint.foreground)
    .backgroundColor('transparent').padding(0).constraintSize({ minHeight: 48, minWidth: 48 })
    .enabled(!this.isDisabled && !this.isLoading)
    .accessibilityText(this.label).accessibilityDescription(this.isLoading ? 'loading' : '')
    .onHover((hover: boolean): void => { this.hovered = hover; this.updateVisuals(); })
    .onFocus((): void => { this.focused = true; this.updateVisuals(); }).onBlur((): void => { this.focused = false; this.updateVisuals(); })
    .onTouch((event: TouchEvent): void => {
      if (event.type === TouchType.Move) { return; }
      this.pressed = event.type === TouchType.Down;
      this.updateVisuals();
    })
    .onClick((): void => { if (!this.isDisabled && !this.isLoading) { this.onAction(); } })
    .onAppear((): void => { this.windowObserver?.bind(this.getUIContext()); })
    .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => {
      this.visible = ratio > 0;
      if (!this.visible) { this.pressed = false; this.snapVisuals(); }
    })
  }
}

@Component
export struct SxxwIconButton {
  @Prop @Watch('updateVisuals') theme: SxxwTheme = new SxxwTheme();
  @Prop glyph: string = '';
  @Prop imageSource: ResourceStr | undefined = undefined;
  @Prop iconSize: number | undefined = undefined;
  @Prop visualWidth: number = 48;
  @Prop visualHeight: number = 48;
  @Prop @Watch('updateVisuals') foreground: string | undefined = undefined;
  /** A host that already interpolates this color can bypass the second tween. */
  @Prop @Watch('snapVisuals') animateForeground: boolean = true;
  /** Optional state-color/radius duration; generic IconButton keeps its original 200ms. */
  @Prop transitionDuration: number = 200;
  @Prop icon: SxxwElementIconKind = SxxwElementIconKind.Glyph;
  @Prop @Watch('validateLabel') label: string = '';
  @Prop tooltip: string = '';
  @Prop preserveInputFocus: boolean = false;
  @Prop @Watch('updateVisuals') isDisabled: boolean = false;
  @Prop @Watch('snapVisuals') reduceMotion: boolean = false;
  @Prop @Watch('snapVisuals') isActive: boolean = true;
  onAction: () => void = (): void => {};
  @State private showTip: boolean = false;
  @State private presentedForeground: string = 'transparent';
  @State private presentedRadius: number = 0;
  private targetForeground: string = 'transparent';
  private targetRadius: number = 0;
  private colorMotion: SxxwMotion | undefined = undefined;
  private shapeMotion: SxxwMotion | undefined = undefined;
  private windowObserver: SxxwActionWindowObserver | undefined = undefined;
  private visible: boolean = true;
  private showing: boolean = true;
  aboutToAppear(): void {
    this.validateLabel(); this.colorMotion = new SxxwMotion(this.getUIContext(), false); this.shapeMotion = new SxxwMotion(this.getUIContext(), false); this.snapVisuals();
    this.windowObserver = new SxxwActionWindowObserver((showing: boolean): void => { this.showing = showing; this.snapVisuals(); });
    this.windowObserver.bind(this.getUIContext());
  }
  aboutToDisappear(): void {
    this.windowObserver?.dispose(); this.windowObserver = undefined;
    this.colorMotion?.dispose(); this.shapeMotion?.dispose(); this.colorMotion = undefined; this.shapeMotion = undefined;
  }
  private validateLabel(): void { if (this.label.length === 0) { throw new Error('IconButton requires an accessible label'); } }
  private foregroundValue(): string { return this.foreground ?? elementColor(this.theme, this.isDisabled ? SxxwColorToken.contentDisabled : SxxwColorToken.contentPrimary); }
  private resolvedIconSize(): number { return this.iconSize ?? this.theme.scalar('control.iconSize'); }
  private snapVisuals(): void {
    this.colorMotion?.stop(); this.shapeMotion?.stop(); this.targetForeground = this.foregroundValue(); this.presentedForeground = this.targetForeground;
    this.targetRadius = this.theme.scalar('radius.iconButton'); this.presentedRadius = this.targetRadius;
  }
  private updateVisuals(): void {
    if (this.colorMotion === undefined || this.shapeMotion === undefined || this.reduceMotion || !this.isActive || !this.showing || !this.visible) { this.snapVisuals(); return; }
    const next: string = this.foregroundValue();
    if (!this.animateForeground) { this.colorMotion.stop(); this.targetForeground = next; this.presentedForeground = next; }
    else if (next !== this.targetForeground) {
      const from: SxxwMotionColor = new SxxwMotionColor(this.presentedForeground);
      const to: SxxwMotionColor = new SxxwMotionColor(next); this.targetForeground = next;
      this.colorMotion.run(this.transitionDuration, (p: number): void => { this.presentedForeground = p >= 1 ? next : from.towards(to, p); });
    }
    const radius: number = this.theme.scalar('radius.iconButton');
    if (radius !== this.targetRadius) {
      const from: number = this.presentedRadius; this.targetRadius = radius;
      this.shapeMotion.run(this.transitionDuration, (p: number): void => { this.presentedRadius = motionLerp(from, radius, p); });
    }
  }
  build() {
    Button({ type: ButtonType.Normal }) {
      if (this.imageSource !== undefined) {
        Image(this.imageSource).width(this.resolvedIconSize()).height(this.resolvedIconSize()).objectFit(ImageFit.Contain).accessibilityLevel('no')
      } else {
        SxxwElementIcon({ kind: this.icon, glyph: this.glyph, color: this.presentedForeground, iconSize: this.resolvedIconSize() })
      }
    }
      .fontSize(this.resolvedIconSize()).fontColor(this.presentedForeground)
      .backgroundColor('transparent').borderRadius(this.presentedRadius)
      .width(this.visualWidth).height(this.visualHeight).padding(0).enabled(!this.isDisabled)
      .responseRegion({ x: (this.visualWidth - 48) / 2, y: (this.visualHeight - 48) / 2, width: 48, height: 48 })
      .focusable(!this.preserveInputFocus).accessibilityText(this.label)
      .bindPopup(this.showTip, { message: this.tooltip.length > 0 ? this.tooltip : this.label, placement: Placement.Top,
        onStateChange: (event: SxxwTooltipVisibility): void => { this.showTip = event.isVisible; } })
      .gesture(LongPressGesture().onAction((): void => { if (!this.isDisabled) { this.showTip = true; } }))
      .onClick((): void => { if (!this.isDisabled) { this.showTip = false; this.onAction(); } })
      .onAppear((): void => { this.windowObserver?.bind(this.getUIContext()); })
      .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => {
        this.visible = ratio > 0; if (!this.visible) { this.snapVisuals(); }
      })
  }
}
