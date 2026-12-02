import { SxxwColorToken, SxxwTheme, SxxwTypography, SxxwTypographyRole } from '@sxxw/theme';
import { SxxwElementOption, sxxwOptionRenderKey, validateSxxwOptions } from './ElementModels';
import { elementWeight, elementColor } from './ElementStyle';
import { SxxwElementIconKind } from './ElementIcons';
import { SxxwIconButton } from './ElementActions';
import { motionAfterFrame, SxxwMotion, SxxwMotionColor } from './ElementMotion';
import { motionEaseOut, motionLerp, SxxwMotionRect } from './ElementMotionMath';

@Component
export struct SxxwAppBar {
  @Prop reduceMotion: boolean = false;
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop title: string = '';
  @Prop leadingGlyph: string = '';
  @Prop leadingIcon: SxxwElementIconKind = SxxwElementIconKind.None;
  @Prop leadingLabel: string = '';
  onLeading: () => void = (): void => {};
  @BuilderParam actions: () => void = this.empty;
  @BuilderParam bottom: () => void = this.empty;
  @Builder private empty() { Column() {} }
  build() {
    Column() {
      Row({ space: this.theme.scalar('spacing.s8') }) {
        if (this.leadingGlyph.length > 0 || this.leadingIcon !== SxxwElementIconKind.None) {
          SxxwIconButton({ theme: this.theme, reduceMotion: this.reduceMotion, glyph: this.leadingGlyph, icon: this.leadingIcon === SxxwElementIconKind.None ? SxxwElementIconKind.Glyph : this.leadingIcon, label: this.leadingLabel, onAction: this.onLeading })
        }
        Text(this.title).fontSize(this.theme.scalar('font.size.s20')).fontWeight(elementWeight(this.theme, true))
          .fontColor(elementColor(this.theme, SxxwColorToken.contentPrimary)).layoutWeight(1)
        this.actions()
      }.width('100%').constraintSize({ minHeight: 56 })
      this.bottom()
    }.width('100%').backgroundColor(elementColor(this.theme, SxxwColorToken.backgroundPage))
  }
}

/** Reactive label context; use $$ unchanged when forwarding a custom builder. */
export interface SxxwTabBarContent {
  option: SxxwElementOption;
  theme: SxxwTheme;
  foreground: string;
  selected: boolean;
  focused: boolean;
  disabled: boolean;
  fontSize: number;
  fontWeight: number;
  iconSize: number;
}

@Component
struct SxxwTabItem {
  @Prop @Watch('updatePaint') theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('updatePaint') options: SxxwElementOption[] = [];
  @Prop itemId: string = '';
  @Prop @Watch('updatePaint') selected: boolean = false;
  @Prop @Watch('updatePaint') disabled: boolean = false;
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @Prop fillWidth: boolean = false;
  @Prop selectedLabel: string = 'Selected';
  semanticName: (option: SxxwElementOption) => string = (option: SxxwElementOption): string => option.label;
  onActivate: (option: SxxwElementOption) => void = (_option: SxxwElementOption): void => {};
  onFocused: () => void = (): void => {};
  @BuilderParam label: ($$: SxxwTabBarContent) => void = this.empty;
  @State private focused: boolean = false;
  @State private foreground: string = 'transparent';
  @State private line: string = 'transparent';
  @State private focusLine: string = 'transparent';
  private motion: SxxwMotion | undefined = undefined;
  private visible: boolean = true;
  @Builder private empty($$: SxxwTabBarContent) { Text($$.option.label).fontColor($$.foreground) }
  private option(): SxxwElementOption { return this.options.find((option: SxxwElementOption): boolean => option.id === this.itemId) ?? new SxxwElementOption(this.itemId, ''); }
  private inactive(): boolean { return this.disabled || this.option().disabled; }
  private targetForeground(): string { return elementColor(this.theme, this.inactive() ? SxxwColorToken.contentDisabled : this.selected ? SxxwColorToken.contentPrimary : SxxwColorToken.contentSecondary); }
  private targetLine(): string { return this.selected ? elementColor(this.theme, this.inactive() ? SxxwColorToken.contentDisabled : SxxwColorToken.brandDefault) : 'transparent'; }
  private targetFocus(): string { return this.focused && !this.inactive() ? elementColor(this.theme, SxxwColorToken.brandDefault) : 'transparent'; }
  aboutToAppear(): void { this.motion = new SxxwMotion(this.getUIContext()); this.snap(); }
  aboutToDisappear(): void { this.motion?.dispose(); this.motion = undefined; }
  private snap(): void { this.motion?.stop(); this.foreground = this.targetForeground(); this.line = this.targetLine(); this.focusLine = this.targetFocus(); }
  private updatePaint(): void {
    if (this.motion === undefined || this.reduceMotion || !this.visible) { this.snap(); return; }
    const fromForeground: SxxwMotionColor = new SxxwMotionColor(this.foreground);
    const fromLine: SxxwMotionColor = new SxxwMotionColor(this.line);
    const fromFocus: SxxwMotionColor = new SxxwMotionColor(this.focusLine);
    const foreground: SxxwMotionColor = new SxxwMotionColor(this.targetForeground());
    const line: SxxwMotionColor = new SxxwMotionColor(this.targetLine());
    const focus: SxxwMotionColor = new SxxwMotionColor(this.targetFocus());
    this.motion.run(120, (p: number): void => {
      const eased: number = motionEaseOut(p);
      this.foreground = fromForeground.towards(foreground, eased); this.line = fromLine.towards(line, eased); this.focusLine = fromFocus.towards(focus, eased);
    });
  }
  build() {
    Button({ type: ButtonType.Normal }) {
      Column() {
        this.label({ option: this.option(), theme: this.theme, foreground: this.foreground, selected: this.selected, focused: this.focused,
          disabled: this.inactive(), fontSize: new SxxwTypography(this.theme, SxxwTypographyRole.LabelLarge).sizeFp,
          fontWeight: new SxxwTypography(this.theme, SxxwTypographyRole.LabelLarge).weight, iconSize: this.theme.scalar('control.iconSize') })
      }.padding({ left: 16, right: 16, top: 8, bottom: 8 }).width(this.fillWidth ? '100%' : undefined)
        .border({ width: { bottom: 2 }, color: this.line }).constraintSize({ minHeight: 48, minWidth: 48 })
    }.width(this.fillWidth ? '100%' : undefined).backgroundColor('transparent').padding(0).enabled(!this.inactive())
      .outline({ width: 2, color: this.focusLine, radius: 0 })
      .accessibilityText(this.semanticName(this.option())).accessibilityDescription(this.selected ? this.selectedLabel : '')
      .onFocus((): void => { this.focused = true; this.updatePaint(); this.onFocused(); })
      .onBlur((): void => { this.focused = false; this.updatePaint(); })
      .onClick((): void => { if (!this.inactive()) { this.onActivate(this.option()); } })
      .onVisibleAreaChange([0, 1], (_expanding: boolean, ratio: number): void => { this.visible = ratio > 0; if (!this.visible) { this.snap(); } })
  }
}

@Component
export struct SxxwTabBar {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop @Watch('optionsChanged') options: SxxwElementOption[] = [];
  @Prop @Watch('valueChanged') value: string = '';
  @Prop @Watch('snap') reduceMotion: boolean = false;
  @Prop selectedLabel: string = 'Selected';
  @Prop semanticLabel: string = '';
  @Prop isDisabled: boolean = false;
  @Prop showDivider: boolean = true;
  @Prop @Watch('layoutChanged') equalWidth: boolean = false;
  onSelect: (option: SxxwElementOption) => void = (_option: SxxwElementOption): void => {};
  onReselect: (option: SxxwElementOption) => void = (_option: SxxwElementOption): void => {};
  semanticName: (option: SxxwElementOption) => string = (option: SxxwElementOption): string => option.label;
  @BuilderParam label: ($$: SxxwTabBarContent) => void = this.defaultLabel;
  private reveal: SxxwMotion | undefined = undefined;
  private scroller: Scroller = new Scroller();
  private areas: Map<string, SxxwMotionRect> = new Map<string, SxxwMotionRect>();
  private viewportWidth: number = 0;
  private contentWidth: number = 0;
  private revealTarget: number | undefined = undefined;
  private revealRequest: number = 0;
  private mounted: boolean = false;
  private visible: boolean = true;
  @Builder private defaultLabel($$: SxxwTabBarContent) {
    Text($$.option.label).fontSize($$.fontSize).fontWeight($$.fontWeight).fontColor($$.foreground)
      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
  }
  aboutToAppear(): void { validateSxxwOptions(this.options); this.mounted = true; this.reveal = new SxxwMotion(this.getUIContext()); }
  aboutToDisappear(): void { this.mounted = false; this.revealRequest++; this.reveal?.dispose(); }
  private snap(): void {
    this.reveal?.stop();
    if (this.mounted && this.visible && !this.equalWidth && this.revealTarget !== undefined) {
      this.scroller.scrollTo({ xOffset: this.revealTarget, yOffset: 0, animation: false }); this.revealTarget = undefined;
    }
  }
  private optionsChanged(): void {
    validateSxxwOptions(this.options); this.reveal?.stop(); this.revealTarget = undefined;
    const ids: Set<string> = new Set<string>(); this.options.forEach((option: SxxwElementOption): void => { ids.add(option.id); });
    Array.from(this.areas.keys()).forEach((id: string): void => { if (!ids.has(id)) { this.areas.delete(id); } }); this.requestReveal();
  }
  private valueChanged(): void { this.reveal?.stop(); this.revealTarget = undefined; this.requestReveal(); }
  private layoutChanged(): void { this.reveal?.stop(); this.revealTarget = undefined; this.requestReveal(); }
  private recordArea(id: string, area: Area): void {
    const next: SxxwMotionRect = new SxxwMotionRect(Number.parseFloat(String(area.position.x)), Number.parseFloat(String(area.position.y)),
      Number.parseFloat(String(area.width)), Number.parseFloat(String(area.height)));
    const old: SxxwMotionRect | undefined = this.areas.get(id);
    if (old === undefined || !old.same(next)) { this.areas.set(id, next); if (id === this.value) { this.requestReveal(); } }
  }
  private requestReveal(id: string = this.value): void {
    const request: number = ++this.revealRequest;
    if (!this.mounted || this.equalWidth || !this.visible) { return; }
    motionAfterFrame(this.getUIContext(), (): void => {
      if (!this.mounted || !this.visible || this.equalWidth || request !== this.revealRequest || this.viewportWidth <= 0) { return; }
      const area: SxxwMotionRect | undefined = this.areas.get(id);
      if (area === undefined || !this.options.some((option: SxxwElementOption): boolean => option.id === id)) { return; }
      const current: number = this.scroller.currentOffset().xOffset;
      if (current <= area.x + 0.5 && current + this.viewportWidth >= area.x + area.width - 0.5) { return; }
      const target: number = Math.max(0, Math.min(this.contentWidth - this.viewportWidth, area.x + area.width / 2 - this.viewportWidth / 2));
      this.revealTarget = target;
      if (this.reduceMotion || this.reveal === undefined) { this.scroller.scrollTo({ xOffset: target, yOffset: 0, animation: false }); this.revealTarget = undefined; return; }
      this.reveal.run(160, (p: number): void => { this.scroller.scrollTo({ xOffset: motionLerp(current, target, motionEaseOut(p)), yOffset: 0, animation: false }); }, (): void => { this.revealTarget = undefined; });
    });
  }
  @Builder private tabs() {
    ForEach(this.options, (option: SxxwElementOption) => {
      SxxwTabItem({ theme: this.theme, options: this.options, itemId: option.id, selected: this.value === option.id, disabled: this.isDisabled,
        fillWidth: this.equalWidth, selectedLabel: this.selectedLabel, reduceMotion: this.reduceMotion, semanticName: this.semanticName,
        label: this.label,
        onFocused: (): void => { this.requestReveal(option.id); },
        onActivate: (current: SxxwElementOption): void => { if (current.id === this.value) { this.onReselect(current); } else { this.onSelect(current); } } })
        .layoutWeight(this.equalWidth ? 1 : 0).onAreaChange((_old: Area, area: Area): void => { this.recordArea(option.id, area); })
    }, (option: SxxwElementOption): string => option.id)
  }
  build() {
    if (this.options.length > 0) {
      Column() {
        if (this.equalWidth) { Row() { this.tabs() }.width('100%') }
        else {
          Scroll(this.scroller) {
            Row() { this.tabs() }.onAreaChange((_old: Area, area: Area): void => {
              const width: number = Number.parseFloat(String(area.width));
              if (Math.abs(width - this.contentWidth) > 0.01) { this.contentWidth = width; this.requestReveal(); }
            })
          }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%')
            .onAreaChange((_old: Area, area: Area): void => {
              const width: number = Number.parseFloat(String(area.width));
              if (Math.abs(width - this.viewportWidth) > 0.01) { this.viewportWidth = width; this.requestReveal(); }
            })
            .onTouch((event: TouchEvent): void => { if (event.type === TouchType.Down) { this.revealRequest++; this.reveal?.stop(); this.revealTarget = undefined; } })
        }
      }.width('100%').border({ width: { bottom: this.showDivider ? 1 : 0 }, color: elementColor(this.theme, SxxwColorToken.borderSecondary) })
        .accessibilityDescription(this.semanticLabel)
        .onVisibleAreaChange([0, 1], (_expanding: boolean, ratio: number): void => {
          const visible: boolean = ratio > 0; if (this.visible === visible) { return; } this.visible = visible;
          if (!visible) { this.revealRequest++; this.revealTarget = undefined; this.reveal?.stop(); } else { this.requestReveal(); }
        })
    }
  }
}
