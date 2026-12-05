import { SxxwTheme, SxxwColorToken, SxxwComponentColorToken } from '@sxxw/theme';
import window from '@ohos.window';
import { KeyCode } from '@kit.InputKit';
import { SxxwPresentationSession, SxxwDismissReason } from './ElementModels';
import { elementColor, elementRole, elementWeight } from './ElementStyle';
import { motionAfterFrame, SxxwMotion } from './ElementMotion';
import { motionLerp, motionEaseOut, motionEaseIn } from './ElementMotionMath';
import { SxxwPopoverViewport, sxxwPopoverContentWidth } from './ElementPopoverGeometry';

export enum SxxwPopoverPlacement { Above = 'above', Below = 'below', Leading = 'leading', Trailing = 'trailing' }
export enum SxxwPopoverMotion { Immediate = 'immediate', DatePanel = 'datePanel' }
export interface SxxwPopoverContent {
  theme: SxxwTheme; session: SxxwPresentationSession; message: string;
  /** Finite content bound after viewport inset and surface padding; host forms may choose a smaller preferred width. */
  readonly maxContentWidth?: number;
}
interface SxxwPopupState { isVisible: boolean; }

@Builder
function emptyPopoverTrigger() { Text('') }
@Builder
function textPopoverContent($$: SxxwPopoverContent) {
  Text($$.message).fontSize(12).fontWeight(elementWeight($$.theme)).fontColor(elementColor($$.theme, SxxwColorToken.contentPrimary))
    .accessibilityText($$.message)
}

/** Cached native Popup builders observe this stable instance across theme, keyboard and motion updates. */
@Observed
class SxxwPopoverSurface {
  theme: SxxwTheme = new SxxwTheme();
  session: SxxwPresentationSession = new SxxwPresentationSession();
  message: string = '';
  widthLimit: number = 280;
  heightLimit: number | undefined = undefined;
  contentPadding: number = 12;
  maxContentWidth: number = 256;
  radius: number = 6;
  fill: string = 'transparent';
  datePanel: boolean = false;
  opacity: number = 1;
  scale: number = 1;
  y: number = 0;
}

@Component
struct SxxwPopoverPanel {
  @ObjectLink state: SxxwPopoverSurface;
  @BuilderParam content: ($$: SxxwPopoverContent) => void = textPopoverContent;
  onMeasured: (area: Area) => void = (_area: Area): void => {};
  build() {
    Scroll() {
      Column() { this.content({ theme: this.state.theme, session: this.state.session, message: this.state.message, maxContentWidth: this.state.maxContentWidth }) }
        .padding(this.state.contentPadding).constraintSize({ maxWidth: this.state.widthLimit }).alignItems(HorizontalAlign.Start)
    }.constraintSize({ maxWidth: this.state.widthLimit, maxHeight: this.state.heightLimit }).scrollBar(BarState.Auto)
      .backgroundColor(this.state.fill).borderRadius(this.state.radius)
      .border({ width: this.state.datePanel ? 1 : 0, color: elementRole(this.state.theme, SxxwComponentColorToken.datePickerBorder) })
      .shadow(this.state.datePanel ? { radius: 24, color: 'rgba(0,0,0,0.4)', offsetX: 0, offsetY: 8 } : { radius: 0, color: 'transparent' })
      .opacity(this.state.opacity).scale({ x: this.state.scale, y: this.state.scale }).translate({ y: this.state.y })
      .onAreaChange((_old: Area, area: Area): void => { this.onMeasured(area); })
  }
}

/** One UIContext-owned native anchor; content/session remain owned by the host. */
@Component
export struct SxxwPopover {
  @Prop @Watch('surfaceChanged') theme: SxxwTheme = new SxxwTheme();
  session: SxxwPresentationSession = new SxxwPresentationSession();
  @Prop @Watch('sync') isDisabled: boolean = false;
  @Prop @Watch('sync') isActive: boolean = true;
  @Prop placement: SxxwPopoverPlacement = SxxwPopoverPlacement.Above;
  @Prop rtl: boolean = false;
  @Prop @Watch('surfaceChanged') maxWidth: number = 280;
  @Prop @Watch('surfaceChanged') maxHeight: number | undefined = undefined;
  @Prop gap: number = 4;
  /** Optional touch expansion leaves the visible anchor and popup spacing unchanged. */
  @Prop minimumTriggerTouchHeight: number = 0;
  @Prop @Watch('surfaceChanged') contentPadding: number = 12;
  @Prop showArrow: boolean = true;
  @Prop @Watch('surfaceChanged') message: string = '';
  @Prop label: string = '';
  @Prop @Watch('surfaceChanged') surfaceColor: string | undefined = undefined;
  @Prop @Watch('surfaceChanged') cornerRadius: number | undefined = undefined;
  @Prop manual: boolean = false;
  @Prop motion: SxxwPopoverMotion = SxxwPopoverMotion.Immediate;
  @Prop @Watch('motionPolicyChanged') reduceMotion: boolean = false;
  @BuilderParam trigger: () => void = emptyPopoverTrigger;
  @BuilderParam content: ($$: SxxwPopoverContent) => void = textPopoverContent;
  onFocusChange: (focused: boolean) => void = (_focused: boolean): void => {};
  onHoverChange: (hovered: boolean) => void = (_hovered: boolean): void => {};
  @State private presented: boolean = false;
  @State private surface: SxxwPopoverSurface = new SxxwPopoverSurface();
  @State private offsetX: number = 0;
  @State private offsetY: number = 0;
  @State private triggerVisualHeight: number = 32;
  private unsubscribe: (() => void) | undefined = undefined;
  private detach: (() => void) | undefined = undefined;
  private sequence: number = 0;
  private nativeVisible: boolean = false;
  private anchorId: string = '';
  private mounted: boolean = false;
  private panelMotion: SxxwMotion | undefined = undefined;
  private motionTarget: number = -1;
  private ownerWindow: window.Window | undefined = undefined;
  private avoidListener: ((options: window.AvoidAreaOptions) => void) | undefined = undefined;
  private keyboardListener: ((height: number) => void) | undefined = undefined;
  private sizeListener: ((size: window.Size) => void) | undefined = undefined;
  private viewport: SxxwPopoverViewport | undefined = undefined;
  private keyboardHeight: number = -1;
  private keyboardShown: boolean = false;
  private measured: Area | undefined = undefined;
  private activationPending: boolean = false;
  aboutToAppear(): void {
    if (!Number.isFinite(this.maxWidth) || this.maxWidth <= 0 || (this.maxHeight !== undefined && (!Number.isFinite(this.maxHeight) || this.maxHeight <= 0)) || !Number.isFinite(this.gap) || this.gap < 0) { throw new Error('Popover needs finite positive bounds and a nonnegative gap'); }
    this.mounted = true; this.anchorId = `sxxw-popover-${this.getUniqueId()}`; this.panelMotion = new SxxwMotion(this.getUIContext());
    this.observeViewport(); this.surfaceChanged();
    this.detach = this.session.attachPresenter(); this.unsubscribe = this.session.subscribe((): void => { this.sync(); }); this.sync();
  }
  aboutToDisappear(): void {
    this.mounted = false; this.session.cancel(SxxwDismissReason.Unmounted); this.unsubscribe?.(); this.unsubscribe = undefined;
    this.detach?.(); this.detach = undefined; this.panelMotion?.dispose(); this.panelMotion = undefined;
    if (this.ownerWindow !== undefined) {
      if (this.avoidListener !== undefined) { try { this.ownerWindow.off('avoidAreaChange', this.avoidListener); } catch (_error) {} }
      if (this.keyboardListener !== undefined) { try { this.ownerWindow.off('keyboardHeightChange', this.keyboardListener); } catch (_error) {} }
      if (this.sizeListener !== undefined) { try { this.ownerWindow.off('windowSizeChange', this.sizeListener); } catch (_error) {} }
    }
    this.ownerWindow = undefined; this.avoidListener = undefined; this.keyboardListener = undefined; this.sizeListener = undefined;
  }
  private observeViewport(): void {
    try {
      this.ownerWindow = window.findWindow(this.getUIContext().getWindowName());
      this.avoidListener = (_options: window.AvoidAreaOptions): void => { this.readViewport(); };
      this.keyboardListener = (height: number): void => { this.keyboardHeight = height; this.readViewport(); };
      this.sizeListener = (_size: window.Size): void => { this.readViewport(); };
      this.ownerWindow.on('avoidAreaChange', this.avoidListener);
      this.ownerWindow.on('keyboardHeightChange', this.keyboardListener);
      this.ownerWindow.on('windowSizeChange', this.sizeListener);
      this.readViewport();
    } catch (_error) { this.viewport = undefined; }
  }
  private readViewport(): void {
    if (!this.mounted || this.ownerWindow === undefined) { return; }
    try {
      const rect: window.Rect = this.ownerWindow.getWindowProperties().windowRect;
      const area: window.AvoidArea = this.ownerWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const keyboard: window.AvoidArea = this.ownerWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_KEYBOARD);
      const context = this.getUIContext();
      const keyboardHeight: number = this.keyboardHeight >= 0 ? this.keyboardHeight : keyboard.bottomRect.height;
      this.keyboardShown = keyboardHeight > 0;
      this.viewport = new SxxwPopoverViewport(context.px2vp(rect.width), context.px2vp(rect.height),
        context.px2vp(area.leftRect.width), context.px2vp(area.topRect.height), context.px2vp(area.rightRect.width), context.px2vp(area.bottomRect.height),
        context.px2vp(keyboardHeight));
      this.surfaceChanged(); this.fitSurface();
    } catch (_error) {}
  }
  private surfaceChanged(): void {
    if (!Number.isFinite(this.maxWidth) || this.maxWidth <= 0 || (this.maxHeight !== undefined && (!Number.isFinite(this.maxHeight) || this.maxHeight <= 0)) || !Number.isFinite(this.contentPadding) || this.contentPadding < 0) { throw new Error('Popover needs finite positive bounds and nonnegative content padding'); }
    this.surface.theme = this.theme; this.surface.session = this.session; this.surface.message = this.message;
    this.surface.widthLimit = Math.min(this.maxWidth, this.viewport?.width ?? this.maxWidth);
    this.surface.heightLimit = this.maxHeight === undefined ? this.viewport?.height : Math.min(this.maxHeight, this.viewport?.height ?? this.maxHeight);
    this.surface.maxContentWidth = sxxwPopoverContentWidth(this.maxWidth, this.viewport?.width ?? this.maxWidth, this.contentPadding);
    this.surface.contentPadding = this.contentPadding; this.surface.radius = this.cornerRadius ?? this.theme.scalar('radius.menu');
    this.surface.fill = this.surfaceColor ?? elementRole(this.theme, SxxwComponentColorToken.menuFill); this.surface.datePanel = this.motion === SxxwPopoverMotion.DatePanel;
  }
  private fitSurface(): void {
    if (!this.mounted || !this.presented || this.viewport === undefined || this.measured === undefined) { return; }
    const area: Area = this.measured;
    const x: number = Number(area.globalPosition.x), y: number = Number(area.globalPosition.y);
    const width: number = Number(area.width), height: number = Number(area.height);
    if (![x, y, width, height].every((value: number): boolean => Number.isFinite(value)) || width <= 0 || height <= 0) { return; }
    const nextX: number = this.viewport.offsetX(x - this.offsetX, width), nextY: number = this.viewport.offsetY(y - this.offsetY, height);
    if (Math.abs(nextX - this.offsetX) > 0.1) { this.offsetX = nextX; }
    if (Math.abs(nextY - this.offsetY) > 0.1) { this.offsetY = nextY; }
  }
  private toggleFromInput(): void {
    if (this.manual || this.isDisabled || !this.isActive || this.activationPending) { return; }
    this.activationPending = true;
    motionAfterFrame(this.getUIContext(), (): void => { this.activationPending = false; });
    if (this.session.isPresented) { this.session.cancel(SxxwDismissReason.CloseButton); } else if (!this.session.isClosing) { this.session.open(); }
  }
  private sync(): void {
    this.sequence = this.session.presentationSequence;
    if (this.session.isPresented && (this.isDisabled || !this.isActive)) {
      const sequence: number = this.sequence;
      const hasSurface: boolean = this.presented || this.nativeVisible;
      this.session.cancel(SxxwDismissReason.Programmatic);
      // An unavailable presenter with no surface has no native exit to wait for.
      if (!hasSurface) { this.session.acknowledgeDismissal(sequence); }
      return;
    }
    const showing: boolean = this.session.isPresented;
    if (showing && !this.presented) { this.measured = undefined; this.offsetX = 0; this.offsetY = 0; this.readViewport(); }
    if (this.motion === SxxwPopoverMotion.DatePanel && !this.reduceMotion) {
      if (showing) {
        if (!this.presented) { this.surface.opacity = 0; this.surface.scale = 0.96; this.surface.y = -4; this.motionTarget = -1; }
        this.presented = true; this.animatePanel(1);
      } else if (this.presented) { this.animatePanel(0); }
    } else {
      this.panelMotion?.stop(); this.motionTarget = showing ? 1 : 0;
      this.surface.opacity = showing ? 1 : 0; this.surface.scale = showing ? 1 : 0.96; this.surface.y = showing ? 0 : -4; this.presented = showing;
    }
    if (!showing && !this.presented && this.session.isClosing && !this.nativeVisible) {
      const sequence: number = this.sequence;
      motionAfterFrame(this.getUIContext(), (): void => { if (this.mounted && !this.nativeVisible) { this.session.acknowledgeDismissal(sequence); } });
    }
  }
  private motionPolicyChanged(): void { this.motionTarget = -1; this.sync(); }
  private animatePanel(target: number): void {
    if (this.motionTarget === target) { return; } this.motionTarget = target;
    const alpha: number = this.surface.opacity, scale: number = this.surface.scale, y: number = this.surface.y;
    this.panelMotion?.run(target === 1 ? 160 : 120, (p: number): void => {
      const t: number = target === 1 ? motionEaseOut(p) : motionEaseIn(p);
      this.surface.opacity = motionLerp(alpha, target, t); this.surface.scale = motionLerp(scale, target === 1 ? 1 : 0.96, t); this.surface.y = motionLerp(y, target === 1 ? 0 : -4, t);
    }, (): void => { if (target === 0 && this.session.isClosing) { this.presented = false; } });
  }
  private place(): Placement {
    if (this.placement === SxxwPopoverPlacement.Above) { return Placement.Top; }
    if (this.placement === SxxwPopoverPlacement.Below) { return Placement.Bottom; }
    if (this.placement === SxxwPopoverPlacement.Leading) { return this.rtl ? Placement.Right : Placement.Left; }
    return this.rtl ? Placement.Left : Placement.Right;
  }
  private stateChanged(state: SxxwPopupState, sequence: number): void {
    if (sequence !== this.session.presentationSequence) { return; }
    const wasVisible: boolean = this.nativeVisible;
    this.nativeVisible = state.isVisible;
    if (!state.isVisible) {
      this.panelMotion?.stop(); this.presented = false;
      if (this.session.isPresented) { this.session.cancel(SxxwDismissReason.Backdrop); }
      this.session.acknowledgeDismissal(sequence);
      if (wasVisible && sequence === this.session.presentationSequence && this.mounted && !this.isDisabled && this.isActive) { try { this.getUIContext().getFocusController().requestFocus(this.anchorId); } catch (_error) {} }
    }
  }
  @Builder
  private panel() {
    SxxwPopoverPanel({ state: this.surface, content: this.content, onMeasured: (area: Area): void => { this.measured = area; this.fitSurface(); } })
  }
  private nativeOptions(): CustomPopupOptions {
    const sequence: number = this.session.presentationSequence;
    const displacement: number = this.placement === SxxwPopoverPlacement.Above || this.placement === SxxwPopoverPlacement.Below ? this.offsetY : this.offsetX;
    const arrow: boolean = this.showArrow && (!this.keyboardShown || Math.abs(displacement) <= this.gap + 7);
    return { builder: (): void => { this.panel(); }, placement: this.place(), popupColor: this.motion === SxxwPopoverMotion.DatePanel ? 'transparent' : this.surfaceColor ?? elementRole(this.theme, SxxwComponentColorToken.menuFill),
      enableArrow: arrow, arrowHeight: 7, arrowWidth: 14, targetSpace: this.gap, radius: this.cornerRadius ?? this.theme.scalar('radius.menu'), offset: { x: this.offsetX, y: this.offsetY },
      mask: { color: 'transparent' }, autoCancel: true, showInSubWindow: false, backgroundBlurStyle: BlurStyle.NONE, focusable: true,
      shadow: { radius: 0, color: 'transparent' },
      transition: TransitionEffect.OPACITY.animation({ duration: 0 }), onStateChange: (state: SxxwPopupState): void => { this.stateChanged(state, sequence); },
      onWillDismiss: (action: DismissPopupAction): void => {
        this.session.cancel(action.reason === DismissReason.PRESS_BACK ? SxxwDismissReason.Back : SxxwDismissReason.Backdrop);
        if (this.motion === SxxwPopoverMotion.Immediate || this.reduceMotion) { action.dismiss(); }
      } };
  }
  private triggerResponse(): Rectangle {
    if (this.minimumTriggerTouchHeight <= 0) { return { x: 0, y: 0, width: '100%', height: '100%' }; }
    const height: number = Math.max(this.triggerVisualHeight, this.minimumTriggerTouchHeight);
    return { x: 0, y: (this.triggerVisualHeight - height) / 2, width: '100%', height: height };
  }
  build() {
    Stack() { this.trigger() }
      .responseRegion(this.triggerResponse())
      .onAreaChange((_old: Area, area: Area): void => {
        const height: number = Number(area.height);
        if (this.minimumTriggerTouchHeight > 0 && Number.isFinite(height) && Math.abs(height - this.triggerVisualHeight) > 0.1) { this.triggerVisualHeight = height; }
      })
      .id(this.anchorId).focusable(!this.isDisabled && !this.manual).enabled(!this.isDisabled && this.isActive)
      .accessibilityText(this.label.length > 0 ? this.label : this.message)
      .onFocus((): void => { this.onFocusChange(true); }).onBlur((): void => { this.onFocusChange(false); })
      .onHover((hovered: boolean): void => { this.onHoverChange(hovered); })
      .onClick((): void => { this.toggleFromInput(); })
      // Native Button triggers consume their own click recognizer. A parallel tap
      // keeps arbitrary composed triggers usable; the same physical activation is coalesced.
      .parallelGesture(TapGesture().onAction((): void => { this.toggleFromInput(); }))
      .onKeyEvent((event: KeyEvent): boolean => {
        if (!this.manual && !this.isDisabled && this.isActive && event.type === KeyType.Down && (event.keyCode === KeyCode.KEYCODE_ENTER || event.keyCode === KeyCode.KEYCODE_SPACE)) { this.toggleFromInput(); return true; }
        return false;
      })
      .bindPopup(this.presented, this.nativeOptions())
      .onVisibleAreaChange([0, 1], (_expanding: boolean, ratio: number): void => { if (ratio === 0 && this.session.isPresented) { this.session.cancel(SxxwDismissReason.Unmounted); } })
  }
}

/** Text help uses exactly the same anchor and result/lifetime behavior as Popover. */
@Component
export struct SxxwTooltip {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop message: string = '';
  @Prop label: string = '';
  @Prop isDisabled: boolean = false;
  @Prop placement: SxxwPopoverPlacement = SxxwPopoverPlacement.Above;
  @BuilderParam trigger: () => void = emptyPopoverTrigger;
  session: SxxwPresentationSession = new SxxwPresentationSession();
  aboutToAppear(): void { if (this.message.trim().length === 0) { throw new Error('Tooltip requires readable help text'); } }
  @Builder private forwardedTrigger() { this.trigger() }
  build() { SxxwPopover({ theme: this.theme, session: this.session, message: this.message, label: this.label.length > 0 ? this.label : this.message, isDisabled: this.isDisabled, placement: this.placement, trigger: (): void => { this.forwardedTrigger(); } }) }
}
