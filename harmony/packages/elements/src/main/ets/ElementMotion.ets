import { ColorMetrics, FrameCallback, UIContext } from '@kit.ArkUI';
import { AnimatorResult } from '@ohos.animator';
import window from '@ohos.window';
import { motionClamp, motionLerp, motionStandard } from './ElementMotionMath';

class SxxwMotionFrameTask extends FrameCallback {
  private action: (() => void) | undefined;
  constructor(action: () => void) { super(); this.action = action; }
  onIdle(_remaining: number): void { const action: (() => void) | undefined = this.action; this.action = undefined; action?.(); }
}
export function motionAfterFrame(context: UIContext, action: () => void): void { context.postFrameCallback(new SxxwMotionFrameTask(action)); }

/** One native, UIContext-scoped clock. Cancellation never delivers a stale finish. */
export class SxxwMotion {
  private context: UIContext;
  private animator: AnimatorResult | undefined = undefined;
  private generation: number = 0;
  private disposed: boolean = false;
  private windowVisible: boolean = true;
  private ownerWindow: window.Window | undefined = undefined;
  private windowListener: ((event: window.WindowEventType) => void) | undefined = undefined;
  constructor(context: UIContext, observeWindow: boolean = true) {
    this.context = context;
    if (!observeWindow) { return; }
    try {
      const owner: window.Window = window.findWindow(context.getWindowName());
      this.ownerWindow = owner;
      const listener: (event: window.WindowEventType) => void = (event: window.WindowEventType): void => {
        if (this.disposed) { return; }
        try {
          if (event === window.WindowEventType.WINDOW_HIDDEN) { this.windowVisible = false; this.animator?.pause(); }
          else if (event === window.WindowEventType.WINDOW_SHOWN) { this.windowVisible = true; this.animator?.play(); }
        } catch (_error) { this.stop(); }
      };
      this.windowListener = listener; owner.on('windowEvent', listener); this.windowVisible = owner.isWindowShowing();
    } catch (_error) {
      // Preview/offscreen contexts need not have a native window. They retain
      // explicit visibility/disposal guards; no global "last window" fallback.
    }
  }
  run(duration: number, frame: (progress: number) => void, complete: () => void = (): void => {}, iterations: number = 1): void {
    this.stop();
    if (this.disposed) { return; }
    const generation: number = this.generation;
    const animator: AnimatorResult = this.context.createAnimator({ duration: duration, easing: 'linear',
      delay: 0, fill: 'forwards', direction: 'normal', iterations: iterations, begin: 0, end: 1 });
    this.animator = animator;
    animator.onFrame = (progress: number): void => {
      if (!this.disposed && this.generation === generation) { frame(motionClamp(progress)); }
    };
    animator.onFinish = (): void => {
      if (!this.disposed && this.generation === generation) {
        this.animator = undefined; frame(1); complete();
      }
    };
    if (this.windowVisible) { animator.play(); }
  }
  stop(): void {
    this.generation++;
    const animator: AnimatorResult | undefined = this.animator;
    this.animator = undefined;
    if (animator !== undefined) {
      animator.onFrame = (_progress: number): void => {};
      animator.onFinish = (): void => {};
      animator.onCancel = (): void => {};
      // A disappearing UIContext may already have destroyed its native animator.
      try { animator.cancel(); } catch (_error) {}
    }
  }
  dispose(): void {
    this.disposed = true; this.stop();
    if (this.ownerWindow !== undefined && this.windowListener !== undefined) {
      try { this.ownerWindow.off('windowEvent', this.windowListener); } catch (_error) {}
    }
    this.ownerWindow = undefined; this.windowListener = undefined;
  }
}

/** ColorMetrics parses the same API12 ResourceColor strings used by ArkUI. */
export class SxxwMotionColor {
  readonly source: string;
  readonly supported: boolean;
  readonly red: number;
  readonly green: number;
  readonly blue: number;
  readonly alpha: number;
  constructor(value: string) {
    this.source = value;
    let metrics: ColorMetrics;
    let supported: boolean = true;
    try { metrics = ColorMetrics.resourceColor(value === 'transparent' ? 'rgba(0,0,0,0)' : value); }
    catch (_error) { metrics = ColorMetrics.resourceColor('rgba(0,0,0,0)'); supported = false; }
    this.supported = supported;
    this.red = metrics.red; this.green = metrics.green; this.blue = metrics.blue; this.alpha = metrics.alpha / 255;
  }
  towards(other: SxxwMotionColor, progress: number): string {
    // ArkUI accepts some named colors that ColorMetrics does not. Preserve
    // the explicit host color without crashing or inventing an interpolation.
    if (!this.supported || !other.supported) { return other.source; }
    const p: number = motionClamp(progress);
    return 'rgba(' + Math.round(motionLerp(this.red, other.red, p)) + ',' + Math.round(motionLerp(this.green, other.green, p)) + ',' +
      Math.round(motionLerp(this.blue, other.blue, p)) + ',' + motionLerp(this.alpha, other.alpha, p) + ')';
  }
}

/** Retains the Text node while its foreground changes; no implicit stale tween. */
@Component
export struct SxxwMotionLabel {
  @Prop text: string = '';
  @Prop @Watch('updateColor') color: string = 'transparent';
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @Prop fontSize: number = 12;
  @Prop fontWeight: number = 500;
  @Prop fullWidth: boolean = false;
  @Prop minHeight: number = 24;
  @Prop horizontalPadding: number = 8;
  @Prop verticalPadding: number = 4;
  @State private presentedColor: string = 'transparent';
  private motion: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  aboutToAppear(): void { this.presentedColor = this.color; this.motion = new SxxwMotion(this.getUIContext()); }
  aboutToDisappear(): void { this.motion?.dispose(); this.motion = undefined; }
  private snap(): void { this.motion?.stop(); this.presentedColor = this.color; }
  private updateColor(): void {
    if (this.motion === undefined || this.reduceMotion || !this.visible) { this.snap(); return; }
    const from: SxxwMotionColor = new SxxwMotionColor(this.presentedColor);
    const to: SxxwMotionColor = new SxxwMotionColor(this.color);
    this.motion.run(120, (progress: number): void => { this.presentedColor = from.towards(to, motionStandard(progress)); });
  }
  build() {
    Text(this.text).fontSize(this.fontSize).fontWeight(this.fontWeight).fontColor(this.presentedColor)
      .width(this.fullWidth ? '100%' : undefined).textAlign(TextAlign.Center)
      .padding({ left: this.horizontalPadding, right: this.horizontalPadding, top: this.verticalPadding, bottom: this.verticalPadding })
      .constraintSize({ minHeight: this.minHeight }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => { const visible: boolean = ratio > 0; this.visible = visible; if (!visible) { this.snap(); } })
  }
}
