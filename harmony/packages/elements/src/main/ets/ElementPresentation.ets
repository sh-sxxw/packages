import { RectShape } from '@ohos.arkui.shape';
import { SxxwColorToken, SxxwComponentColorToken, SxxwTheme } from '@sxxw/theme';
import { SxxwDismissReason, SxxwModalRecipe, SxxwElementAction, SxxwElementOption, SxxwPresentationSession, sxxwOptionRenderKey, validateSxxwOptions, validateSxxwActions, sxxwActionRenderKey, sxxwCanOpenMenu } from './ElementModels';
import { elementWeight, elementColor, elementRole } from './ElementStyle';
import { SxxwButton, SxxwIconButton } from './ElementActions';
import { SxxwElementIcon, SxxwElementIconKind } from './ElementIcons';
import { motionAfterFrame, SxxwMotion } from './ElementMotion';
import { motionBezier, motionClamp, motionEase, motionEaseIn, motionEaseOut, motionLerp } from './ElementMotionMath';

/** Content remains mounted through native exit; the first logical result is locked. */
@Component
export struct SxxwModalHost {
  @Prop theme: SxxwTheme = new SxxwTheme();
  session: SxxwPresentationSession = new SxxwPresentationSession();
  @Prop title: string = '';
  @Prop message: string = '';
  @Prop @Watch('validateActions') actions: SxxwElementAction[] = [];
  @Prop @Watch('validateOptions') options: SxxwElementOption[] = [];
  @Prop sheet: boolean = false;
  @Prop recipe: SxxwModalRecipe = SxxwModalRecipe.Dialog;
  @Prop @Watch('motionPolicyChanged') reduceMotion: boolean = false;
  @Prop closeLabel: string = '';
  onAction: ((action: SxxwElementAction) => void) | undefined = undefined;
  onSelect: ((option: SxxwElementOption) => void) | undefined = undefined;
  onRequestClose: ((reason: SxxwDismissReason) => void) | undefined = undefined;
  @BuilderParam content: () => void = this.empty;
  @State private presented: boolean = false;
  @State private panelAlpha: number = 0;
  @State private scrimAlpha: number = 0;
  @State private panelOffset: number = 0;
  @State private panelHeight: number = 0;
  @State private panelMeasured: boolean = false;
  @State private closingPaint: boolean = false;
  @State private renderedSequence: number = 0;
  private nativeShown: boolean = false;
  private mounted: boolean = false;
  private nativeRequest: number = 0;
  private unsubscribe: (() => void) | undefined = undefined;
  private detachPresenter: (() => void) | undefined = undefined;
  private motion: SxxwMotion | undefined = undefined;
  @Builder private empty() { Column() {} }
  private kind(): SxxwModalRecipe { return this.recipe === SxxwModalRecipe.Dialog && this.sheet ? SxxwModalRecipe.Sheet : this.recipe; }
  aboutToAppear(): void {
    this.validateOptions(); this.validateActions(); this.mounted = true;
    this.motion = new SxxwMotion(this.getUIContext()); this.detachPresenter = this.session.attachPresenter();
    this.unsubscribe = this.session.subscribe((): void => { this.syncPresentation(); }); this.syncPresentation();
  }
  private validateOptions(): void { validateSxxwOptions(this.options); }
  private validateActions(): void { validateSxxwActions(this.actions); }
  aboutToDisappear(): void {
    this.mounted = false; this.nativeRequest++; this.motion?.dispose(); this.motion = undefined;
    this.unsubscribe?.(); this.unsubscribe = undefined;
    this.presented = false; this.detachPresenter?.(); this.detachPresenter = undefined;
  }
  private syncPresentation(): void {
    if (!this.mounted) { return; }
    if (this.session.isPresented) {
      if (this.renderedSequence === this.session.presentationSequence) { return; }
      this.motion?.stop(); this.nativeRequest++; this.renderedSequence = this.session.presentationSequence;
      this.closingPaint = false; this.nativeShown = false; this.panelMeasured = false;
      this.panelOffset = this.kind() === SxxwModalRecipe.Dialog ? 0 : 1;
      this.panelAlpha = this.kind() === SxxwModalRecipe.ChoiceSheet ? 1 : 0; this.scrimAlpha = 0; this.presented = true;
    } else if (this.session.isClosing && !this.closingPaint) { this.leave(this.renderedSequence); }
  }
  private requestClose(reason: SxxwDismissReason): void {
    if (!this.session.isPresented) { return; }
    const callback: ((reason: SxxwDismissReason) => void) | undefined = this.onRequestClose;
    if (callback !== undefined) { callback(reason); } else { this.session.cancel(reason); }
  }
  private motionPolicyChanged(): void {
    if (!this.mounted || !this.reduceMotion) { return; }
    this.motion?.stop();
    if (this.session.isClosing) { this.finishExit(this.renderedSequence); }
    else if (this.session.isPresented) { this.panelAlpha = 1; this.scrimAlpha = 1; this.panelOffset = 0; }
  }
  private nativeAppeared(sequence: number): void {
    if (!this.mounted || sequence !== this.renderedSequence || (!this.session.isPresented && !this.session.isClosing)) { return; }
    this.nativeShown = true;
    if (this.session.isClosing) { this.leave(sequence); return; }
    if (this.reduceMotion) { this.panelAlpha = 1; this.scrimAlpha = 1; this.panelOffset = 0; return; }
    const kind: SxxwModalRecipe = this.kind();
    const duration: number = kind === SxxwModalRecipe.Dialog ? 150 : kind === SxxwModalRecipe.Sheet ? 220 : 250;
    const alpha: number = this.panelAlpha;
    const offset: number = this.panelOffset;
    const scrim: number = this.scrimAlpha;
    this.motion?.run(duration, (p: number): void => {
      const eased: number = kind === SxxwModalRecipe.Sheet ? motionBezier(p, 0.32, 0.72, 0, 1) : kind === SxxwModalRecipe.ChoiceSheet ? motionBezier(p, 0, 0, 0.2, 1) : motionEaseOut(p);
      this.panelAlpha = kind === SxxwModalRecipe.ChoiceSheet ? 1 : motionLerp(alpha, 1, eased);
      this.panelOffset = motionLerp(offset, 0, eased);
      this.scrimAlpha = motionLerp(scrim, 1, motionEase(kind === SxxwModalRecipe.Sheet ? motionClamp(p * duration / 160) : p));
    });
  }
  private leave(sequence: number): void {
    if (!this.mounted || sequence !== this.renderedSequence) { return; }
    this.closingPaint = true;
    if (this.reduceMotion || !this.nativeShown || this.motion === undefined) { this.finishExit(sequence); return; }
    const kind: SxxwModalRecipe = this.kind();
    const duration: number = kind === SxxwModalRecipe.Dialog ? 150 : kind === SxxwModalRecipe.Sheet ? 180 : 200;
    const alpha: number = this.panelAlpha;
    const offset: number = this.panelOffset;
    const scrim: number = this.scrimAlpha;
    this.motion.run(duration, (p: number): void => {
      if (kind === SxxwModalRecipe.Sheet) {
        this.panelAlpha = alpha * (1 - motionEaseIn(p)); this.panelOffset = offset + 0.3 * motionEaseIn(p);
        this.scrimAlpha = scrim * (1 - motionEase(motionClamp(p * duration / 150)));
      } else {
        this.panelAlpha = kind === SxxwModalRecipe.ChoiceSheet ? 1 : alpha * motionEaseOut(1 - p);
        this.panelOffset = kind === SxxwModalRecipe.ChoiceSheet ? motionLerp(offset, 1, 1 - motionBezier(1 - p, 0, 0, 0.2, 1)) : 0;
        this.scrimAlpha = scrim * motionEase(1 - p);
      }
    }, (): void => { this.finishExit(sequence); });
  }
  private finishExit(sequence: number): void {
    if (!this.mounted || sequence !== this.renderedSequence) { return; }
    this.motion?.stop(); this.panelAlpha = 0; this.scrimAlpha = 0; this.presented = false;
    const request: number = ++this.nativeRequest;
    // No cover may have been built if open and close occurred in one frame.
    // The normal path acknowledges onDisappear; two UI frames cover that empty path.
    motionAfterFrame(this.getUIContext(), (): void => {
      motionAfterFrame(this.getUIContext(), (): void => {
        if (this.mounted && request === this.nativeRequest && sequence === this.renderedSequence && !this.nativeShown && !this.presented) {
          this.session.acknowledgeDismissal(sequence);
        }
      });
    });
  }
  private nativeDisappeared(sequence: number): void {
    if (!this.mounted || sequence !== this.renderedSequence) { return; }
    this.nativeShown = false; this.nativeRequest++; this.motion?.stop();
    if (this.session.isPresented) { this.session.cancel(SxxwDismissReason.Unmounted); }
    this.session.acknowledgeDismissal(sequence);
  }
  private coverOptions(): ContentCoverOptions {
    const sequence: number = this.renderedSequence;
    return { modalTransition: ModalTransition.NONE,
      onAppear: (): void => { this.nativeAppeared(sequence); },
      onDisappear: (): void => { this.nativeDisappeared(sequence); },
      onWillDismiss: (_action: DismissContentCoverAction): void => { if (sequence === this.renderedSequence) { this.requestClose(SxxwDismissReason.Back); } } };
  }
  @Builder private cover() {
    Stack({ alignContent: this.kind() !== SxxwModalRecipe.Dialog ? Alignment.Bottom : Alignment.Center }) {
      Column() {}.width('100%').height('100%').opacity(this.scrimAlpha)
        .backgroundColor(elementColor(this.theme, SxxwColorToken.backgroundDialog))
        .onClick((): void => { this.requestClose(SxxwDismissReason.Backdrop); })
      Column({ space: this.theme.scalar('spacing.s16') }) {
        Row({ space: 8 }) {
          Text(this.title).fontSize(this.theme.scalar('font.size.s20')).fontWeight(elementWeight(this.theme, true))
            .fontColor(elementColor(this.theme, SxxwColorToken.contentPrimary)).layoutWeight(1)
          if (this.closeLabel.length > 0) {
            SxxwIconButton({ theme: this.theme, reduceMotion: this.reduceMotion, icon: SxxwElementIconKind.Close, label: this.closeLabel,
              onAction: (): void => { this.requestClose(SxxwDismissReason.CloseButton); } })
          }
        }.width('100%')
        Scroll() {
          Column({ space: 12 }) {
            if (this.message.length > 0) {
              Text(this.message).fontSize(this.theme.scalar('font.size.s14')).fontColor(elementColor(this.theme, SxxwColorToken.contentSecondary)).width('100%')
            }
            this.content()
            ForEach(this.options, (option: SxxwElementOption) => {
              Button(option.label, { type: ButtonType.Normal }).width('100%').constraintSize({ minHeight: 48 })
                .backgroundColor('transparent').enabled(!option.disabled && !this.closingPaint)
                .fontColor(elementColor(this.theme, option.disabled ? SxxwColorToken.contentDisabled : SxxwColorToken.contentPrimary))
                .onClick((): void => {
                  if (!option.disabled && !this.closingPaint) {
                    const callback: ((option: SxxwElementOption) => void) | undefined = this.onSelect;
                    if (callback !== undefined) { callback(option); } else { this.session.select(option); }
                  }
                })
            }, (option: SxxwElementOption): string => sxxwOptionRenderKey(option))
          }.width('100%').alignItems(HorizontalAlign.Start)
        }.constraintSize({ maxHeight: '55%' }).width('100%').scrollBar(BarState.Auto)
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.End }) {
          ForEach(this.actions, (action: SxxwElementAction) => {
            SxxwButton({ theme: this.theme, reduceMotion: this.reduceMotion, label: action.label, variant: action.variant, isDisabled: action.disabled,
              onAction: (): void => {
                if (!action.disabled && !this.closingPaint) {
                  const callback: ((action: SxxwElementAction) => void) | undefined = this.onAction;
                  if (callback !== undefined) { callback(action); } else { this.session.action(action.id); }
                }
              } })
          }, (action: SxxwElementAction): string => sxxwActionRenderKey(action))
        }.width('100%')
      }.padding(this.theme.scalar('spacing.s24')).width(this.kind() !== SxxwModalRecipe.Dialog ? '100%' : '90%')
        .constraintSize({ maxHeight: '90%', maxWidth: this.kind() !== SxxwModalRecipe.Dialog ? '100%' : 480 })
        .backgroundColor(elementColor(this.theme, SxxwColorToken.backgroundFloat))
        .borderRadius(this.theme.scalar(this.kind() !== SxxwModalRecipe.Dialog ? 'radius.sheet' : 'radius.dialog'))
        .opacity(this.panelMeasured ? this.panelAlpha : 0).translate({ y: this.panelHeight * this.panelOffset }).enabled(!this.closingPaint)
        .onAreaChange((_old: Area, area: Area): void => { this.panelHeight = Number.parseFloat(String(area.height)); this.panelMeasured = true; })
        .onClick((): void => {})
    }.width('100%').height('100%')
  }
  build() { Blank().width(0).height(0).bindContentCover(this.presented, this.cover, this.coverOptions()) }
}

@Component
export struct SxxwDialog {
  @Prop theme: SxxwTheme = new SxxwTheme();
  session: SxxwPresentationSession = new SxxwPresentationSession();
  @Prop title: string = '';
  @Prop message: string = '';
  @Prop actions: SxxwElementAction[] = [];
  @Prop closeLabel: string = '';
  @Prop reduceMotion: boolean = false;
  onAction: ((action: SxxwElementAction) => void) | undefined = undefined;
  onRequestClose: ((reason: SxxwDismissReason) => void) | undefined = undefined;
  @BuilderParam content: () => void = this.empty;
  @Builder private empty() { Column() {} }
  build() {
    SxxwModalHost({ theme: this.theme, session: this.session, title: this.title, message: this.message,
      actions: this.actions, reduceMotion: this.reduceMotion, closeLabel: this.closeLabel, onAction: this.onAction, onRequestClose: this.onRequestClose,
      content: (): void => { this.content(); } })
  }
}

@Component
export struct SxxwSheet {
  @Prop theme: SxxwTheme = new SxxwTheme();
  session: SxxwPresentationSession = new SxxwPresentationSession();
  @Prop title: string = '';
  @Prop closeLabel: string = '';
  @Prop reduceMotion: boolean = false;
  onRequestClose: ((reason: SxxwDismissReason) => void) | undefined = undefined;
  @BuilderParam content: () => void = this.empty;
  @Builder private empty() { Column() {} }
  build() {
    SxxwModalHost({ theme: this.theme, session: this.session, title: this.title, sheet: true, recipe: SxxwModalRecipe.Sheet, reduceMotion: this.reduceMotion,
      closeLabel: this.closeLabel, onRequestClose: this.onRequestClose, content: (): void => { this.content(); } })
  }
}

@Component
export struct SxxwChoiceSheet {
  @Prop theme: SxxwTheme = new SxxwTheme();
  session: SxxwPresentationSession = new SxxwPresentationSession();
  @Prop title: string = '';
  @Prop options: SxxwElementOption[] = [];
  @Prop closeLabel: string = '';
  @Prop reduceMotion: boolean = false;
  onSelect: ((option: SxxwElementOption) => void) | undefined = undefined;
  onRequestClose: ((reason: SxxwDismissReason) => void) | undefined = undefined;
  build() {
    SxxwModalHost({ theme: this.theme, session: this.session, title: this.title, sheet: true, recipe: SxxwModalRecipe.ChoiceSheet, reduceMotion: this.reduceMotion,
      options: this.options, closeLabel: this.closeLabel, onSelect: this.onSelect, onRequestClose: this.onRequestClose })
  }
}

/** API12 native Menu owns anchoring, focus, scrolling, Back and shell exit. */
@Component
export struct SxxwMenu {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('optionsChanged') options: SxxwElementOption[] = [];
  @Prop label: string = '';
  @Prop selectedId: string = '';
  @Prop @Watch('optionsChanged') isDisabled: boolean = false;
  @Prop @Watch('motionPolicyChanged') reduceMotion: boolean = false;
  onSelect: (option: SxxwElementOption) => void = (_option: SxxwElementOption): void => {};
  @State private showing: boolean = false;
  @State private phase: number = 0;
  @State private closing: boolean = false;
  @State private menuWidth: number = 0;
  @State private menuHeight: number = 0;
  @State private hoveredId: string = '';
  private motion: SxxwMotion | undefined = undefined;
  private mounted: boolean = false;
  private generation: number = 0;
  private initialFocusId: string = '';
  private pendingOption: SxxwElementOption | undefined = undefined;
  aboutToAppear(): void { validateSxxwOptions(this.options); this.mounted = true; this.motion = new SxxwMotion(this.getUIContext()); }
  aboutToDisappear(): void {
    this.mounted = false; this.generation++; this.motion?.dispose(); this.motion = undefined;
    this.pendingOption = undefined; this.showing = false;
  }
  private optionsChanged(): void {
    validateSxxwOptions(this.options);
    if (this.showing && (this.isDisabled || !sxxwCanOpenMenu(this.options))) { this.showing = false; }
  }
  private open(): void {
    if (this.showing || this.closing || this.isDisabled || !sxxwCanOpenMenu(this.options)) { return; }
    this.generation++; this.pendingOption = undefined; this.phase = this.reduceMotion ? 1 : 0; this.hoveredId = '';
    this.initialFocusId = this.options.find((option: SxxwElementOption): boolean => option.id === this.selectedId && !option.disabled)?.id ??
      this.options.find((option: SxxwElementOption): boolean => !option.disabled)?.id ?? '';
    this.showing = true;
  }
  private entering(generation: number): void {
    if (!this.mounted || generation !== this.generation || !this.showing) { return; }
    this.motion?.stop();
    if (this.reduceMotion) { this.phase = 1; return; }
    const from: number = this.phase;
    this.motion?.run(300, (p: number): void => { this.phase = motionLerp(from, 1, p); });
  }
  private disappeared(generation: number): void {
    if (!this.mounted || generation !== this.generation) { return; }
    this.motion?.stop(); this.showing = false; this.phase = 0; this.closing = false;
    const option: SxxwElementOption | undefined = this.pendingOption; this.pendingOption = undefined;
    if (option !== undefined) { this.onSelect(option); }
  }
  private motionPolicyChanged(): void { if (this.reduceMotion) { this.motion?.stop(); if (this.showing) { this.phase = 1; } } }
  private menuOptions(): MenuOptions {
    const generation: number = this.generation;
    return { placement: Placement.BottomLeft,
      aboutToAppear: (): void => { this.entering(generation); },
      onDisappear: (): void => { this.disappeared(generation); } };
  }
  private itemOpacity(index: number): number {
    const unit: number = 1 / (this.options.length + 1.5);
    const start: number = (index + 1) * unit;
    const end: number = Math.min(start + 1.5 * unit, 1);
    return motionClamp((this.phase - start) / (end - start));
  }
  private clipWidth(): number { return this.menuWidth * motionClamp(this.phase * (this.options.length + 1.5)); }
  private clipHeight(): number { return this.menuHeight * motionClamp(this.phase * (this.options.length + 1.5) / Math.max(1, this.options.length)); }
  @Builder private menu() {
    Menu() {
      ForEach(this.options, (option: SxxwElementOption, index: number) => {
        MenuItem({ content: option.label }).enabled(!option.disabled && !this.closing).opacity(this.itemOpacity(index))
          .contentFont({ size: this.theme.scalar('font.size.s14'), weight: elementWeight(this.theme) })
          .selected(option.id === this.selectedId).selectIcon(true)
          .defaultFocus(option.id === this.initialFocusId)
          .contentFontColor(elementColor(this.theme, option.disabled ? SxxwColorToken.contentDisabled : SxxwColorToken.contentPrimary))
          .backgroundColor(option.id === this.selectedId || (option.id === this.hoveredId && !option.disabled) ? elementRole(this.theme, SxxwComponentColorToken.menuSelected) : 'transparent')
          .onHover((hover: boolean): void => { this.hoveredId = hover && !option.disabled ? option.id : this.hoveredId === option.id ? '' : this.hoveredId; })
          .onClick((): void => {
            if (!option.disabled && !this.closing) { this.closing = true; this.pendingOption = option; this.showing = false; }
          })
      }, (option: SxxwElementOption): string => sxxwOptionRenderKey(option))
    }.backgroundColor(elementRole(this.theme, SxxwComponentColorToken.menuFill)).borderRadius(this.theme.scalar('radius.menu'))
      .opacity(motionClamp(this.phase * 3)).clipShape(new RectShape().width(this.clipWidth()).height(this.clipHeight()))
      .onAreaChange((_old: Area, area: Area): void => { this.menuWidth = Number.parseFloat(String(area.width)); this.menuHeight = Number.parseFloat(String(area.height)); })
  }
  build() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 8 }) {
        Text(this.label).fontSize(this.theme.scalar('font.size.s14')).fontWeight(elementWeight(this.theme))
          .fontColor(elementColor(this.theme, this.isDisabled || !sxxwCanOpenMenu(this.options) ? SxxwColorToken.contentDisabled : SxxwColorToken.contentPrimary))
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        SxxwElementIcon({ kind: SxxwElementIconKind.ChevronDown, iconSize: this.theme.scalar('control.iconSize'),
          color: elementColor(this.theme, this.isDisabled || !sxxwCanOpenMenu(this.options) ? SxxwColorToken.contentDisabled : SxxwColorToken.contentPrimary) })
      }.padding({ left: this.theme.scalar('spacing.base'), right: this.theme.scalar('spacing.base') })
        .constraintSize({ minHeight: this.theme.scalar('control.height'), minWidth: 48 })
        .backgroundColor(elementRole(this.theme, SxxwComponentColorToken.inputFill)).borderRadius(this.theme.scalar('radius.menu'))
        .border({ width: 1, color: elementColor(this.theme, SxxwColorToken.borderPrimary) })
    }.constraintSize({ minHeight: 48, minWidth: 48 }).padding(0).backgroundColor('transparent').accessibilityText(this.label)
      .enabled(!this.isDisabled && !this.closing && sxxwCanOpenMenu(this.options))
      .onClick((): void => { this.open(); }).bindMenu(this.showing, this.menu, this.menuOptions())
  }
}
