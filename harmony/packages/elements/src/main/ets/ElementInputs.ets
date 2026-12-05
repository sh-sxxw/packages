import { FrameCallback, LengthMetrics } from '@kit.ArkUI';
import { SxxwAppearance, SxxwColorToken, SxxwComponentColorToken, SxxwTheme } from '@sxxw/theme';
import { SxxwElementIcon, SxxwElementIconKind } from './ElementIcons';
import { SxxwIconButton } from './ElementActions';
import { SxxwElementStyle, elementWeight, elementColor, elementInputRadius, elementRole } from './ElementStyle';
import { SxxwMotion, SxxwMotionColor } from './ElementMotion';
import { motionLerp, motionStandard } from './ElementMotionMath';
import { SxxwTextEdit } from './ElementP1Models';

class SxxwInputFrameTask extends FrameCallback {
  private action: (() => void) | undefined;
  constructor(action: () => void) { super(); this.action = action; }
  onIdle(_timeLeft: number): void {
    const action: (() => void) | undefined = this.action;
    this.action = undefined;
    if (action !== undefined) { action(); }
  }
}

/** Single-line controlled input. Native controller controls selection, never ownership of text. */
@Component
export struct SxxwInput {
  @Prop @Watch('updateDecoration') theme: SxxwTheme = new SxxwTheme();
  @Prop value: string = '';
  @Prop label: string = '';
  @Prop placeholder: string = '';
  @Prop hint: string = '';
  @Prop @Watch('updateDecoration') error: string = '';
  @Prop prefix: string = '';
  @Prop leadingIcon: SxxwElementIconKind = SxxwElementIconKind.None;
  @Prop suffix: string = '';
  @Prop clearable: boolean = false;
  @Prop clearLabel: string = 'Clear';
  /** Optional local trailing action; an empty label preserves the original input layout. */
  @Prop actionLabel: string = '';
  @Prop actionIcon: SxxwElementIconKind = SxxwElementIconKind.Ellipsis;
  @Prop @Watch('updateDecoration') isDisabled: boolean = false;
  @Prop @Watch('updateDecoration') isReadOnly: boolean = false;
  @Prop @Watch('snapDecoration') reduceMotion: boolean = false;
  @Prop isSecure: boolean = false;
  @Prop @Watch('visibilityChanged') passwordVisible: boolean = false;
  @Prop showPasswordLabel: string = 'Show password';
  @Prop hidePasswordLabel: string = 'Hide password';
  @Prop submitKey: EnterKeyType = EnterKeyType.Done;
  @Prop @Watch('updateDecoration') style: SxxwElementStyle = new SxxwElementStyle();
  textController: TextInputController = new TextInputController();
  onSelectionChange: (start: number, end: number) => void = (_start: number, _end: number): void => {};
  onValueChange: (text: string) => void = (_text: string): void => {};
  /** Optional metadata hook; boolean/text P0 callbacks keep their existing behavior. */
  onEditingChange: (editing: SxxwTextEdit) => void = (_editing: SxxwTextEdit): void => {};
  onBeforeTextDelete: (value: DeleteValue) => boolean = (_value: DeleteValue): boolean => true;
  onBeforeTextKey: (event: KeyEvent) => boolean = (_event: KeyEvent): boolean => false;
  onFocusChange: (focused: boolean) => void = (_focused: boolean): void => {};
  onSubmitValue: (text: string) => void = (_text: string): void => {};
  onClear: () => void = (): void => {};
  onAction: () => void = (): void => {};
  onVisibilityChange: (visible: boolean) => void = (_visible: boolean): void => {};
  @State private inputFocused: boolean = false;
  private mounted: boolean = false;
  private selectionStart: number = 0;
  private selectionEnd: number = 0;
  private selectionRequest: number = 0;
  @State private presentedOutline: string = 'transparent';
  @State private presentedFill: string = 'transparent';
  @State private presentedRadius: number = 4;
  @State private presentedStepper: string = 'transparent';
  @State private presentedIcon: string = 'transparent';
  @State private presentedClear: string = 'transparent';
  @State private clearHovered: boolean = false;
  private decorationMotion: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  aboutToAppear(): void { this.mounted = true; this.decorationMotion = new SxxwMotion(this.getUIContext()); this.snapDecoration(); }
  aboutToDisappear(): void { this.mounted = false; this.selectionRequest++; this.decorationMotion?.dispose(); this.decorationMotion = undefined; }
  private snapDecoration(): void {
    this.decorationMotion?.stop(); this.presentedOutline = this.inputOutlineColor();
    this.presentedFill = this.style.background ?? elementRole(this.theme, SxxwComponentColorToken.inputFill);
    this.presentedRadius = this.style.radius ?? elementInputRadius(this.theme);
    this.presentedStepper = elementRole(this.theme, SxxwComponentColorToken.inputHint);
    this.presentedIcon = elementColor(this.theme, SxxwColorToken.contentSecondary);
    this.presentedClear = elementRole(this.theme, this.clearHovered ? SxxwComponentColorToken.inputClearHover : SxxwComponentColorToken.inputClear);
  }
  private updateDecoration(): void {
    if (this.decorationMotion === undefined || this.reduceMotion || !this.visible) { this.snapDecoration(); return; }
    const from: SxxwMotionColor = new SxxwMotionColor(this.presentedOutline);
    const to: SxxwMotionColor = new SxxwMotionColor(this.inputOutlineColor());
    const fromFill: SxxwMotionColor = new SxxwMotionColor(this.presentedFill);
    const toFill: SxxwMotionColor = new SxxwMotionColor(this.style.background ?? elementRole(this.theme, SxxwComponentColorToken.inputFill));
    const fromStepper: SxxwMotionColor = new SxxwMotionColor(this.presentedStepper);
    const toStepper: SxxwMotionColor = new SxxwMotionColor(elementRole(this.theme, SxxwComponentColorToken.inputHint));
    const fromIcon: SxxwMotionColor = new SxxwMotionColor(this.presentedIcon);
    const toIcon: SxxwMotionColor = new SxxwMotionColor(elementColor(this.theme, SxxwColorToken.contentSecondary));
    const fromClear: SxxwMotionColor = new SxxwMotionColor(this.presentedClear);
    const toClear: SxxwMotionColor = new SxxwMotionColor(elementRole(this.theme, this.clearHovered ? SxxwComponentColorToken.inputClearHover : SxxwComponentColorToken.inputClear));
    const radius: number = this.presentedRadius;
    const targetRadius: number = this.style.radius ?? elementInputRadius(this.theme);
    this.decorationMotion.run(120, (p: number): void => {
      const t: number = motionStandard(p); this.presentedOutline = from.towards(to, t); this.presentedFill = fromFill.towards(toFill, t);
      this.presentedStepper = fromStepper.towards(toStepper, t); this.presentedIcon = fromIcon.towards(toIcon, t);
      this.presentedClear = fromClear.towards(toClear, t);
      this.presentedRadius = motionLerp(radius, targetRadius, t);
    });
  }
  private visibilityChanged(): void {
    if (!this.mounted || !this.isSecure || this.isReadOnly || !this.inputFocused) { return; }
    const start: number = this.selectionStart;
    const end: number = this.selectionEnd;
    const text: string = this.value;
    const request: number = ++this.selectionRequest;
    // Native showPassword collapses selection. Restore after its render, without
    // rewriting text, stealing focus, or applying a stale restore after new edits.
    this.getUIContext().postFrameCallback(new SxxwInputFrameTask((): void => {
      if (this.mounted && this.inputFocused && this.isSecure && this.editable() && request === this.selectionRequest && text === this.value) {
        this.textController.setTextSelection(start, end);
      }
    }));
  }
  private readOnlyText(): string {
    if (this.value.length === 0) { return this.placeholder; }
    return this.isSecure && !this.passwordVisible ? '•'.repeat(this.value.length) : this.value;
  }
  private editable(): boolean { return !this.isDisabled && !this.isReadOnly; }
  private inputOutlineColor(): string {
    if (this.style.outline !== undefined) { return this.style.outline; }
    if (this.error.length > 0) { return elementColor(this.theme, SxxwColorToken.downNegative); }
    const focused: boolean = this.inputFocused && !this.isReadOnly;
    if (this.theme.appearance === SxxwAppearance.Light) {
      return focused ? elementRole(this.theme, SxxwComponentColorToken.inputValue) : 'transparent';
    }
    return elementColor(this.theme, focused ? SxxwColorToken.contentFaint : SxxwColorToken.borderPrimary);
  }
  build() {
    Column({ space: this.theme.scalar('spacing.s8') }) {
      if (this.label.length > 0) {
        Text(this.label).fontSize(this.theme.scalar('font.size.s12')).fontWeight(elementWeight(this.theme))
          .fontColor(elementRole(this.theme, SxxwComponentColorToken.inputLabel))
      }
      Row({ space: this.theme.scalar('spacing.s4') }) {
        if (this.leadingIcon !== SxxwElementIconKind.None) {
          SxxwElementIcon({ kind: this.leadingIcon, color: this.presentedStepper })
        }
        if (this.prefix.length > 0) {
          Text(this.prefix).fontSize(16).accessibilityLevel('no')
            .fontColor(this.presentedStepper)
        }
        if (this.isReadOnly) {
          Text(this.readOnlyText())
            .fontSize(this.style.fontSize ?? this.theme.scalar('font.size.s12')).fontWeight(elementWeight(this.theme))
            .fontColor(this.style.foreground ?? elementRole(this.theme, SxxwComponentColorToken.inputValue))
            .copyOption(this.isSecure && !this.passwordVisible ? CopyOptions.None : CopyOptions.InApp).layoutWeight(1).constraintSize({ minHeight: 40 })
            .accessibilityText(this.label.length > 0 ? `${this.label} ${this.readOnlyText()}` : this.readOnlyText()).enabled(!this.isDisabled)
        } else {
          TextInput({ text: this.value, placeholder: this.placeholder, controller: this.textController })
            .layoutWeight(1).constraintSize({ minHeight: 40 })
            .padding(0).backgroundColor('transparent')
            .fontSize(this.style.fontSize ?? this.theme.scalar('font.size.s12')).fontWeight(elementWeight(this.theme))
            .fontColor(this.style.foreground ?? elementRole(this.theme, SxxwComponentColorToken.inputValue))
            .placeholderColor(elementRole(this.theme, SxxwComponentColorToken.inputHint))
            .type(this.isSecure ? InputType.Password : InputType.Normal)
            .showPasswordIcon(false).showPassword(this.passwordVisible).enterKeyType(this.submitKey)
            .enabled(!this.isDisabled).accessibilityText(this.label.length > 0 ? this.label : this.placeholder)
            .onFocus((): void => { this.inputFocused = true; this.updateDecoration(); this.onFocusChange(true); })
            .onBlur((): void => { this.inputFocused = false; this.clearHovered = false; this.selectionRequest++; this.updateDecoration(); this.onFocusChange(false); })
            .onKeyPreIme((event: KeyEvent): boolean => this.editable() && this.onBeforeTextKey(event))
            .onWillDelete((value: DeleteValue): boolean => !this.editable() || this.onBeforeTextDelete(value))
            .onChange((text: string, preview?: PreviewText): void => {
              if (!this.editable()) { return; }
              this.onEditingChange(new SxxwTextEdit(text, this.selectionStart, this.selectionEnd,
                preview !== undefined && preview.value.length > 0 ? preview.offset : -1,
                preview !== undefined && preview.value.length > 0 ? preview.offset + preview.value.length : -1));
              if (text !== this.value) { this.selectionRequest++; this.onValueChange(text); }
            })
            .onTextSelectionChange((start: number, end: number): void => { this.selectionStart = start; this.selectionEnd = end; this.onSelectionChange(start, end); })
            .onSubmit((_key: EnterKeyType): void => { if (this.editable()) { this.onSubmitValue(this.value); } })
        }
        if (this.clearable && this.inputFocused && this.value.length > 0 && this.editable()) {
          SxxwIconButton({ theme: this.theme, icon: SxxwElementIconKind.Clear, iconSize: 14, visualHeight: 28, visualWidth: 48,
            label: this.clearLabel, preserveInputFocus: true, foreground: this.presentedClear, animateForeground: false, reduceMotion: this.reduceMotion,
            onAction: (): void => { if (this.editable() && this.value.length > 0) { this.clearHovered = false; this.updateDecoration(); this.onEditingChange(new SxxwTextEdit('', 0, 0)); this.onValueChange(''); this.onClear(); } } })
            .onHover((hover: boolean): void => { this.clearHovered = hover; this.updateDecoration(); })
        }
        if (this.suffix.length > 0) {
          Text(this.suffix).fontSize(this.theme.scalar('font.size.s12')).fontWeight(elementWeight(this.theme))
            .fontColor(elementRole(this.theme, SxxwComponentColorToken.inputLabel))
        }
        if (this.actionLabel.length > 0) {
          Row({ space: 0 }) {
            Rect().width(1).height(12).fill(elementColor(this.theme, SxxwColorToken.borderPrimary)).margin({ left: 8, right: 8 })
            SxxwIconButton({ theme: this.theme, icon: this.actionIcon, iconSize: 16, visualHeight: 28, visualWidth: 24,
              label: this.actionLabel, preserveInputFocus: true, transitionDuration: 120, isDisabled: !this.editable(), reduceMotion: this.reduceMotion,
              onAction: (): void => { if (this.editable()) { this.onAction(); } } })
          }.margin({ start: LengthMetrics.vp(-this.theme.scalar('spacing.s4')) })
        }
        if (this.isSecure) {
          SxxwIconButton({ theme: this.theme, icon: this.passwordVisible ? SxxwElementIconKind.EyeOff : SxxwElementIconKind.Eye,
            iconSize: 16, visualHeight: 28, visualWidth: 48,
            label: this.passwordVisible ? this.hidePasswordLabel : this.showPasswordLabel,
            preserveInputFocus: true, isDisabled: !this.editable(), foreground: this.presentedIcon, animateForeground: false, reduceMotion: this.reduceMotion,
            onAction: (): void => { if (this.editable()) { this.onVisibilityChange(!this.passwordVisible); } } })
        }
      }
      .padding({ left: this.style.padding ?? this.theme.scalar('spacing.s12'), right: this.style.padding ?? this.theme.scalar('spacing.s12') })
      .constraintSize({ minHeight: 40 }).width('100%')
      .backgroundColor(this.presentedFill)
      .borderRadius(this.presentedRadius)
      .border({ width: 1, color: this.presentedOutline })
      .opacity(this.isDisabled ? 0.5 : 1)
      if (this.error.length > 0 || this.hint.length > 0) {
        Text(this.error.length > 0 ? this.error : this.hint).fontSize(this.theme.scalar('font.size.s12')).fontWeight(elementWeight(this.theme))
          .fontColor(elementColor(this.theme, this.error.length > 0 ? SxxwColorToken.downNegative : SxxwColorToken.contentFaint))
      }
    }.alignItems(HorizontalAlign.Start).width('100%')
      .onVisibleAreaChange([0, 1], (_isExpanding: boolean, ratio: number): void => { const visible: boolean = ratio > 0; this.visible = visible; if (!visible) { this.snapDecoration(); } })
  }
}

@Component
export struct SxxwSearchInput {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop value: string = '';
  @Prop label: string = '';
  @Prop placeholder: string = '';
  @Prop isDisabled: boolean = false;
  @Prop isReadOnly: boolean = false;
  @Prop reduceMotion: boolean = false;
  @Prop clearLabel: string = 'Clear';
  onSelectionChange: (start: number, end: number) => void = (_start: number, _end: number): void => {};
  onValueChange: (text: string) => void = (_text: string): void => {};
  textController: TextInputController = new TextInputController();
  onSearch: (text: string) => void = (_text: string): void => {};
  onClear: () => void = (): void => {};
  build() {
    SxxwInput({ theme: this.theme, value: this.value, label: this.label, placeholder: this.placeholder,
      leadingIcon: SxxwElementIconKind.Search, clearable: true, clearLabel: this.clearLabel, isDisabled: this.isDisabled, isReadOnly: this.isReadOnly,
      reduceMotion: this.reduceMotion, textController: this.textController, onSelectionChange: this.onSelectionChange, submitKey: EnterKeyType.Search, onValueChange: this.onValueChange, onSubmitValue: this.onSearch, onClear: this.onClear })
  }
}

@Component
export struct SxxwSecureInput {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop value: string = '';
  @Prop label: string = '';
  @Prop placeholder: string = '';
  @Prop passwordVisible: boolean = false;
  @Prop isDisabled: boolean = false;
  @Prop isReadOnly: boolean = false;
  @Prop reduceMotion: boolean = false;
  @Prop showPasswordLabel: string = 'Show password';
  @Prop hidePasswordLabel: string = 'Hide password';
  onSelectionChange: (start: number, end: number) => void = (_start: number, _end: number): void => {};
  onValueChange: (text: string) => void = (_text: string): void => {};
  textController: TextInputController = new TextInputController();
  onVisibilityChange: (visible: boolean) => void = (_visible: boolean): void => {};
  build() {
    SxxwInput({ theme: this.theme, value: this.value, label: this.label, placeholder: this.placeholder,
      isSecure: true, passwordVisible: this.passwordVisible, isDisabled: this.isDisabled, isReadOnly: this.isReadOnly,
      showPasswordLabel: this.showPasswordLabel, hidePasswordLabel: this.hidePasswordLabel,
      reduceMotion: this.reduceMotion, textController: this.textController, onSelectionChange: this.onSelectionChange,
      onValueChange: this.onValueChange, onVisibilityChange: this.onVisibilityChange })
  }
}
