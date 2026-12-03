import { SxxwAppearance, SxxwTheme, SxxwColorToken, SxxwThemeConfig, SxxwThemeController, SxxwThemeMode, SxxwThemeContent, SxxwThemeScope } from '@sxxw/theme';
import { SxxwButton, SxxwButtonVariant, SxxwIconButton, SxxwElementIconKind, SxxwAppBar, SxxwCheckbox, SxxwInput,
  SxxwRadioGroup, SxxwMixedCheckbox, SxxwCheckState, SxxwSlider, SxxwSliderConfiguration,
  SxxwCivilDate, SxxwCivilDateRange, SxxwDateRangeDraft, SxxwDateConstraints, SxxwDatePicker, SxxwDateRangePicker,
  SxxwPopover, SxxwPopoverContent, SxxwTooltip, SxxwPopoverPlacement, SxxwPresentationSession, SxxwPresentationResult, SxxwDismissReason,
  SxxwDeterminateProgress, SxxwProgressShape, SxxwCountBadge, SxxwDotBadge,
  SxxwNumberInput, SxxwNumberFormatOptions, SxxwInputPair, SxxwInputAction, SxxwElementOption } from '@sxxw/elements';
import { ElementsPreviewCard } from './ElementsPreviewCard';
import { ElementsMotionProbe } from './ElementsMotionProbe';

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
  @State private text: string = '面板内输入';
  build() {
  Column({ space: 12 }) {
    Text(this.message).fontSize(12).fontColor(this.theme.color(SxxwColorToken.contentPrimary).toRGBA())
    SxxwInput({ theme: this.theme, value: this.text, label: '面板内输入', onValueChange: (value: string): void => { this.text = value; } }).id('p1-popup-input')
    SxxwButton({ theme: this.theme, label: '完成局部操作', onAction: (): void => { this.session.action('done'); } })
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
  private numberController: TextInputController = new TextInputController();
  private firstController: TextInputController = new TextInputController();
  private secondController: TextInputController = new TextInputController();
  private actionController: TextInputController = new TextInputController();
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
  @State private options: SxxwElementOption[] = [new SxxwElementOption('first', '第一项'), new SxxwElementOption('second', '第二项'), new SxxwElementOption('disabled', '禁用项', true)];
  @State private mixed: SxxwCheckState = SxxwCheckState.Unchecked;
  @State private slider: number = 3;
  @State private discrete: boolean = true;
  @State private wideSlider: boolean = false;
  @State private starts: number = 0;
  @State private changes: number = 0;
  @State private ends: number = 0;
  @State private cancels: number = 0;
  @State private selectedDate: SxxwCivilDate | undefined = new SxxwCivilDate(2026, 12, 3);
  @State private selectedRange: SxxwCivilDateRange | undefined = new SxxwCivilDateRange(new SxxwCivilDate(2026, 12, 3), new SxxwCivilDate(2026, 12, 6));
  @State private restrictDates: boolean = false;
  private appearanceOnDraft: boolean = false;
  private restrictOnDraft: boolean = false;
  @State private draftPreview: string = '尚未编辑';
  @State private draftEvents: number = 0;
  @State private progress: number | undefined = 0.35;
  @State private count: number = 120;
  @State private showZero: boolean = false;
  @State private number: string = '12345.60';
  @State private swappedSeparators: boolean = false;
  @State private first: string = '保留第一输入';
  @State private second: string = '标记';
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
    if (mode === 'reduce') { this.reduceMotion = false; }
    this.probe.start(this.category, mode, mode === 'normal' ? undefined : (): void => { if (mode === 'reduce') { this.reduceMotion = true; } else { this.flipTarget(); } });
    this.flipTarget();
  }
  private flipTarget(): void {
    if (this.category === 'mixed') { this.mixed = this.mixed === SxxwCheckState.Checked ? SxxwCheckState.Unchecked : SxxwCheckState.Checked; }
    else if (this.category === 'slider') { this.slider = this.slider === 10 ? 0 : 10; }
    else if (this.category === 'progress') { this.progress = this.progress === 0.8 ? 0.2 : 0.8; }
    else if (this.category === 'date') { if (this.dateSession.isPresented) { this.dateSession.cancel(SxxwDismissReason.Programmatic); } else if (!this.dateSession.isClosing) { this.dateSession.open(); } }
    else if (this.category === 'range') { if (this.rangeSession.isPresented) { this.rangeSession.cancel(SxxwDismissReason.Programmatic); } else if (!this.rangeSession.isClosing) { this.rangeSession.open(); } }
  }
  private rules(): SxxwDateConstraints { return new SxxwDateConstraints(new SxxwCivilDate(2026, 12, this.restrictDates ? 20 : 1), new SxxwCivilDate(2027, 1, 31), [new SxxwCivilDate(2026, 12, 10)]); }
  @Builder private radioSample() {
    SxxwRadioGroup({ theme: this.previewTheme, options: this.options, value: this.radio, label: '示例单选组', selectedLabel: '已选择', isDisabled: this.disabled, reduceMotion: this.reduceMotion,
      onSelect: (option: SxxwElementOption): void => { this.changes++; if (this.accept) { this.radio = option.id; } this.result = `选择 ${option.label}，宿主${this.accept ? '接受' : '拒绝'}`; },
      onReselect: (option: SxxwElementOption): void => { this.ends++; this.result = `再次选择 ${option.label}`; } }).id('p1-radio')
    SxxwButton({ theme: this.previewTheme, label: '程序切换', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.radio = this.radio === 'first' ? 'second' : 'first'; } })
    SxxwButton({ theme: this.previewTheme, label: '重排选项', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.options = this.options.slice().reverse(); } })
    Text(`当前 ${this.radio} · 选择 ${this.changes} · 重选 ${this.ends}`).fontSize(13).id('p1-radio-state')
  }
  @Builder private mixedSample() {
    SxxwMixedCheckbox({ theme: this.previewTheme, value: this.mixed, label: '通用三态选项', uncheckedLabel: '未选中', checkedLabel: '已选中', mixedLabel: '部分选中', isDisabled: this.disabled, reduceMotion: this.reduceMotion,
      onValueChange: (value: SxxwCheckState): void => { this.changes++; if (this.accept) { this.mixed = value; } } }).id('p1-motion-target-mixed')
    Text(`状态 ${this.mixed} · 操作 ${this.changes}`).fontSize(13).id('p1-mixed-state')
    SxxwButton({ theme: this.previewTheme, label: '程序设为混合态', onAction: (): void => { this.mixed = SxxwCheckState.Mixed; } })
  }
  @Builder private sliderSample() {
    SxxwSlider({ theme: this.previewTheme, value: this.slider,
      configuration: this.wideSlider ? new SxxwSliderConfiguration(-1e20, 1) : new SxxwSliderConfiguration(0, 10, this.discrete ? 3 : undefined),
      label: '通用滑杆', labels: this.wideSlider ? ['−10²⁰', '1'] : ['0', '2.5', '5', '7.5', '10'], reduceMotion: this.reduceMotion, isDisabled: this.disabled,
      onStart: (_value: number): void => { this.starts++; }, onValueChange: (value: number): void => { this.changes++; if (this.accept) { this.slider = value; } },
      onEnd: (_value: number): void => { this.ends++; }, onCancel: (_value: number): void => { this.cancels++; } }).id('p1-motion-target-slider')
    Text(`值 ${this.slider} · 开始 ${this.starts} · 变化 ${this.changes} · 结束 ${this.ends} · 取消 ${this.cancels}`).fontSize(13).id('p1-slider-state')
    SxxwCheckbox({ theme: this.previewTheme, value: this.discrete, label: '离散网格 0 / 3 / 6 / 9 / 10',
      isDisabled: this.wideSlider, onValueChange: (value: boolean): void => { this.discrete = value; } })
    SxxwButton({ theme: this.previewTheme, label: '程序切换端点', onAction: (): void => {
      const maximum: number = this.wideSlider ? 1 : 10;
      this.slider = this.slider === maximum ? (this.wideSlider ? -1e20 : 0) : maximum;
    } })
    SxxwCheckbox({ theme: this.previewTheme, value: this.wideSlider, label: '不对称连续区间',
      onValueChange: (value: boolean): void => { this.wideSlider = value; this.slider = value ? -1e20 : 3; } }).id('p1-slider-wide')
  }
  @Builder private dateSample() {
    if (this.category === 'date') {
      SxxwDatePicker({ theme: this.previewTheme, value: this.selectedDate, constraints: this.rules(), initialMonth: new SxxwCivilDate(2026, 12, 1), label: '单日日期选择', placeholder: '选择日期', confirmLabel: '确认日期', cancelLabel: '取消', weekLabels: ['一', '二', '三', '四', '五', '六', '日'], previousMonthLabel: '上个月', nextMonthLabel: '下个月',
        session: this.dateSession, isDisabled: this.disabled, reduceMotion: this.reduceMotion,
        onDraftChange: (date: SxxwCivilDate): void => { this.previewDraft(date.key); },
        onConfirm: (date: SxxwCivilDate): void => { this.changes++; if (this.accept) { this.selectedDate = date; } this.result = `确认 ${date.key}，宿主${this.accept ? '接受' : '拒绝'}`; },
        onCancel: (_reason: SxxwDismissReason): void => { this.cancels++; this.result = '取消，保留已提交日期'; } }).id('p1-motion-target-date')
      Text(`已提交 ${this.selectedDate?.key ?? '空'} · 确认 ${this.changes} · 取消 ${this.cancels}`).fontSize(13).id('p1-date-state')
      SxxwButton({ theme: this.previewTheme, label: '程序日期切换', onAction: (): void => { this.selectedDate = new SxxwCivilDate(2026, 12, this.selectedDate?.day === 7 ? 3 : 7); } })
      SxxwButton({ theme: this.previewTheme, label: '确认后立即重开一次', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.reopenDate = true; this.dateSession.open(); } }).id('p1-date-reopen')
    } else {
      SxxwDateRangePicker({ theme: this.previewTheme, value: this.selectedRange, constraints: this.rules(), initialMonth: new SxxwCivilDate(2026, 12, 1), label: '日期区间选择', placeholder: '选择区间', confirmLabel: '确认区间', cancelLabel: '取消', weekLabels: ['一', '二', '三', '四', '五', '六', '日'], previousMonthLabel: '上个月', nextMonthLabel: '下个月',
        session: this.rangeSession, isDisabled: this.disabled, reduceMotion: this.reduceMotion,
        onDraftChange: (range: SxxwDateRangeDraft): void => { this.previewDraft(`${range.start?.key ?? '—'} / ${range.end?.key ?? '—'}`); },
        onConfirm: (range: SxxwCivilDateRange): void => { this.changes++; if (this.accept) { this.selectedRange = range; } this.result = `确认 ${range.start.key} / ${range.end.key}`; },
        onCancel: (_reason: SxxwDismissReason): void => { this.cancels++; this.result = '取消，保留已提交区间'; } }).id('p1-motion-target-range')
      Text(`已提交 ${this.selectedRange?.start.key ?? '空'} / ${this.selectedRange?.end.key ?? '空'} · 确认 ${this.changes} · 取消 ${this.cancels}`).fontSize(13).id('p1-range-state')
      SxxwButton({ theme: this.previewTheme, label: '程序区间切换', onAction: (): void => { this.selectedRange = new SxxwCivilDateRange(new SxxwCivilDate(2026, 12, 7), new SxxwCivilDate(2026, 12, 9)); } })
    }
    Text(`草稿预览 ${this.draftPreview} · 事件 ${this.draftEvents}`).fontSize(12).id('p1-date-draft')
    SxxwButton({ theme: this.previewTheme, label: '下一次草稿时换肤', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.appearanceOnDraft = true; } }).id('p1-date-draft-theme')
    SxxwButton({ theme: this.previewTheme, label: '下一次草稿时收紧约束', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.restrictOnDraft = true; } }).id('p1-date-draft-constraints')
    SxxwCheckbox({ theme: this.previewTheme, value: this.restrictDates, label: '运行中把最早日期改为二十日', onValueChange: (value: boolean): void => { this.restrictDates = value; } })
    Text('十日不可选；区间不能跨越该日。选择只改草稿，确认后才请求宿主提交。').fontSize(12)
  }
  @Builder private popupTrigger() { SxxwButton({ theme: this.previewTheme, label: '打开交互面板', variant: SxxwButtonVariant.Tonal }) }
  @Builder private tooltipTrigger() { SxxwButton({ theme: this.previewTheme, label: '查看帮助提示', variant: SxxwButtonVariant.Text }) }
  @Builder private popupSample() {
    if (this.category === 'popover') {
      SxxwPopover({ theme: this.previewTheme, session: this.popover, label: '交互面板', message: '锚定当前位置，内容和局部动作由宿主组合。', isDisabled: this.disabled,
        placement: SxxwPopoverPlacement.Below, trigger: (): void => { this.popupTrigger(); }, content: p1PopoverContent }).id('p1-popover')
      SxxwButton({ theme: this.previewTheme, label: '程序打开面板', onAction: (): void => {
        this.result = '等待面板关闭';
        this.popover.open().then((result: SxxwPresentationResult): void => {
          this.result = result.reason === SxxwDismissReason.Programmatic ? '面板由程序关闭' : '面板已结束';
        });
      } })
    } else {
      SxxwTooltip({ theme: this.previewTheme, session: this.tooltip, label: '查看可读帮助', message: '提示支持点击与键盘，不依赖悬停。', isDisabled: this.disabled,
        trigger: (): void => { this.tooltipTrigger(); } }).id('p1-tooltip')
    }
  }
  @Builder private progressSample() {
    SxxwDeterminateProgress({ theme: this.previewTheme, value: this.progress, label: '线形进度', reduceMotion: this.reduceMotion }).id('p1-motion-target-progress')
    SxxwDeterminateProgress({ theme: this.previewTheme, value: this.progress, label: '圆形进度', shape: SxxwProgressShape.Circular, diameter: 40, reduceMotion: this.reduceMotion }).id('p1-progress-ring')
    Text(this.progress === undefined ? '不定等待，不显示百分比' : `宿主进度 ${Math.round(this.progress * 100)}%`).fontSize(13).id('p1-progress-state')
    SxxwButton({ theme: this.previewTheme, label: '切换确定进度', onAction: (): void => { this.progress = this.progress === 0.8 ? 0.2 : 0.8; } })
    SxxwButton({ theme: this.previewTheme, label: '切换不定进度', onAction: (): void => { this.progress = undefined; } })
  }
  @Builder private countSample() {
    Row({ space: 12 }) {
      Text('宿主内容始终保留').fontSize(14)
      SxxwCountBadge({ theme: this.previewTheme, count: this.count, cap: 99, showZero: this.showZero, label: `示例数量 ${this.count}` }).id('p1-count')
      SxxwDotBadge({ theme: this.previewTheme, label: '有新内容', visible: this.count > 0 }).id('p1-dot')
    }
    SxxwButton({ theme: this.previewTheme, label: '递增数量', onAction: (): void => { this.count++; } })
    SxxwButton({ theme: this.previewTheme, label: '数量归零', onAction: (): void => { this.count = 0; } })
    SxxwCheckbox({ theme: this.previewTheme, value: this.showZero, label: '显式显示零', onValueChange: (value: boolean): void => { this.showZero = value; } })
  }
  @Builder private inputSample() {
    Row({ space: 8 }) {
      Text(this.swappedSeparators ? '分组 . / 小数 ,' : '分组 , / 小数 .').fontSize(12)
      SxxwIconButton({ theme: this.previewTheme, glyph: '⇄', label: '切换数字分隔符', preserveInputFocus: true,
        onAction: (): void => { this.swappedSeparators = !this.swappedSeparators; } }).id('p1-number-format')
    }
    SxxwNumberInput({ theme: this.previewTheme, value: this.number, label: '通用数字串', placeholder: '保留符号和小数编辑草稿', clearLabel: '清除数字串', format: new SxxwNumberFormatOptions(this.swappedSeparators ? '.' : ',', this.swappedSeparators ? ',' : '.'), isDisabled: this.disabled, isReadOnly: this.readOnly, reduceMotion: this.reduceMotion, textController: this.numberController,
      onValueChange: (value: string): void => { this.changes++; if (this.accept) { this.number = value; } } }).id('p1-number-input')
    Text(`规范串 ${this.number} · 输入事件 ${this.changes}`).fontSize(13).id('p1-number-state')
    SxxwInputPair({ theme: this.previewTheme, firstValue: this.first, secondValue: this.second, firstLabel: '独立说明', secondLabel: '独立标记', firstController: this.firstController, secondController: this.secondController,
      isDisabled: this.disabled, isReadOnly: this.readOnly, reduceMotion: this.reduceMotion,
      onFirstValueChange: (value: string): void => { this.first = value; }, onSecondValueChange: (value: string): void => { this.second = value; } })
      .width(this.narrowPair ? 260 : '100%').id('p1-input-pair')
    SxxwCheckbox({ theme: this.previewTheme, value: this.narrowPair, label: '窄宽度预览，输入框保留', onValueChange: (value: boolean): void => { this.narrowPair = value; } })
    Row() {
      SxxwInput({ theme: this.previewTheme, value: this.actionText, label: '局部动作', textController: this.actionController, isDisabled: this.disabled, isReadOnly: this.readOnly, onValueChange: (value: string): void => { this.actionText = value; } }).layoutWeight(1)
      Rect().width(1).height(12).fill(this.previewTheme.color(SxxwColorToken.borderPrimary).toRGBA()).margin({ left: 8, right: 8 })
      SxxwInputAction({ theme: this.previewTheme, icon: SxxwElementIconKind.Search, label: '执行局部操作', isDisabled: this.disabled, isReadOnly: this.readOnly, reduceMotion: this.reduceMotion,
        onAction: (): void => { this.result = '局部操作已报告，文本未自动改变'; } })
    }
    SxxwCheckbox({ theme: this.previewTheme, value: this.readOnly, label: '只读组合', onValueChange: (value: boolean): void => { this.readOnly = value; } })
  }
  @Builder private sample() {
    Column({ space: 12 }) {
      if (this.category === 'radio') { this.radioSample() }
      else if (this.category === 'mixed') { this.mixedSample() }
      else if (this.category === 'slider') { this.sliderSample() }
      else if (this.category === 'date' || this.category === 'range') { this.dateSample() }
      else if (this.category === 'popover' || this.category === 'tooltip') { this.popupSample() }
      else if (this.category === 'progress') { this.progressSample() }
      else if (this.category === 'count') { this.countSample() }
      else if (this.category === 'input') { this.inputSample() }
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
  @Builder private catalog() {
    Column() {
      Row() {
        SxxwIconButton({ theme: this.previewTheme, icon: SxxwElementIconKind.Back, label: '返回', onAction: (): void => { if (this.category.length > 0) { this.activate(''); } else { this.getUIContext().getRouter().back(); } } }).id('p1-back')
        Text(this.title()).fontSize(20).fontWeight(500).layoutWeight(1).fontColor(this.previewTheme.color(SxxwColorToken.contentPrimary).toRGBA())
        SxxwIconButton({ theme: this.previewTheme, icon: SxxwElementIconKind.Sun, label: '切换预览明暗', preserveInputFocus: true, onAction: (): void => { this.controller.setMode(this.controller.theme.appearance === SxxwAppearance.Dark ? SxxwThemeMode.Light : SxxwThemeMode.Dark); } }).id('p1-theme')
      }.padding({ left: 12, right: 12 }).backgroundColor(this.previewTheme.color(SxxwColorToken.backgroundPage).toRGBA())
      Scroll(this.scroller) {
        Column({ space: 20 }) {
          Text(this.category.length === 0 ? '扩展通用能力，复用现有主题与受控契约。' : '直接操作示例，切换明暗与减少动画对照。').fontSize(14).fontColor(this.previewTheme.color(SxxwColorToken.contentSecondary).toRGBA())
          if (this.category.length === 0) {
            ForEach(this.items, (item: SxxwElementOption) => {
              SxxwButton({ theme: this.previewTheme, label: item.label, variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.activate(item.id); } }).width('100%').id(`p1-open-${item.id}`)
            })
          } else {
            SxxwCheckbox({ theme: this.previewTheme, value: this.reduceMotion, label: '减少动画', onValueChange: (value: boolean): void => { this.reduceMotion = value; } }).id('p1-reduce')
            SxxwCheckbox({ theme: this.previewTheme, value: this.disabled, label: '禁用示例控件', onValueChange: (value: boolean): void => { this.disabled = value; } }).id('p1-disable')
            SxxwCheckbox({ theme: this.previewTheme, value: this.accept, label: '宿主接受请求', onValueChange: (value: boolean): void => { this.accept = value; } }).id('p1-accept')
            if (['mixed', 'slider', 'date', 'range', 'progress'].includes(this.category)) {
              Flex({ wrap: FlexWrap.Wrap }) {
                SxxwButton({ theme: this.previewTheme, label: '播放对应动画', variant: SxxwButtonVariant.Text, onAction: (): void => { this.motion('normal'); } }).margin({ right: 8, bottom: 8 }).id('p1-motion-play')
                SxxwButton({ theme: this.previewTheme, label: '快速反向', variant: SxxwButtonVariant.Text, onAction: (): void => { this.motion('reverse'); } }).margin({ right: 8, bottom: 8 }).id('p1-motion-reverse')
                SxxwButton({ theme: this.previewTheme, label: '中途减少动画', variant: SxxwButtonVariant.Text, onAction: (): void => { this.motion('reduce'); } }).margin({ bottom: 8 }).id('p1-motion-reduce')
              }
            }
            ElementsPreviewCard({ theme: this.previewTheme, caption: '样式和动画参考 a_elements；值与局部动作由宿主持有。', content: (): void => { this.sample(); } })
            Text(this.result).fontSize(13).fontColor(this.previewTheme.color(SxxwColorToken.contentSecondary).toRGBA()).id('p1-result')
          }
        }.width('100%').padding(20).alignItems(HorizontalAlign.Start)
      }.layoutWeight(1)
    }.width('100%').height('100%').backgroundColor(this.previewTheme.color(SxxwColorToken.backgroundPage).toRGBA())
  }
  build() { Column() { SxxwThemeScope({ controller: this.controller, content: (_context: SxxwThemeContent): void => { this.catalog(); } }) }.width('100%').height('100%') }
}
