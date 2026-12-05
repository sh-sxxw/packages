import { SxxwAppearance, SxxwTheme, SxxwColorToken, SxxwThemeConfig, SxxwThemeController, SxxwThemeMode, SxxwThemeContent, SxxwThemeScope } from '@sxxw/theme';
import { SxxwButton, SxxwButtonVariant, SxxwElementSize, SxxwIconButton, SxxwElementIconKind, SxxwAppBar, SxxwCheckbox, SxxwInput,
  SxxwRadioGroup, SxxwMixedCheckbox, SxxwCheckState, SxxwSlider, SxxwSliderConfiguration,
  SxxwCivilDate, SxxwCivilDateRange, SxxwDateRangeDraft, SxxwDateConstraints, SxxwDatePicker, SxxwDateRangePicker,
  SxxwPopover, SxxwPopoverContent, SxxwTooltip, SxxwPopoverPlacement, SxxwPresentationSession, SxxwPresentationResult, SxxwDismissReason,
  SxxwDeterminateProgress, SxxwProgressShape, SxxwCountBadge, SxxwDotBadge,
  SxxwNumberInput, SxxwNumberFormatOptions, SxxwInputPair, SxxwInputAction, SxxwElementOption } from '@sxxw/elements';
import { ElementsPreviewCard } from './ElementsPreviewCard';
import { ElementsMotionProbe } from './ElementsMotionProbe';

const sameSignSliderMinimum: number = -Number.MAX_VALUE;
const sameSignSliderMaximum: number = -Number.MAX_VALUE / 2;
const sameSignSliderStep: number = Number.MAX_VALUE / 8;

function sliderValueBits(value: number): string {
  const bits: DataView = new DataView(new ArrayBuffer(8));
  bits.setFloat64(0, value, false);
  const high: string = bits.getUint32(0, false).toString(16).padStart(8, '0');
  const low: string = bits.getUint32(4, false).toString(16).padStart(8, '0');
  return `f64:${high}${low}`;
}

@Builder
function p1PopoverContent($$: SxxwPopoverContent) {
  P1PopoverForm({ theme: $$.theme, session: $$.session, message: $$.message, availableWidth: $$.maxContentWidth ?? 256 })
}

@Component
struct P1PopoverForm {
  @Prop theme: SxxwTheme = new SxxwTheme();
  @Prop message: string = '';
  @Prop availableWidth: number = 256;
  session: SxxwPresentationSession = new SxxwPresentationSession();
  @State private text: string = '';
  build() {
  Column({ space: 12 }) {
    Text('可交互弹出内容').fontSize(12).fontColor(this.theme.color(SxxwColorToken.contentPrimary).toRGBA())
    SxxwInput({ theme: this.theme, value: this.text, label: '弹层输入', placeholder: '输入保留', onValueChange: (value: string): void => { this.text = value; } }).id('p1-popup-input')
    SxxwButton({ theme: this.theme, label: '完成选择', onAction: (): void => { this.session.action('done'); } })
  }.width(Math.min(256, Math.max(0, this.availableWidth))).alignItems(HorizontalAlign.Start)
  }
}

@Entry
@Component
struct ElementsP1 {
  private controller: SxxwThemeController = new SxxwThemeController(new SxxwThemeConfig(SxxwThemeMode.Light));
  // Local builders create nodes owned by this page; keep their observed input on the same View.
  @State private previewTheme: SxxwTheme = this.controller.theme;
  private themeObserver: (() => void) | undefined = undefined;
  private popover: SxxwPresentationSession = new SxxwPresentationSession();
  private tooltip: SxxwPresentationSession = new SxxwPresentationSession();
  private dateSession: SxxwPresentationSession = new SxxwPresentationSession();
  private rangeSession: SxxwPresentationSession = new SxxwPresentationSession();
  private inlineDateSession: SxxwPresentationSession = new SxxwPresentationSession();
  private inlineRangeSession: SxxwPresentationSession = new SxxwPresentationSession();
  private numberController: TextInputController = new TextInputController();
  private firstController: TextInputController = new TextInputController();
  private secondController: TextInputController = new TextInputController();
  private actionController: TextInputController = new TextInputController();
  private calendarInitialMonth: SxxwCivilDate = new SxxwCivilDate(2026, 12, 1);
  private calendarWeekLabels: string[] = ['一', '二', '三', '四', '五', '六', '日'];
  private calendarRulesKey: string = '';
  private calendarRules: SxxwDateConstraints = new SxxwDateConstraints();
  private scroller: Scroller = new Scroller();
  private probe: ElementsMotionProbe | undefined = undefined;
  private dateObserver: (() => void) | undefined = undefined;
  private reopenDate: boolean = false;
  private reopenedSequence: number = -1;
  private items: SxxwElementOption[] = [
    new SxxwElementOption('radio', 'Radio 单选'), new SxxwElementOption('mixed', 'MixedCheckbox 三态'),
    new SxxwElementOption('slider', 'Slider 滑杆'), new SxxwElementOption('date', 'DatePicker 单日日期'),
    new SxxwElementOption('range', 'DateRangePicker 日期区间'), new SxxwElementOption('popover', 'Popup / Popover 锚定面板'),
    new SxxwElementOption('tooltip', 'Tooltip 提示'), new SxxwElementOption('progress', 'Progress 进度'),
    new SxxwElementOption('count', 'Count / Dot 角标'), new SxxwElementOption('input', 'Input 输入组合')
  ];
  @State private category: string = '';
  @State private reduceMotion: boolean = false;
  @State private disabled: boolean = false;
  @State private accept: boolean = true;
  @State private radio: string = 'first';
  @State private options: SxxwElementOption[] = [new SxxwElementOption('first', '选项一'), new SxxwElementOption('second', '选项二'), new SxxwElementOption('disabled', '禁用项', true)];
  @State private mixed: SxxwCheckState = SxxwCheckState.Mixed;
  @State private slider: number = 3;
  @State private discrete: boolean = true;
  @State private wideSlider: boolean = false;
  @State private wideSliderStep: boolean = false;
  @State private sameSignSlider: boolean = false;
  @State private starts: number = 0;
  @State private changes: number = 0;
  @State private ends: number = 0;
  @State private cancels: number = 0;
  @State private selectedDate: SxxwCivilDate | undefined = new SxxwCivilDate(2026, 12, 3);
  @State private selectedRange: SxxwCivilDateRange | undefined = new SxxwCivilDateRange(new SxxwCivilDate(2026, 12, 3), new SxxwCivilDate(2026, 12, 5));
  @State private restrictDates: boolean = false;
  @State private disableCurrent: boolean = false;
  private appearanceOnDraft: boolean = false;
  private restrictOnDraft: boolean = false;
  @State private draftPreview: string = '尚未编辑';
  @State private draftEvents: number = 0;
  @State private progress: number = 0.25;
  @State private indeterminate: boolean = false;
  @State private count: number = 120;
  @State private showZero: boolean = false;
  @State private showDot: boolean = true;
  @State private actionCount: number = 0;
  @State private number: string = '1234.50';
  @State private swappedSeparators: boolean = false;
  @State private first: string = '';
  @State private second: string = '';
  @State private actionText: string = '局部动作不改文本';
  @State private narrowPair: boolean = false;
  @State private readOnly: boolean = false;
  @State private result: string = '尚未操作';
  aboutToAppear(): void {
    this.previewTheme = this.controller.theme;
    this.themeObserver = this.controller.subscribe((): void => { this.previewTheme = this.controller.theme; });
    this.dateObserver = this.dateSession.subscribe((): void => {
      if (this.reopenDate && !this.dateSession.isPresented && !this.dateSession.isClosing && this.reopenedSequence !== this.dateSession.presentationSequence) {
        this.reopenDate = false; this.reopenedSequence = this.dateSession.presentationSequence; this.dateSession.open();
      }
    });
  }
  aboutToDisappear(): void { this.probe?.stop(); this.probe = undefined; this.dateObserver?.(); this.dateObserver = undefined; this.popover.cancel(SxxwDismissReason.Unmounted); this.tooltip.cancel(SxxwDismissReason.Unmounted); this.dateSession.cancel(SxxwDismissReason.Unmounted); this.rangeSession.cancel(SxxwDismissReason.Unmounted); this.themeObserver?.(); this.themeObserver = undefined; this.controller.dispose(); }
  private title(): string { return this.items.find((item: SxxwElementOption): boolean => item.id === this.category)?.label ?? 'P1 通用控件'; }
  private activate(category: string): void { this.probe?.stop(); this.result = '尚未操作'; this.category = category; this.starts = 0; this.changes = 0; this.ends = 0; this.cancels = 0; this.draftEvents = 0; this.draftPreview = '尚未编辑'; this.appearanceOnDraft = false; this.restrictOnDraft = false; this.scroller.scrollTo({ xOffset: 0, yOffset: 0 }); }
  private previewDraft(snapshot: string): void {
    this.draftPreview = snapshot; this.draftEvents++;
    if (this.appearanceOnDraft) { this.appearanceOnDraft = false; this.controller.setMode(this.controller.theme.appearance === SxxwAppearance.Dark ? SxxwThemeMode.Light : SxxwThemeMode.Dark); }
    if (this.restrictOnDraft) { this.restrictOnDraft = false; this.restrictDates = true; }
  }
  private motion(mode: string): void {
    if (this.probe === undefined) { this.probe = new ElementsMotionProbe(this.getUIContext(), 'p1-motion-target-', 'elements-p1-motion-trace.json', true); }
    if (mode === 'waiting' || mode === 'waiting-reduce') { this.indeterminate = true; this.reduceMotion = false; }
    if (mode === 'reduce') { this.reduceMotion = false; }
    if (this.category === 'progress' && mode !== 'waiting' && mode !== 'waiting-reduce') { this.indeterminate = false; }
    this.probe.start(this.category, mode, mode === 'normal' || mode === 'waiting' ? undefined : (): void => { if (mode === 'reduce' || mode === 'waiting-reduce') { this.reduceMotion = true; } else { this.flipTarget(); } });
    if (mode !== 'waiting' && mode !== 'waiting-reduce') { this.flipTarget(); }
  }
  private flipTarget(): void {
    if (this.category === 'mixed') { this.mixed = this.mixed === SxxwCheckState.Unchecked ? SxxwCheckState.Checked : SxxwCheckState.Unchecked; }
    else if (this.category === 'slider') { this.slider = this.slider === 10 ? 0 : 10; }
    else if (this.category === 'progress') { this.progress = this.progress === 0.8 ? 0.2 : 0.8; }
    else if (this.category === 'date') { if (this.dateSession.isPresented) { this.dateSession.cancel(SxxwDismissReason.Programmatic); } else if (!this.dateSession.isClosing) { this.dateSession.open(); } }
    else if (this.category === 'range') { if (this.rangeSession.isPresented) { this.rangeSession.cancel(SxxwDismissReason.Programmatic); } else if (!this.rangeSession.isClosing) { this.rangeSession.open(); } }
  }
  private rules(): SxxwDateConstraints {
    const disabledKey: string = this.disableCurrent ? this.selectedDate?.key ?? '' : '';
    const key: string = `${this.restrictDates}/${this.disableCurrent}/${disabledKey}`;
    if (key !== this.calendarRulesKey) {
      this.calendarRulesKey = key;
      this.calendarRules = new SxxwDateConstraints(this.restrictDates ? new SxxwCivilDate(2026, 12, 20) : new SxxwCivilDate(2026, 11, 1), new SxxwCivilDate(2027, 2, 28), this.disableCurrent && this.selectedDate !== undefined ? [new SxxwCivilDate(2026, 12, 10), this.selectedDate] : [new SxxwCivilDate(2026, 12, 10)]);
    }
    return this.calendarRules;
  }
  private pageTitle(): string {
    if (this.category === 'radio') { return '单选组'; }
    if (this.category === 'mixed') { return '三态复选框'; }
    if (this.category === 'slider') { return '滑杆'; }
    if (this.category === 'date') { return '日期选择'; }
    if (this.category === 'range') { return '日期区间'; }
    if (this.category === 'popover') { return '弹出层'; }
    if (this.category === 'tooltip') { return '文字提示'; }
    if (this.category === 'progress') { return '确定与线形进度'; }
    if (this.category === 'count') { return '计数与圆点角标'; }
    if (this.category === 'input') { return '数字串与双输入组合'; }
    return 'P1 通用控件';
  }
  private pageDetail(): string {
    if (['radio', 'mixed', 'slider'].includes(this.category)) { return 'P1受控选择、程序同步、拒绝回读和参考动效。'; }
    if (['date', 'range'].includes(this.category)) { return '严格纯日期、选择草稿、确认取消和禁用边界。'; }
    if (['popover', 'tooltip'].includes(this.category)) { return '同一局部锚定底层，触屏可用、限高滚动和关闭清理。'; }
    if (this.category === 'input') { return '稳定原生编辑对象，规范字符串和独立输入组合。'; }
    return '复用theme的新通用展示能力，不内建业务状态。';
  }
  @Builder private radioPreview() {
    SxxwRadioGroup({ theme: this.previewTheme, options: this.options, value: this.radio, label: '示例单选组', selectedLabel: '已选择', isDisabled: this.disabled, reduceMotion: this.reduceMotion,
      onSelect: (option: SxxwElementOption): void => { this.changes++; if (this.accept) { this.radio = option.id; } this.result = `选择 ${option.label}，宿主${this.accept ? '接受' : '拒绝'}`; },
      onReselect: (option: SxxwElementOption): void => { this.ends++; this.result = `再次选择 ${option.label}`; } }).id('p1-radio')
  }
  @Builder private mixedPreview() {
    SxxwMixedCheckbox({ theme: this.previewTheme, value: this.mixed, label: '三态选项', uncheckedLabel: '未选', checkedLabel: '已选', mixedLabel: '混合', isDisabled: this.disabled, reduceMotion: this.reduceMotion,
      onValueChange: (value: SxxwCheckState): void => { this.changes++; if (this.accept) { this.mixed = value; } this.result = `三态 ${value}`; } }).id('p1-motion-target-mixed')
    SxxwMixedCheckbox({ theme: this.previewTheme, value: SxxwCheckState.Mixed, label: '禁用混合态', mixedLabel: '混合', isDisabled: true, reduceMotion: this.reduceMotion })
  }
  private sliderConfiguration(): SxxwSliderConfiguration {
    if (this.sameSignSlider) { return new SxxwSliderConfiguration(sameSignSliderMinimum, sameSignSliderMaximum, sameSignSliderStep); }
    if (this.wideSlider) { return new SxxwSliderConfiguration(this.wideSliderStep ? -1e16 : -1e20, 1, this.wideSliderStep ? 3 : undefined); }
    return new SxxwSliderConfiguration(0, 10, this.discrete ? 3 : undefined);
  }
  @Builder private sliderPreview() {
    SxxwSlider({ theme: this.previewTheme, value: this.slider, configuration: this.sliderConfiguration(),
      label: 'P1滑杆', labels: this.sameSignSlider ? ['最小刻度', '最大刻度'] : this.wideSlider ? [this.wideSliderStep ? '−10¹⁶' : '−10²⁰', '1'] : ['0', '2.5', '5', '7.5', '10'], reduceMotion: this.reduceMotion, isDisabled: this.disabled,
      onStart: (_value: number): void => { this.starts++; }, onValueChange: (value: number): void => { this.changes++; if (this.accept) { this.slider = value; } },
      onEnd: (_value: number): void => { this.ends++; }, onCancel: (_value: number): void => { this.cancels++; } }).id('p1-motion-target-slider')
  }
  @Builder private datePreview(inline: boolean = false) {
    if (this.category === 'date') {
      SxxwDatePicker({ theme: this.previewTheme, value: this.selectedDate, inline: inline, constraints: this.rules(), initialMonth: this.calendarInitialMonth, label: '单日日期选择', placeholder: '选择日期', confirmLabel: '确认日期', cancelLabel: inline ? '取消草稿' : '取消日期', weekLabels: this.calendarWeekLabels, previousMonthLabel: '上个月', nextMonthLabel: '下个月',
        session: inline ? this.inlineDateSession : this.dateSession, isDisabled: this.disabled, reduceMotion: this.reduceMotion,
        onDraftChange: (date: SxxwCivilDate): void => { this.previewDraft(date.key); },
        onConfirm: (date: SxxwCivilDate): void => { this.changes++; if (this.accept) { this.selectedDate = date; } this.result = `确认 ${date.key}，宿主${this.accept ? '接受' : '拒绝'}`; },
        onCancel: (_reason: SxxwDismissReason): void => { this.cancels++; this.result = '取消，保留已提交日期'; } }).id(inline ? 'p1-inline-date' : 'p1-motion-target-date')
    } else {
      SxxwDateRangePicker({ theme: this.previewTheme, value: this.selectedRange, inline: inline, constraints: this.rules(), initialMonth: this.calendarInitialMonth, label: '日期区间选择', placeholder: '选择日期区间', confirmLabel: '确认区间', cancelLabel: inline ? '取消草稿' : '取消区间', weekLabels: this.calendarWeekLabels, previousMonthLabel: '上个月', nextMonthLabel: '下个月',
        session: inline ? this.inlineRangeSession : this.rangeSession, isDisabled: this.disabled, reduceMotion: this.reduceMotion,
        onDraftChange: (range: SxxwDateRangeDraft): void => { this.previewDraft(`${range.start?.key ?? '—'} / ${range.end?.key ?? '—'}`); },
        onConfirm: (range: SxxwCivilDateRange): void => { this.changes++; if (this.accept) { this.selectedRange = range; } this.result = `确认 ${range.start.key} / ${range.end.key}`; },
        onCancel: (_reason: SxxwDismissReason): void => { this.cancels++; this.result = '取消，保留已提交区间'; } }).id(inline ? 'p1-inline-range' : 'p1-motion-target-range')
    }
  }
  @Builder private popupTrigger() { SxxwButton({ theme: this.previewTheme, label: '打开弹出层', variant: SxxwButtonVariant.Outlined }) }
  @Builder private tooltipTrigger() { SxxwButton({ theme: this.previewTheme, label: '查看说明', variant: SxxwButtonVariant.Outlined }) }
  @Builder private popupPreview() {
    if (this.category === 'popover') {
      SxxwPopover({ theme: this.previewTheme, session: this.popover, label: '可交互弹出内容', message: '可交互弹出内容', isDisabled: this.disabled,
        placement: SxxwPopoverPlacement.Above, trigger: (): void => { this.popupTrigger(); }, content: p1PopoverContent }).id('p1-popover')
    } else {
      SxxwTooltip({ theme: this.previewTheme, session: this.tooltip, label: '查看控件说明', message: '这是通用文字提示，沿用Popup的同一锚定底层。', isDisabled: this.disabled,
        trigger: (): void => { this.tooltipTrigger(); } }).id('p1-tooltip')
    }
  }
  @Builder private progressPreview() {
    Column({ space: 12 }) {
      SxxwDeterminateProgress({ theme: this.previewTheme, value: this.indeterminate ? undefined : this.progress, label: '线形进度', isActive: !this.disabled, reduceMotion: this.reduceMotion }).id('p1-motion-target-progress')
      SxxwDeterminateProgress({ theme: this.previewTheme, value: this.indeterminate ? undefined : this.progress, label: '圆形进度', shape: SxxwProgressShape.Circular, diameter: 24, isActive: !this.disabled, reduceMotion: this.reduceMotion }).id('p1-progress-ring')
      Text(this.indeterminate ? '不定等待，不显示百分比' : `宿主进度：${Math.round(this.progress * 100)}%`).fontSize(14).fontColor(this.previewTheme.color(SxxwColorToken.contentPrimary).toRGBA())
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
  @Builder private countPreview() {
    Row({ space: 16 }) {
      SxxwCountBadge({ theme: this.previewTheme, count: this.count, cap: 99, showZero: this.showZero, label: `${this.count}条示例更新` }).id('p1-count')
      SxxwDotBadge({ theme: this.previewTheme, label: '有示例更新', visible: this.showDot }).id('p1-dot')
      Text('宿主内容继续可操作').fontSize(14).fontColor(this.previewTheme.color(SxxwColorToken.contentPrimary).toRGBA())
    }
  }
  @Builder private numberPreview() {
    SxxwNumberInput({ theme: this.previewTheme, value: this.number, label: '规范数字串', placeholder: '', clearLabel: '清除数字串', actionLabel: '填入示例',
      onAction: (): void => { this.number = '9876543.2100'; this.actionCount++; this.result = '填入示例，文本由宿主更新'; },
      format: new SxxwNumberFormatOptions(this.swappedSeparators ? '.' : ',', this.swappedSeparators ? ',' : '.'), isDisabled: this.disabled, isReadOnly: this.readOnly, reduceMotion: this.reduceMotion, textController: this.numberController,
      onValueChange: (value: string): void => { this.changes++; if (this.accept) { this.number = value; } } }).id('p1-number-input')
  }
  @Builder private pairPreview() {
    SxxwInputPair({ theme: this.previewTheme, firstValue: this.first, secondValue: this.second, firstLabel: '第一输入', secondLabel: '第二输入', firstController: this.firstController, secondController: this.secondController,
      isDisabled: this.disabled, isReadOnly: this.readOnly, reduceMotion: this.reduceMotion,
      onFirstValueChange: (value: string): void => { if (this.accept) { this.first = value; } }, onSecondValueChange: (value: string): void => { if (this.accept) { this.second = value; } } })
      .width(this.narrowPair ? 260 : '100%').id('p1-input-pair')
  }
  @Builder private firstCard() {
    if (this.category === 'radio') { ElementsPreviewCard({ theme: this.previewTheme, caption: '单选与重选独立，程序更新无用户事件', content: (): void => { this.radioPreview(); } }) }
    else if (this.category === 'mixed') { ElementsPreviewCard({ theme: this.previewTheme, caption: '未选 → 选中 → 混合 → 未选；禁用项不回调', content: (): void => { this.mixedPreview(); } }) }
    else if (this.category === 'slider') { ElementsPreviewCard({ theme: this.previewTheme, caption: '0/3/6/9/10 网格，拖动预览，拒绝后归回宿主', content: (): void => { this.sliderPreview(); } }) }
    else if (this.category === 'date' || this.category === 'range') {
      ElementsPreviewCard({ theme: this.previewTheme, caption: this.category === 'date' ? '组件面板160/120，确认前只改草稿' : '倒序重设起点，不跨禁用日，取消保留提交值', content: (): void => { this.datePreview(); } })
    } else if (this.category === 'popover' || this.category === 'tooltip') {
      ElementsPreviewCard({ theme: this.previewTheme, caption: this.category === 'popover' ? '自然测量、翻转、键盘避让；无额外Menu动画' : '点击可打开，不依赖悬停；Esc/外点关闭', content: (): void => { this.popupPreview(); } })
    } else if (this.category === 'progress') { ElementsPreviewCard({ theme: this.previewTheme, caption: '确定值160ms续接，不定状态减少动画仍可见', content: (): void => { this.progressPreview(); } }) }
    else if (this.category === 'count') { ElementsPreviewCard({ theme: this.previewTheme, caption: '计数与dot独立，零值隐藏只影响角标本身', content: (): void => { this.countPreview(); } }) }
    else if (this.category === 'input') {
      ElementsPreviewCard({ theme: this.previewTheme, caption: '规范串与展示分离，组合输入原样保留', content: (): void => { this.numberPreview(); } })
    }
  }
  @Builder private motionControls() {
    Flex({ wrap: FlexWrap.Wrap }) {
      SxxwButton({ theme: this.previewTheme, label: '播放对应动画', variant: SxxwButtonVariant.Tonal, controlSize: SxxwElementSize.XS, onAction: (): void => { this.motion('normal'); } }).margin({ right: 8, bottom: 8 }).id('p1-motion-play')
      SxxwButton({ theme: this.previewTheme, label: '快速反向', variant: SxxwButtonVariant.Tonal, controlSize: SxxwElementSize.XS, onAction: (): void => { this.motion('reverse'); } }).margin({ right: 8, bottom: 8 }).id('p1-motion-reverse')
      SxxwButton({ theme: this.previewTheme, label: '中途减弱动画', variant: SxxwButtonVariant.Tonal, controlSize: SxxwElementSize.XS, onAction: (): void => { this.motion('reduce'); } }).margin({ bottom: 8 }).id('p1-motion-reduce')
    }.width('100%')
  }
  @Builder private samples() {
    if (['mixed', 'slider', 'date', 'range', 'progress'].includes(this.category)) {
      Column({ space: 0 }) { this.motionControls(); this.firstCard(); }.width('100%').alignItems(HorizontalAlign.Start)
    } else { this.firstCard() }
    if (this.category === 'date' || this.category === 'range') {
      ElementsPreviewCard({ theme: this.previewTheme, caption: this.category === 'date' ? '同一日历的内联展示；12月10日禁用' : '内联区间复用同一日历与确认语义', content: (): void => { this.datePreview(true); } })
    } else if (this.category === 'input') {
      ElementsPreviewCard({ theme: this.previewTheme, caption: '240 + 8 + 96，不足宽度整块换行，两个编辑对象独立', content: (): void => { this.pairPreview(); } })
    }
  }
  @Builder private dateActions() {
    if (this.category === 'date') {
      Text(`已提交 ${this.selectedDate?.key ?? '空'} · 确认 ${this.changes} · 取消 ${this.cancels}`).fontSize(13).id('p1-date-state')
      SxxwButton({ theme: this.previewTheme, label: '程序更新日期', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.selectedDate = new SxxwCivilDate(2026, 12, 6); } })
      SxxwButton({ theme: this.previewTheme, label: '禁用当前日期', variant: SxxwButtonVariant.Text, onAction: (): void => { this.disableCurrent = !this.disableCurrent; } })
      SxxwButton({ theme: this.previewTheme, label: '确认后立即重开一次', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.reopenDate = true; this.dateSession.open(); } }).id('p1-date-reopen')
    } else {
      Text(`已提交 ${this.selectedRange?.start.key ?? '空'} / ${this.selectedRange?.end.key ?? '空'} · 确认 ${this.changes} · 取消 ${this.cancels}`).fontSize(13).id('p1-range-state')
      SxxwButton({ theme: this.previewTheme, label: '程序更新区间', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.selectedRange = new SxxwCivilDateRange(new SxxwCivilDate(2026, 12, 6), new SxxwCivilDate(2026, 12, 8)); } })
    }
    Text(`草稿预览 ${this.draftPreview} · 事件 ${this.draftEvents}`).fontSize(12).id('p1-date-draft')
    Text('扩展操作').fontSize(13).fontWeight(500)
    SxxwButton({ theme: this.previewTheme, label: '下一次草稿时换肤', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.appearanceOnDraft = true; } }).id('p1-date-draft-theme')
    SxxwButton({ theme: this.previewTheme, label: '下一次草稿时收紧约束', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.restrictOnDraft = true; } }).id('p1-date-draft-constraints')
    SxxwCheckbox({ theme: this.previewTheme, value: this.restrictDates, label: '运行中把最早日期改为二十日', onValueChange: (value: boolean): void => { this.restrictDates = value; } })
    Text('十日不可选；区间不能跨越该日。选择只改草稿，确认后才请求宿主提交。').fontSize(12)
  }
  @Builder private actions() {
    if (this.category === 'radio') {
      SxxwButton({ theme: this.previewTheme, label: '程序切换选项', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.radio = this.radio === 'first' ? 'second' : 'first'; } })
      SxxwButton({ theme: this.previewTheme, label: '重排选项', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.options = this.options.slice().reverse(); } })
      Text(`当前 ${this.radio} · 选择 ${this.changes} · 重选 ${this.ends}`).fontSize(13).id('p1-radio-state')
    } else if (this.category === 'mixed') {
      SxxwButton({ theme: this.previewTheme, label: '程序设为混合态', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.mixed = SxxwCheckState.Mixed; } })
      Text(`状态 ${this.mixed} · 操作 ${this.changes}`).fontSize(13).id('p1-mixed-state')
    } else if (this.category === 'slider') {
      SxxwButton({ theme: this.previewTheme, label: '程序更新滑杆', variant: SxxwButtonVariant.Tonal, onAction: (): void => {
        const configuration: SxxwSliderConfiguration = this.sliderConfiguration();
        this.slider = this.slider === configuration.maximum ? configuration.minimum : configuration.maximum;
      } })
      Text(`值 ${this.sameSignSlider ? sliderValueBits(this.slider) : this.slider} · 开始 ${this.starts} · 变化 ${this.changes} · 结束 ${this.ends} · 取消 ${this.cancels}`).fontSize(13).id('p1-slider-state')
      Text('扩展操作').fontSize(13).fontWeight(500)
      SxxwCheckbox({ theme: this.previewTheme, value: this.discrete, label: '离散网格 0 / 3 / 6 / 9 / 10', isDisabled: this.wideSlider || this.sameSignSlider, onValueChange: (value: boolean): void => { this.discrete = value; } })
      SxxwCheckbox({ theme: this.previewTheme, value: this.wideSlider, label: '不对称大跨度区间', isDisabled: this.sameSignSlider, onValueChange: (value: boolean): void => { this.wideSlider = value; this.wideSliderStep = false; this.slider = value ? -1e20 : 3; } }).id('p1-slider-wide')
      if (this.wideSlider) {
        SxxwCheckbox({ theme: this.previewTheme, value: this.wideSliderStep, label: '大跨度离散刻度，步长 3',
          onValueChange: (value: boolean): void => { this.wideSliderStep = value; this.slider = value ? -1e16 : -1e20; } }).id('p1-slider-wide-step')
      }
      SxxwCheckbox({ theme: this.previewTheme, value: this.sameSignSlider, label: '极值同号离散刻度', isDisabled: this.wideSlider,
        onValueChange: (value: boolean): void => { this.sameSignSlider = value; this.slider = value ? sameSignSliderMinimum : 3; } }).id('p1-slider-same-sign')
    } else if (this.category === 'date' || this.category === 'range') { this.dateActions() }
    else if (this.category === 'popover') {
      SxxwButton({ theme: this.previewTheme, label: '程序打开面板', onAction: (): void => { this.result = '等待面板关闭'; this.popover.open().then((result: SxxwPresentationResult): void => { this.result = result.reason === SxxwDismissReason.Programmatic ? '面板由程序关闭' : '面板已结束'; }); } })
    } else if (this.category === 'progress') {
      SxxwButton({ theme: this.previewTheme, label: '更新进度', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.progress = this.progress >= 1 ? 0 : Math.min(1, this.progress + 0.25); } })
      SxxwButton({ theme: this.previewTheme, label: '切换不定模式', variant: SxxwButtonVariant.Text, onAction: (): void => { this.indeterminate = !this.indeterminate; } })
      SxxwButton({ theme: this.previewTheme, label: '播放不定动画', variant: SxxwButtonVariant.Text, onAction: (): void => { this.motion('waiting'); } }).id('p1-waiting-play')
      SxxwButton({ theme: this.previewTheme, label: '不定动画中途减弱', variant: SxxwButtonVariant.Text, onAction: (): void => { this.motion('waiting-reduce'); } }).id('p1-waiting-reduce')
      Text(this.indeterminate ? '不定等待，不显示百分比' : `宿主进度 ${Math.round(this.progress * 100)}%`).fontSize(13).id('p1-progress-state')
    } else if (this.category === 'count') {
      SxxwButton({ theme: this.previewTheme, label: '增加角标', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.count++; } })
      SxxwButton({ theme: this.previewTheme, label: '设为0或超过上限', variant: SxxwButtonVariant.Text, onAction: (): void => { this.count = this.count === 0 ? 120 : 0; } })
      SxxwCheckbox({ theme: this.previewTheme, value: this.showZero, label: '显示零', onValueChange: (value: boolean): void => { this.showZero = value; } })
      SxxwCheckbox({ theme: this.previewTheme, value: this.showDot, label: '显示Dot', onValueChange: (value: boolean): void => { this.showDot = value; } })
    } else if (this.category === 'input') {
      Text(`规范串 ${this.number} · 输入事件 ${this.changes} · 局部动作 ${this.actionCount}`).fontSize(13).id('p1-number-state')
      Row({ space: 8 }) {
        Text(this.swappedSeparators ? '分组 . / 小数 ,' : '分组 , / 小数 .').fontSize(12)
        SxxwIconButton({ theme: this.previewTheme, glyph: '⇄', label: '切换数字分隔符', preserveInputFocus: true, onAction: (): void => { this.swappedSeparators = !this.swappedSeparators; } }).id('p1-number-format')
      }
      SxxwCheckbox({ theme: this.previewTheme, value: this.narrowPair, label: '窄宽度预览，输入框保留', onValueChange: (value: boolean): void => { this.narrowPair = value; } })
      SxxwCheckbox({ theme: this.previewTheme, value: this.readOnly, label: '只读组合', onValueChange: (value: boolean): void => { this.readOnly = value; } })
      Text('扩展操作').fontSize(13).fontWeight(500)
      Row() {
        SxxwInput({ theme: this.previewTheme, value: this.actionText, label: '局部动作', textController: this.actionController, isDisabled: this.disabled, isReadOnly: this.readOnly, onValueChange: (value: string): void => { this.actionText = value; } }).layoutWeight(1)
        Rect().width(1).height(12).fill(this.previewTheme.color(SxxwColorToken.borderPrimary).toRGBA()).margin({ left: 8, right: 8 })
        SxxwInputAction({ theme: this.previewTheme, icon: SxxwElementIconKind.Search, label: '执行局部操作', isDisabled: this.disabled, isReadOnly: this.readOnly, reduceMotion: this.reduceMotion, onAction: (): void => { this.result = '局部操作已报告，文本未自动改变'; } })
      }
    }
  }
  @Builder private catalog() {
    Column() {
      Row() {
        SxxwIconButton({ theme: this.previewTheme, icon: SxxwElementIconKind.Back, label: '返回', onAction: (): void => { if (this.category.length > 0) { this.activate(''); } else { this.getUIContext().getRouter().back(); } } }).id('p1-back')
        Text(this.title()).fontSize(20).fontWeight(500).layoutWeight(1).fontColor(this.previewTheme.color(SxxwColorToken.contentPrimary).toRGBA())
        SxxwIconButton({ theme: this.previewTheme, icon: SxxwElementIconKind.Sun, label: '切换预览明暗', preserveInputFocus: true, onAction: (): void => { this.controller.setMode(this.controller.theme.appearance === SxxwAppearance.Dark ? SxxwThemeMode.Light : SxxwThemeMode.Dark); } }).id('p1-theme')
      }.padding({ left: 12, right: 12 }).backgroundColor(this.previewTheme.color(SxxwColorToken.backgroundPage).toRGBA())
      Scroll(this.scroller) {
        Column({ space: 24 }) {
          if (this.category.length === 0) {
            Text('扩展通用能力，复用现有主题与受控契约。').fontSize(13).fontColor(this.previewTheme.color(SxxwColorToken.contentSecondary).toRGBA())
            ForEach(this.items, (item: SxxwElementOption) => {
              SxxwButton({ theme: this.previewTheme, label: item.label, variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.activate(item.id); } }).width('100%').id(`p1-open-${item.id}`)
            })
          } else {
            Column({ space: 8 }) {
              Text(this.pageTitle()).fontSize(24).fontWeight(500).fontColor(this.previewTheme.color(SxxwColorToken.contentPrimary).toRGBA())
              Text(this.pageDetail()).fontSize(13).fontColor(this.previewTheme.color(SxxwColorToken.contentSecondary).toRGBA())
            }.width('100%').alignItems(HorizontalAlign.Start)
            Row({ space: 12 }) {
              SxxwButton({ theme: this.previewTheme, label: '亮色', variant: SxxwButtonVariant.Text, onAction: (): void => { this.controller.setMode(SxxwThemeMode.Light); } })
              SxxwButton({ theme: this.previewTheme, label: '暗色', variant: SxxwButtonVariant.Text, onAction: (): void => { this.controller.setMode(SxxwThemeMode.Dark); } })
            }
            SxxwCheckbox({ theme: this.previewTheme, value: this.accept, label: '允许宿主更新', onValueChange: (value: boolean): void => { this.accept = value; } }).id('p1-accept')
            SxxwCheckbox({ theme: this.previewTheme, value: this.reduceMotion, label: '减弱动画', onValueChange: (value: boolean): void => { this.reduceMotion = value; } }).id('p1-reduce')
            SxxwCheckbox({ theme: this.previewTheme, value: !this.disabled, label: '启用控件', onValueChange: (value: boolean): void => { this.disabled = !value; } }).id('p1-disable')
            this.samples()
            this.actions()
            Text(this.result).fontSize(13).fontColor(this.previewTheme.color(SxxwColorToken.contentSecondary).toRGBA()).id('p1-result')
          }
        }.width('100%').constraintSize({ maxWidth: 820 }).padding({ left: 20, right: 20, top: 24, bottom: 24 }).alignItems(HorizontalAlign.Start)
      }.layoutWeight(1)
    }.width('100%').height('100%').backgroundColor(this.previewTheme.color(SxxwColorToken.backgroundPage).toRGBA())
  }
  build() { Column() { SxxwThemeScope({ controller: this.controller, content: (_context: SxxwThemeContent): void => { this.catalog(); } }) }.width('100%').height('100%') }
}
