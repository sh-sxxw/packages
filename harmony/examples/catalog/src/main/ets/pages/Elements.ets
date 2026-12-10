import { SxxwAppearance, SxxwThemeConfig, SxxwThemeController, SxxwThemeMode, SxxwThemeScope, SxxwThemeContent, SxxwColorToken } from '@sxxw/theme';
import {
  SxxwAppBar, SxxwTabBar, SxxwTabBarContent, SxxwButton, SxxwButtonVariant, SxxwElementSize, SxxwIconButton, SxxwElementIcon, SxxwElementIconKind,
  SxxwInput, SxxwSearchInput, SxxwSecureInput, SxxwCheckbox, SxxwSwitch, SxxwSwitchSize,
  SxxwSegmented, SxxwSegmentedVariant, SxxwSegmentedSize, SxxwElementOption,
  SxxwCard, SxxwBadge, SxxwStatusTone, SxxwDivider, SxxwStateView, SxxwStateKind, SxxwEmpty,
  SxxwSkeleton, SxxwSkeletonContent, SxxwSkeletonView, SxxwProgress, SxxwOverlay, SxxwLayerStack,
  SxxwDialog, SxxwSheet, SxxwChoiceSheet, SxxwMenu, SxxwPresentationSession,
  SxxwElementAction, SxxwPresentationResult, SxxwPresentationKind, SxxwDismissReason, SxxwLiquidGlassTab, SxxwLiquidGlassTabBar,
  SXXW_GLASS_EXTENT, SxxwMainTab, SxxwMainTabContent, SxxwMainTabs, SxxwNavigationBarStyle, sxxwNavigationTitleMode
} from '@sxxw/elements';
import { AnimatorResult } from '@ohos.animator';
import { ElementsPreviewCard } from './ElementsPreviewCard';
import { ElementsMotionProbe } from './ElementsMotionProbe';

@Builder
function composedTabLabel($$: SxxwTabBarContent) {
  Row({ space: 8 }) {
    SxxwElementIcon({ kind: SxxwElementIconKind.Search, iconSize: $$.iconSize, color: $$.foreground })
    Text($$.option.label).fontSize($$.fontSize).fontWeight($$.fontWeight).fontColor($$.foreground).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
  }.justifyContent(FlexAlign.Center)
}

@Component
struct MainTabSamplePage {
  @Prop tabId: string = '';
  @State private text: string = '';
  build() {
    Scroll() {
      Column({ space: 12 }) {
        TextInput({ text: this.text, placeholder: '切换标签后保留输入' })
          .onChange((value: string): void => { this.text = value; }).id('elements-main-tab-input-' + this.tabId)
        ForEach([1, 2, 3, 4, 5, 6], (index: number) => {
          Text('内容 ' + index).width('100%').height(48)
        }, (index: number): string => String(index))
      }.width('100%').padding(12)
    }.width('100%').height('100%')
  }
}

@Builder
function mainTabSamplePage($$: SxxwMainTabContent) {
  MainTabSamplePage({ tabId: $$.id })
}

@Entry
@Component
struct Elements {
  private themeController: SxxwThemeController = new SxxwThemeController(new SxxwThemeConfig(SxxwThemeMode.Light));
  private dialogSession: SxxwPresentationSession = new SxxwPresentationSession();
  private sheetSession: SxxwPresentationSession = new SxxwPresentationSession();
  private choiceSession: SxxwPresentationSession = new SxxwPresentationSession();
  private inputController: TextInputController = new TextInputController();
  private secureController: TextInputController = new TextInputController();
  private scrollController: Scroller = new Scroller();
  private components: SxxwElementOption[] = [
    new SxxwElementOption('button', 'Button 按钮'), new SxxwElementOption('icon', 'IconButton 图标按钮'),
    new SxxwElementOption('input', 'Input 输入'), new SxxwElementOption('search', 'SearchInput 搜索'),
    new SxxwElementOption('secure', 'SecureInput 安全文本'), new SxxwElementOption('checkbox', 'Checkbox 复选框'),
    new SxxwElementOption('switch', 'Switch 开关'), new SxxwElementOption('segmented', 'Segmented 分段选择'),
    new SxxwElementOption('card', 'Card 卡片'), new SxxwElementOption('badge', 'Badge 状态标签'),
    new SxxwElementOption('divider', 'Divider 分隔线'), new SxxwElementOption('state', 'Empty / StateView 状态'),
    new SxxwElementOption('skeleton', 'Skeleton 骨架'), new SxxwElementOption('progress', 'Progress 加载'),
    new SxxwElementOption('dialog', 'Dialog 对话框'), new SxxwElementOption('sheet', 'Sheet / ChoiceSheet 面板'),
    new SxxwElementOption('menu', 'Menu 菜单'), new SxxwElementOption('appbar', 'AppBar 顶部栏'),
    new SxxwElementOption('tabbar', 'TabBar 标签栏'), new SxxwElementOption('glass', 'LiquidGlassTabBar 玻璃主底栏'),
    new SxxwElementOption('layers', 'Overlay / Layers 层级'), new SxxwElementOption('mainTabs', '原生主标签与导航标题')
  ];
  private descriptions: Map<string, string> = new Map<string, string>([
    ['button', '品牌、中性、描边与文字按钮；对照五档尺寸、禁用和加载状态。'],
    ['icon', '20vp 主题图标与独立触控区域，每个图标操作都有可读名称。'],
    ['input', '标准文本、标签、清除与外部错误，输入内容由宿主持有。'],
    ['search', '搜索图标与清除操作，提交保留原始文本，不自动去空格或发请求。'],
    ['secure', '同一个原生输入框切换显隐，不在预览旁泄露安全文本。'],
    ['checkbox', '二态受控选择，文字与复选框均可激活，禁用状态不触发操作。'],
    ['switch', '标准与紧凑两档共用同一受控值，程序化更新不会产生用户事件。'],
    ['segmented', '两种尺寸、三种外观；重排保留稳定值，失配时不擅自选择第一项。'],
    ['card', '内容容器复用主题表面、间距和圆角，默认没有点击行为。'],
    ['badge', '信息、成功、警告与错误状态均带文字，颜色不是唯一提示。'],
    ['divider', '横向与纵向装饰分隔，方向与长度由宿主明确配置。'],
    ['state', '通用空态、错误和加载展示，文案与重试动作由宿主提供。'],
    ['skeleton', '同组骨架共用动画；加载时保留内容实例并隔离交互与语义。'],
    ['progress', '只展示不定进度，不推断业务完成；减少动画时保持静态。'],
    ['dialog', '确认、取消、遮罩与系统返回分别返回结果，宿主可以接管关闭请求。'],
    ['sheet', '底部内容面板与类型化选项面板，取消不提交选择。'],
    ['menu', '原生锚定菜单支持取消；空列表与全部禁用时不能打开。'],
    ['appbar', '标题、leading、actions 与底部区域组合，导航动作由宿主决定。'],
    ['tabbar', '等宽或可滚动标签，选择、重选分开，不拥有内容页。'],
    ['glass', '玻璃主底栏：按压、拖动与回弹保留受控选择，兼容材质复用当前主题。'],
    ['layers', '局部层级与背景蒙层独立组合，蒙层只报告点击，不自行导航。'],
    ['mainTabs', '原生 Tabs 负责呈现页面，选择和导航标题样式由宿主控制。']
  ]);
  private sizes: SxxwElementSize[] = [SxxwElementSize.XS, SxxwElementSize.SM, SxxwElementSize.MD, SxxwElementSize.LG, SxxwElementSize.XL];
  private variants: SxxwSegmentedVariant[] = [SxxwSegmentedVariant.Brand, SxxwSegmentedVariant.Neutral, SxxwSegmentedVariant.Ghost];
  private segmentSizes: SxxwSegmentedSize[] = [SxxwSegmentedSize.SM, SxxwSegmentedSize.MD];
  @State private category: string = '';
  @State private viewportWidth: number = 0;
  @State private clicks: number = 0;
  @State private buttonLoading: boolean = false;
  @State private textValue: string = '';
  @State private inputEvents: number = 0;
  @State private inputSelectionStart: number = 0;
  @State private inputSelectionEnd: number = 0;
  @State private secureSelectionStart: number = 0;
  @State private secureSelectionEnd: number = 0;
  @State private searchValue: string = '';
  @State private secureValue: string = '安全文本123';
  @State private passwordVisible: boolean = false;
  @State private checked: boolean = false;
  @State private switched: boolean = false;
  @State private selected: string = 'one';
  @State private choices: SxxwElementOption[] = [new SxxwElementOption('one', '第一项'), new SxxwElementOption('two', '第二项'), new SxxwElementOption('disabled', '禁用项', true)];
  @State private choiceEvents: number = 0;
  @State private reselectEvents: number = 0;
  @State private alternativeLabels: boolean = false;
  @State private secondDisabled: boolean = false;
  @State private skeletonLoading: boolean = false;
  @State private skeletonChildReduce: boolean = false;
  @State private skeletonChildInactive: boolean = false;
  @State private skeletonText: string = '保留内容实例';
  @State private reduceMotion: boolean = false;
  @State private lastResult: string = '尚未操作';
  @State private preventDismiss: boolean = false;
  @State private showMotionLab: boolean = false;
  @State private motionInputError: boolean = false;
  @State private motionActionDisabled: boolean = false;
  private alive: boolean = true;
  private demoClock: AnimatorResult | undefined = undefined;
  private demoGeneration: number = 0;
  private menuReduceArmed: boolean = false;
  private motionProbe: ElementsMotionProbe | undefined = undefined;
  private tabMotionOptions: SxxwElementOption[] = [new SxxwElementOption('one', '第一项'), new SxxwElementOption('two', '较长的第二个标签'), new SxxwElementOption('three', '第三个通用标签'), new SxxwElementOption('four', '第四项'), new SxxwElementOption('last', '最后一个通用标签')];
  @State private tab: string = 'one';
  @State private equalTabs: boolean = false;
  @State private customTabLabel: boolean = false;
  @State private disableTabs: boolean = false;
  @State private tabDivider: boolean = true;
  @State private glassValue: string = 'discover';
  @State private glassEvents: number = 0;
  @State private glassAccept: boolean = true;
  @State private glassRtl: boolean = false;
  @State private glassActive: boolean = true;
  @State private glassReduceTransparency: boolean = false;
  @State private glassTabs: SxxwLiquidGlassTab[] = [
    new SxxwLiquidGlassTab('discover', '发现', SxxwElementIconKind.Search, undefined, SxxwElementIconKind.Calendar),
    new SxxwLiquidGlassTab('updates', '动态', SxxwElementIconKind.Sun, undefined, SxxwElementIconKind.Moon),
    new SxxwLiquidGlassTab('profile', '我的', SxxwElementIconKind.Moon, undefined, SxxwElementIconKind.Sun)
  ];
  @State private mainTabs: SxxwMainTab[] = [new SxxwMainTab('home', '首页'), new SxxwMainTab('browse', '发现'), new SxxwMainTab('profile', '我的')];
  @State private mainTabValue: string = 'home';
  @State private mainTabRequests: number = 0;
  @State private mainTabAccept: boolean = true;
  @State private largeNavigationTitle: boolean = true;
  private mainTabNavigation: NavPathStack = new NavPathStack();
  @State private overlayVisible: boolean = false;
  aboutToDisappear(): void {
    this.alive = false; this.stopDemoClock(); this.motionProbe?.stop(); this.motionProbe = undefined;
    this.dialogSession.cancel(SxxwDismissReason.Unmounted);
    this.sheetSession.cancel(SxxwDismissReason.Unmounted);
    this.choiceSession.cancel(SxxwDismissReason.Unmounted);
    this.themeController.dispose();
  }
  private activate(id: string): void { this.stopDemoClock(); this.menuReduceArmed = false; this.showMotionLab = false; this.category = id; this.scrollController.scrollTo({ xOffset: 0, yOffset: 0 }); }
  private title(): string { return this.components.find((option: SxxwElementOption): boolean => option.id === this.category)?.label ?? '通用控件'; }
  private record(result: SxxwPresentationResult): void {
    if (!this.alive) { return; }
    this.lastResult = result.kind === SxxwPresentationKind.Selected ? `已选择：${result.option?.label ?? ''}` :
      result.kind === SxxwPresentationKind.Action ? (result.actionId === 'confirm' ? '已确认' : '操作已完成') : '已取消，未提交选择';
  }
  private choose(option: SxxwElementOption): void { this.selected = option.id; this.choiceEvents++; }
  private hasMotionLab(): boolean { return ['button', 'icon', 'checkbox', 'switch', 'segmented', 'input', 'search', 'secure', 'skeleton', 'progress', 'dialog', 'sheet', 'menu', 'tabbar', 'glass'].includes(this.category); }
  private stopDemoClock(): void {
    this.motionProbe?.stop();
    this.demoGeneration++;
    const clock: AnimatorResult | undefined = this.demoClock; this.demoClock = undefined;
    if (clock !== undefined) { clock.onFrame = (_p: number): void => {}; clock.onFinish = (): void => {}; try { clock.cancel(); } catch (_error) {} }
  }
  private openDialog(): void { if (!this.dialogSession.isPresented && !this.dialogSession.isClosing) { this.dialogSession.open().then((result: SxxwPresentationResult): void => { this.record(result); }); } }
  private openSheet(): void { if (!this.sheetSession.isPresented && !this.sheetSession.isClosing) { this.sheetSession.open().then((result: SxxwPresentationResult): void => { this.record(result); }); } }
  private openChoice(): void { if (!this.choiceSession.isPresented && !this.choiceSession.isClosing) { this.choiceSession.open().then((result: SxxwPresentationResult): void => { this.record(result); }); } }
  private flipMotionTarget(): void {
    if (this.category === 'button' || this.category === 'icon') { this.motionActionDisabled = !this.motionActionDisabled; }
    else if (this.category === 'checkbox') { this.checked = !this.checked; }
    else if (this.category === 'switch') { this.switched = !this.switched; }
    else if (this.category === 'segmented') { this.selected = this.selected === 'one' ? 'two' : 'one'; }
    else if (this.category === 'input') { this.motionInputError = !this.motionInputError; }
    else if (this.category === 'search') { this.themeController.setMode(this.themeController.theme.appearance === SxxwAppearance.Dark ? SxxwThemeMode.Light : SxxwThemeMode.Dark); }
    else if (this.category === 'secure') { this.passwordVisible = !this.passwordVisible; }
    else if (this.category === 'skeleton') { this.skeletonLoading = !this.skeletonLoading; }
    else if (this.category === 'tabbar') { this.tab = this.tab === 'last' ? 'one' : 'last'; }
    else if (this.category === 'glass') { this.glassValue = this.glassValue === 'discover' ? 'profile' : 'discover'; }
    else if (this.category === 'dialog') { this.openDialog(); }
    else if (this.category === 'sheet') { this.openSheet(); }
    else if (this.category === 'progress') { this.reduceMotion = !this.reduceMotion; }
  }
  private runDemo(mode: string): void {
    this.stopDemoClock();
    if (this.motionProbe === undefined) { this.motionProbe = new ElementsMotionProbe(this.getUIContext()); }
    if (this.category === 'glass') {
      if (mode === 'reduce') { this.reduceMotion = false; }
      const generation: number = this.demoGeneration;
      this.motionProbe.start('glass', mode, mode === 'normal' ? undefined : (): void => {
        if (!this.alive || generation !== this.demoGeneration) { return; }
        if (mode === 'reduce') { this.reduceMotion = true; } else { this.flipMotionTarget(); }
      });
      this.flipMotionTarget();
      return;
    }
    this.motionProbe.start(this.category, mode);
    if (mode === 'reduce') { this.reduceMotion = false; }
    this.flipMotionTarget();
    if (mode === 'normal') { return; }
    const generation: number = this.demoGeneration;
    let fired: boolean = false;
    const clock: AnimatorResult = this.getUIContext().createAnimator({ duration: 160, easing: 'linear', delay: 0, fill: 'forwards', direction: 'normal', iterations: 1, begin: 0, end: 1 });
    this.demoClock = clock;
    clock.onFrame = (p: number): void => {
      if (!this.alive || generation !== this.demoGeneration || fired || p < 0.35) { return; }
      fired = true;
      if (mode === 'reduce') { this.reduceMotion = true; }
      else if (this.category === 'dialog') { this.dialogSession.cancel(SxxwDismissReason.Cancel); }
      else if (this.category === 'sheet') { this.sheetSession.cancel(SxxwDismissReason.Cancel); }
      else { this.flipMotionTarget(); }
    };
    clock.onFinish = (): void => { if (generation === this.demoGeneration) { this.demoClock = undefined; } };
    clock.play();
  }
  private armMenuReduction(): void {
    if (!this.menuReduceArmed) { return; }
    this.menuReduceArmed = false; this.stopDemoClock(); this.reduceMotion = false;
    const generation: number = this.demoGeneration;
    let fired: boolean = false;
    const clock: AnimatorResult = this.getUIContext().createAnimator({ duration: 160, easing: 'linear', delay: 0, fill: 'forwards', direction: 'normal', iterations: 1, begin: 0, end: 1 });
    this.demoClock = clock;
    clock.onFrame = (p: number): void => { if (this.alive && generation === this.demoGeneration && !fired && p >= 0.35) { fired = true; this.reduceMotion = true; } };
    clock.onFinish = (): void => { if (generation === this.demoGeneration) { this.demoClock = undefined; } }; clock.play();
  }
  @Builder private motionTarget($$: SxxwThemeContent) {
    if (this.category === 'button') {
      SxxwButton({ theme: $$.theme, isDisabled: this.motionActionDisabled, reduceMotion: this.reduceMotion, label: '动态按钮', onAction: (): void => { this.clicks++; } }).id('elements-motion-target-' + this.category)
    } else if (this.category === 'icon') {
      SxxwIconButton({ theme: $$.theme, isDisabled: this.motionActionDisabled, reduceMotion: this.reduceMotion, label: '动态图标', icon: SxxwElementIconKind.Search, onAction: (): void => { this.clicks++; } }).id('elements-motion-target-' + this.category)
    } else if (this.category === 'checkbox') {
      SxxwCheckbox({ theme: $$.theme, value: this.checked, reduceMotion: this.reduceMotion, label: '动态复选', onValueChange: (value: boolean): void => { this.checked = value; } }).id('elements-motion-target-' + this.category)
    } else if (this.category === 'switch') {
      SxxwSwitch({ theme: $$.theme, value: this.switched, reduceMotion: this.reduceMotion, label: '动态开关', onValueChange: (value: boolean): void => { this.switched = value; } }).id('elements-motion-target-' + this.category)
    } else if (this.category === 'segmented') {
      SxxwSegmented({ theme: $$.theme, options: this.choices, value: this.selected, reduceMotion: this.reduceMotion, controlSize: SxxwSegmentedSize.MD,
        onSelect: (option: SxxwElementOption): void => { this.choose(option); } }).id('elements-motion-target-' + this.category)
    } else if (this.category === 'input') {
      SxxwInput({ theme: $$.theme, value: this.textValue, label: '动态输入', clearable: true, reduceMotion: this.reduceMotion,
        error: this.motionInputError ? '由宿主提供的错误状态' : '', textController: this.inputController,
        onValueChange: (value: string): void => { this.textValue = value; } }).id('elements-motion-target-' + this.category)
    } else if (this.category === 'search') { this.searchSample($$) }
    else if (this.category === 'secure') { this.secureSample($$) }
    else if (this.category === 'skeleton') {
      SxxwSkeletonView({ theme: $$.theme, isLoading: this.skeletonLoading, reduceMotion: this.reduceMotion, content: (): void => { this.skeletonContent(); },
        skeleton: ($$: SxxwSkeletonContent): void => { this.skeletonBlocks($$); } }).constraintSize({ minHeight: 88 }).id('elements-motion-target-' + this.category)
      SxxwSwitch({ theme: $$.theme, value: this.skeletonChildReduce, label: '仅第二块减少动画', reduceMotion: true, onValueChange: (value: boolean): void => { this.skeletonChildReduce = value; } }).id('elements-skeleton-child-reduce')
      SxxwSwitch({ theme: $$.theme, value: this.skeletonChildInactive, label: '仅第三块暂停', reduceMotion: true, onValueChange: (value: boolean): void => { this.skeletonChildInactive = value; } }).id('elements-skeleton-child-inactive')
      SxxwSkeleton({ theme: $$.theme, blockWidth: 120, blockHeight: 14, reduceMotion: this.reduceMotion }).id('elements-motion-independent-skeleton')
    } else if (this.category === 'tabbar') {
      if (this.customTabLabel) {
        SxxwTabBar({ theme: $$.theme, options: this.tabMotionOptions, value: this.tab, reduceMotion: this.reduceMotion,
          label: composedTabLabel, onSelect: (option: SxxwElementOption): void => { this.tab = option.id; } }).id('elements-motion-target-' + this.category)
      } else {
        SxxwTabBar({ theme: $$.theme, options: this.tabMotionOptions, value: this.tab, reduceMotion: this.reduceMotion,
          onSelect: (option: SxxwElementOption): void => { this.tab = option.id; } }).id('elements-motion-target-' + this.category)
      }
      SxxwSwitch({ theme: $$.theme, value: this.customTabLabel, label: '组合图标与标签', reduceMotion: true,
        onValueChange: (value: boolean): void => { this.customTabLabel = value; } }).id('elements-tab-custom-label')
    } else if (this.category === 'glass') {
      SxxwLiquidGlassTabBar({ theme: $$.theme, tabs: this.glassTabs, value: this.glassValue, reduceMotion: this.reduceMotion,
        onSelect: (tab: SxxwLiquidGlassTab): void => { this.glassValue = tab.id; this.glassEvents++; } }).id('elements-motion-target-glass')
    } else if (this.category === 'dialog') { SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '打开对话框', onAction: (): void => { this.openDialog(); } }).id('elements-motion-target-' + this.category) }
    else if (this.category === 'sheet') { this.sheetSample($$) }
    else if (this.category === 'menu') {
      SxxwMenu({ theme: $$.theme, options: this.choices, reduceMotion: this.reduceMotion, label: '打开操作菜单', selectedId: this.selected,
        onSelect: (option: SxxwElementOption): void => { this.selected = option.id; this.lastResult = '已选择：' + option.label; } })
        .onTouch((event: TouchEvent): void => { if (event.type === TouchType.Up) { this.armMenuReduction(); } })
      SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: this.menuReduceArmed ? '已准备：请打开菜单' : '下次打开时中途减少动画', variant: SxxwButtonVariant.Text,
        onAction: (): void => { this.menuReduceArmed = true; } })
    } else if (this.category === 'progress') { SxxwProgress({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '动效加载预览' }) }
  }
  @Builder private motionControls($$: SxxwThemeContent) {
    this.motionTarget($$)
    SxxwSwitch({ theme: $$.theme, value: this.reduceMotion, label: '减少动画', reduceMotion: true,
      onValueChange: (value: boolean): void => { this.stopDemoClock(); this.reduceMotion = value; } }).id('elements-motion-reduce')
    if (this.category !== 'menu') {
      Flex({ wrap: FlexWrap.Wrap }) {
        SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '播放动效', variant: SxxwButtonVariant.Text, onAction: (): void => { this.runDemo('normal'); } }).id('elements-motion-play')
        SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '快速反转', variant: SxxwButtonVariant.Text, onAction: (): void => { this.runDemo('reverse'); } }).id('elements-motion-reverse')
        SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '中途减少动画', variant: SxxwButtonVariant.Text, onAction: (): void => { this.runDemo('reduce'); } }).id('elements-motion-interrupt')
      }
    }
  }
  @Builder private motionLab($$: SxxwThemeContent) {
    this.heading('动效预览')
    ElementsPreviewCard({ theme: $$.theme, caption: '原速观察控件；快速反转承接当前画面，中途减少动画会立即静态。',
      content: (): void => { this.motionControls($$); } })
  }
  @Builder private heading(title: string) { Text(title).fontSize(18).fontWeight(FontWeight.Medium).width('100%') }
  @Builder private buttonVariants($$: SxxwThemeContent) {
    Flex({ wrap: FlexWrap.Wrap }) {
      SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '主要按钮', onAction: (): void => { this.clicks++; } }).margin({ right: 8, bottom: 8 })
      SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '次级按钮', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.clicks++; } }).margin({ right: 8, bottom: 8 })
      SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '描边按钮', variant: SxxwButtonVariant.Outlined, onAction: (): void => { this.clicks++; } }).margin({ right: 8, bottom: 8 })
      SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '图文按钮', leadingIcon: SxxwElementIconKind.Search, onAction: (): void => { this.clicks++; } }).margin({ right: 8, bottom: 8 })
      SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '文字按钮', variant: SxxwButtonVariant.Text, onAction: (): void => { this.clicks++; } })
    }
  }
  @Builder private buttonSizes($$: SxxwThemeContent) {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(this.sizes, (size: SxxwElementSize) => {
        SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: `${size}`, controlSize: size, onAction: (): void => { this.clicks++; } }).margin({ right: 8, bottom: 8 })
      }, (size: SxxwElementSize): string => `${size}`)
    }
  }
  @Builder private buttonStates($$: SxxwThemeContent) {
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '可切换加载', isLoading: this.buttonLoading, onAction: (): void => { this.clicks++; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '禁用不触发', isDisabled: true, onAction: (): void => { this.clicks++; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '加载不触发', isLoading: true, onAction: (): void => { this.clicks++; } })
    Row({ space: 8 }) {
      SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '开始加载', variant: SxxwButtonVariant.Text, onAction: (): void => { this.buttonLoading = true; } })
      SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '结束加载', variant: SxxwButtonVariant.Text, onAction: (): void => { this.buttonLoading = false; } })
    }
    Text(`已操作 ${this.clicks} 次`).id('elements-action-count')
  }
  @Builder private inputSample($$: SxxwThemeContent) {
    SxxwInput({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.textValue, label: '通用输入', placeholder: '输入中文后切换外观', textController: this.inputController,
      onSelectionChange: (start: number, end: number): void => { this.inputSelectionStart = start; this.inputSelectionEnd = end; }, clearable: true, clearLabel: '清除输入',
      onValueChange: (text: string): void => { this.textValue = text; this.inputEvents++; } })
    Text(`已选中 ${Math.abs(this.inputSelectionEnd - this.inputSelectionStart)} 个字符`).id('elements-input-selection')
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '填入示例文字', variant: SxxwButtonVariant.Text, onAction: (): void => { this.textValue = '宿主更新文本'; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '选择部分文本', variant: SxxwButtonVariant.Text, isDisabled: this.textValue.length < 4,
      onAction: (): void => { this.inputController.setTextSelection(1, 4); } })
    Text(`用户编辑 ${this.inputEvents} 次`).id('elements-input-status')
  }
  @Builder private inputStates($$: SxxwThemeContent) {
    SxxwInput({ theme: $$.theme, reduceMotion: this.reduceMotion, value: '只读内容可选择复制', label: '只读输入', isReadOnly: true })
    SxxwInput({ theme: $$.theme, reduceMotion: this.reduceMotion, value: '禁用内容', label: '禁用输入', isDisabled: true })
    SxxwInput({ theme: $$.theme, reduceMotion: this.reduceMotion, value: '', label: '外部错误', error: '错误由宿主提供', hint: '错误优先显示' })
  }
  @Builder private searchSample($$: SxxwThemeContent) {
    SxxwSearchInput({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.searchValue, label: '搜索内容', placeholder: '输入原始搜索文本', clearLabel: '清除搜索',
      onValueChange: (text: string): void => { this.searchValue = text; }, onSearch: (text: string): void => { this.lastResult = `搜索原文：「${text}」`; } })
  }
  @Builder private secureSample($$: SxxwThemeContent) {
    SxxwSecureInput({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.secureValue, label: '安全文本', textController: this.secureController,
      onSelectionChange: (start: number, end: number): void => { this.secureSelectionStart = start; this.secureSelectionEnd = end; }, passwordVisible: this.passwordVisible,
      showPasswordLabel: '显示安全文本', hidePasswordLabel: '隐藏安全文本',
      onValueChange: (text: string): void => { this.secureValue = text; },
      onVisibilityChange: (visible: boolean): void => { this.passwordVisible = visible; } })
    Text(`已选中 ${Math.abs(this.secureSelectionEnd - this.secureSelectionStart)} 个字符`).id('elements-secure-selection')
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '选择部分安全文本', variant: SxxwButtonVariant.Text, isDisabled: this.secureValue.length < 4,
      onAction: (): void => { this.secureController.setTextSelection(1, 4); } })
    Text(this.passwordVisible ? '当前显示文本' : '当前隐藏文本').id('elements-secure-status')
  }
  @Builder private secureReadOnlySample($$: SxxwThemeContent) {
    SxxwSecureInput({ theme: $$.theme, reduceMotion: this.reduceMotion, value: '只读安全样例', label: '只读安全输入', isReadOnly: true })
  }
  private selectedTitle(): string { return this.choices.find((option: SxxwElementOption): boolean => option.id === this.selected)?.label ?? '未匹配'; }
  @Builder private checkboxSample($$: SxxwThemeContent) {
    SxxwCheckbox({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.checked, label: '勾选选项', onValueChange: (value: boolean): void => { this.checked = value; this.choiceEvents++; } })
    SxxwCheckbox({ theme: $$.theme, reduceMotion: this.reduceMotion, value: true, label: '禁用复选', isDisabled: true })
    Text(this.checked ? '当前已勾选' : '当前未勾选').id('elements-checkbox-status')
  }
  @Builder private switchSample($$: SxxwThemeContent) {
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.switched, label: '标准开关', onValueChange: (value: boolean): void => { this.switched = value; this.choiceEvents++; } })
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.switched, label: '紧凑开关', controlSize: SxxwSwitchSize.SM, onValueChange: (value: boolean): void => { this.switched = value; this.choiceEvents++; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '反转外部值', variant: SxxwButtonVariant.Text, onAction: (): void => { this.switched = !this.switched; } })
    Text(`用户变更 ${this.choiceEvents} 次`).id('elements-selection-status')
  }
  @Builder private switchStates($$: SxxwThemeContent) {
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: false, label: '关闭状态' })
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: true, label: '开启状态' })
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: false, label: '禁用关闭', isDisabled: true })
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: true, label: '禁用开启', isDisabled: true })
  }
  @Builder private segmentSamples($$: SxxwThemeContent) {
    ForEach(this.variants, (variant: SxxwSegmentedVariant) => {
      ForEach(this.segmentSizes, (size: SxxwSegmentedSize) => {
        Text(`${variant} · ${size}`).fontSize(12)
        SxxwSegmented({ theme: $$.theme, reduceMotion: this.reduceMotion, options: this.choices, value: this.selected, selectedLabel: '已选中', variant: variant, controlSize: size,
          onSelect: (option: SxxwElementOption): void => { this.choose(option); }, onReselect: (_option: SxxwElementOption): void => { this.reselectEvents++; } })
      }, (size: SxxwSegmentedSize): string => size)
    }, (variant: SxxwSegmentedVariant): string => variant)
  }
  @Builder private segmentControls($$: SxxwThemeContent) {
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '重排选项', variant: SxxwButtonVariant.Text,
      onAction: (): void => { this.choices = [this.choices[1], this.choices[0], this.choices[2]]; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '切换选项标签', variant: SxxwButtonVariant.Text,
      onAction: (): void => {
        this.alternativeLabels = !this.alternativeLabels;
        this.choices = this.choices.map((option: SxxwElementOption): SxxwElementOption => new SxxwElementOption(option.id, option.id === 'one' ? (this.alternativeLabels ? '一号' : '第一项') : option.id === 'two' ? (this.alternativeLabels ? '二号' : '第二项') : '禁用项', option.disabled));
      } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '切换第二项禁用', variant: SxxwButtonVariant.Text,
      onAction: (): void => {
        this.secondDisabled = !this.secondDisabled;
        this.choices = this.choices.map((option: SxxwElementOption): SxxwElementOption => new SxxwElementOption(option.id, option.label, option.id === 'two' ? this.secondDisabled : option.disabled));
      } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '设置失配值', variant: SxxwButtonVariant.Text, onAction: (): void => { this.selected = 'missing'; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '恢复第一项', variant: SxxwButtonVariant.Text, onAction: (): void => { this.selected = 'one'; } })
    Text(`当前：${this.selectedTitle()}，重选 ${this.reselectEvents} 次`).id('elements-segment-status')
  }
  @Builder private cardSample($$: SxxwThemeContent) {
    SxxwCard({ theme: $$.theme, content: (): void => { this.cardContent($$); } })
  }
  @Builder private cardContent($$: SxxwThemeContent) {
    Text('内容卡片').fontSize(18).fontWeight(FontWeight.Medium)
    Text('复用主题间距和表面色，内容由宿主自由组合。').fontSize(14).lineHeight(22)
    SxxwBadge({ theme: $$.theme, label: '已就绪', tone: SxxwStatusTone.Success })
  }
  @Builder private badgeSample($$: SxxwThemeContent) {
    Flex({ wrap: FlexWrap.Wrap }) {
      SxxwBadge({ theme: $$.theme, label: '信息' }).margin({ right: 8, bottom: 8 })
      SxxwBadge({ theme: $$.theme, label: '成功', tone: SxxwStatusTone.Success }).margin({ right: 8, bottom: 8 })
      SxxwBadge({ theme: $$.theme, label: '警告', tone: SxxwStatusTone.Warning }).margin({ right: 8, bottom: 8 })
      SxxwBadge({ theme: $$.theme, label: '错误', tone: SxxwStatusTone.Error })
    }
  }
  @Builder private dividerSample($$: SxxwThemeContent) {
    Text('横向分隔').fontSize(14)
    SxxwDivider({ theme: $$.theme })
    Row({ space: 12 }) { Text('左侧内容'); SxxwDivider({ theme: $$.theme, vertical: true }); Text('右侧内容') }
  }
  @Builder private stateSample($$: SxxwThemeContent) {
    SxxwEmpty({ theme: $$.theme, reduceMotion: this.reduceMotion, title: '暂无内容', message: '宿主提供空态说明。' })
    SxxwStateView({ theme: $$.theme, reduceMotion: this.reduceMotion, kind: SxxwStateKind.Error, title: '暂时无法展示', actionLabel: '重试', onAction: (): void => { this.lastResult = '已请求重试'; } })
    SxxwStateView({ theme: $$.theme, reduceMotion: this.reduceMotion, kind: SxxwStateKind.Loading, title: '正在加载' })
  }
  @Builder private skeletonContent() {
    TextInput({ text: this.skeletonText, placeholder: '骨架切换时保留输入' }).id('elements-skeleton-input')
      .onChange((text: string): void => { this.skeletonText = text; })
  }
  @Builder private skeletonBlocks($$: SxxwSkeletonContent) {
    Column({ space: 8 }) {
      SxxwSkeleton({ theme: $$.theme, clock: $$.clock, blockWidth: 200, blockHeight: 40 })
      SxxwSkeleton({ theme: $$.theme, clock: $$.clock, reduceMotion: this.skeletonChildReduce, blockWidth: 140, blockHeight: 16 })
      SxxwSkeleton({ theme: $$.theme, clock: $$.clock, isActive: !this.skeletonChildInactive, blockWidth: 120, blockHeight: 16 })
    }
  }
  @Builder private skeletonSample($$: SxxwThemeContent) {
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.skeletonLoading, label: '显示骨架', onValueChange: (value: boolean): void => { this.skeletonLoading = value; } })
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.reduceMotion, label: '减弱动画', onValueChange: (value: boolean): void => { this.reduceMotion = value; } })
    SxxwSkeletonView({ theme: $$.theme, isLoading: this.skeletonLoading, reduceMotion: this.reduceMotion,
      content: (): void => { this.skeletonContent(); }, skeleton: ($$: SxxwSkeletonContent): void => { this.skeletonBlocks($$); } })
  }
  @Builder private progressSample($$: SxxwThemeContent) {
    SxxwProgress({ theme: $$.theme, label: '正在加载示例内容', reduceMotion: this.reduceMotion })
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.reduceMotion, label: '减弱动画', onValueChange: (value: boolean): void => { this.reduceMotion = value; } })
  }
  @Builder private dialogSample($$: SxxwThemeContent) {
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.preventDismiss, label: '宿主暂时拒绝关闭', onValueChange: (value: boolean): void => { this.preventDismiss = value; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '打开对话框', onAction: (): void => { this.openDialog(); } })
  }
  @Builder private dialogContent($$: SxxwThemeContent) {
    Text('确认、取消和关闭分别返回类型化结果。').fontSize(this.themeController.theme.scalar('font.size.s14'))
      .fontColor($$.theme.color(SxxwColorToken.contentSecondary).toRGBA()).width('100%').id('elements-dialog-motion-content')
  }
  @Builder private sheetContent($$: SxxwThemeContent) {
    Text('面板内容由宿主构建，关闭后只返回一次结果。').fontSize(14).lineHeight(22).id('elements-sheet-motion-content')
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '完成面板', onAction: (): void => { this.sheetSession.action('done'); } })
  }
  @Builder private sheetSample($$: SxxwThemeContent) {
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '打开底部面板', onAction: (): void => { this.openSheet(); } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '打开选择面板', variant: SxxwButtonVariant.Tonal, onAction: (): void => { this.openChoice(); } })
  }
  @Builder private menuSample($$: SxxwThemeContent) {
    SxxwMenu({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '打开操作菜单', options: this.choices, selectedId: this.selected,
      onSelect: (option: SxxwElementOption): void => { this.selected = option.id; this.lastResult = `已选择：${option.label}`; } })
    SxxwMenu({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '空菜单不可打开', options: [] })
    SxxwMenu({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '全部禁用不可打开', options: [new SxxwElementOption('disabled', '禁用项', true)] })
  }
  @Builder private appbarActions($$: SxxwThemeContent) {
    SxxwIconButton({ theme: $$.theme, reduceMotion: this.reduceMotion, icon: SxxwElementIconKind.Search, label: '顶部栏搜索', onAction: (): void => { this.lastResult = '已请求搜索'; } })
  }
  @Builder private appbarSample($$: SxxwThemeContent) {
    SxxwAppBar({ theme: $$.theme, reduceMotion: this.reduceMotion, title: '示例标题', leadingIcon: SxxwElementIconKind.Back, leadingLabel: '示例返回请求',
      onLeading: (): void => { this.lastResult = '已请求返回，由宿主决定导航'; }, actions: (): void => { this.appbarActions($$); } })
  }
  @Builder private tabbarSample($$: SxxwThemeContent) {
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.equalTabs, label: '等宽排列', onValueChange: (value: boolean): void => { this.equalTabs = value; } })
    if (this.customTabLabel) {
      SxxwTabBar({ theme: $$.theme, reduceMotion: this.reduceMotion, options: this.choices, value: this.tab, equalWidth: this.equalTabs, selectedLabel: '已选中',
        isDisabled: this.disableTabs, showDivider: this.tabDivider, label: composedTabLabel,
        onSelect: (option: SxxwElementOption): void => { this.tab = option.id; this.choiceEvents++; }, onReselect: (_option: SxxwElementOption): void => { this.reselectEvents++; } })
    } else {
      SxxwTabBar({ theme: $$.theme, reduceMotion: this.reduceMotion, options: this.choices, value: this.tab, equalWidth: this.equalTabs, selectedLabel: '已选中',
        isDisabled: this.disableTabs, showDivider: this.tabDivider,
        onSelect: (option: SxxwElementOption): void => { this.tab = option.id; this.choiceEvents++; }, onReselect: (_option: SxxwElementOption): void => { this.reselectEvents++; } })
    }
    Text(`当前标签：${this.choices.find((option: SxxwElementOption): boolean => option.id === this.tab)?.label ?? '未匹配'}，重选 ${this.reselectEvents} 次`).id('elements-tab-status')
    Text(`选择操作 ${this.choiceEvents} 次`).fontSize(13).id('elements-tab-events')
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.customTabLabel, label: '组合图标与标签', onValueChange: (value: boolean): void => { this.customTabLabel = value; } }).id('elements-tab-custom-label')
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.disableTabs, label: '禁用整组标签', onValueChange: (value: boolean): void => { this.disableTabs = value; } }).id('elements-tab-disabled')
    SxxwSwitch({ theme: $$.theme, reduceMotion: this.reduceMotion, value: this.tabDivider, label: '显示底部分隔线', onValueChange: (value: boolean): void => { this.tabDivider = value; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '重排标签', variant: SxxwButtonVariant.Text,
      onAction: (): void => { this.choices = [this.choices[2], this.choices[1], this.choices[0]]; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '修改标签文案', variant: SxxwButtonVariant.Text,
      onAction: (): void => { this.choices = this.choices.map((option: SxxwElementOption): SxxwElementOption => new SxxwElementOption(option.id, option.id === 'two' ? '第二项更新文案' : option.label, option.disabled)); } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '切换失配标签', variant: SxxwButtonVariant.Text, onAction: (): void => { this.tab = 'missing'; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '删除当前标签', variant: SxxwButtonVariant.Text,
      onAction: (): void => { this.choices = this.choices.filter((option: SxxwElementOption): boolean => option.id !== this.tab); } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '清空标签项目', variant: SxxwButtonVariant.Text, onAction: (): void => { this.choices = []; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '恢复标签示例', variant: SxxwButtonVariant.Text,
      onAction: (): void => { this.tab = 'one'; this.choices = [new SxxwElementOption('one', '第一项'), new SxxwElementOption('two', '第二项'), new SxxwElementOption('disabled', '禁用项', true)]; } })
  }
  @Builder private layerContent() { Text('点击蒙层由宿主决定关闭。').padding(16).width('100%').height(180) }
  @Builder private glassSample($$: SxxwThemeContent) {
    Stack({ alignContent: Alignment.Bottom }) {
      Scroll() {
        Column({ space: 16 }) {
          Text(this.glassTabs.find((tab: SxxwLiquidGlassTab): boolean => tab.id === this.glassValue)?.label ?? '').fontSize(24).fontWeight(FontWeight.Medium).width('100%')
          ForEach([1, 2, 3, 4, 5, 6, 7, 8], (index: number) => {
            Column({ space: 8 }) {
              Text('内容示例 ' + index).fontSize(18).fontWeight(FontWeight.Medium)
              Text('滚动背景，观察底栏材质与标签。').fontSize(14)
            }.width('100%').height(112).justifyContent(FlexAlign.Center).borderRadius(16)
              .backgroundColor($$.theme.color(index % 3 === 0 ? SxxwColorToken.brandDefaultOpacity : index % 3 === 1 ? SxxwColorToken.upPositiveOpacity : SxxwColorToken.warningDefaultOpacity).toRGBA())
          }, (index: number): string => String(index))
        }.padding({ left: 16, right: 16, top: 20, bottom: SXXW_GLASS_EXTENT }).width('100%')
      }.width('100%').height('100%').id('elements-glass-background')
      SxxwLiquidGlassTabBar({ theme: $$.theme, tabs: this.glassTabs, value: this.glassValue, reduceMotion: this.reduceMotion,
        rtl: this.glassRtl, isActive: this.glassActive, reduceTransparency: this.glassReduceTransparency, selectedLabel: '已选中',
        onSelect: (tab: SxxwLiquidGlassTab): void => { this.glassEvents++; if (this.glassAccept) { this.glassValue = tab.id; } } })
        .id('elements-motion-target-glass')
        .onTouch((event: TouchEvent): void => {
          if (event.type === TouchType.Down) {
            if (this.motionProbe === undefined) { this.motionProbe = new ElementsMotionProbe(this.getUIContext()); }
            this.motionProbe.start('glass', 'pointer');
          }
          this.motionProbe?.observeTouch(event);
        })
    }.width('100%').height(360).borderRadius(16).clip(true)
    Text(`当前：${this.glassTabs.find((tab: SxxwLiquidGlassTab): boolean => tab.id === this.glassValue)?.label ?? ''}，操作 ${this.glassEvents} 次`).id('elements-glass-status')
    SxxwSwitch({ theme: $$.theme, value: this.glassAccept, reduceMotion: this.reduceMotion, label: '宿主接受选择', onValueChange: (value: boolean): void => { this.glassAccept = value; } }).id('elements-glass-accept')
    SxxwSwitch({ theme: $$.theme, value: this.glassRtl, reduceMotion: this.reduceMotion, label: '从右向左排列', onValueChange: (value: boolean): void => { this.glassRtl = value; } }).id('elements-glass-rtl')
    SxxwSwitch({ theme: $$.theme, value: this.reduceMotion, reduceMotion: true, label: '减少动画', onValueChange: (value: boolean): void => { this.reduceMotion = value; } }).id('elements-glass-reduce')
    SxxwSwitch({ theme: $$.theme, value: this.glassActive, reduceMotion: this.reduceMotion, label: '底栏保持活动', onValueChange: (value: boolean): void => { this.glassActive = value; } }).id('elements-glass-active')
    SxxwSwitch({ theme: $$.theme, value: this.glassReduceTransparency, reduceMotion: this.reduceMotion, label: '减少透明效果', onValueChange: (value: boolean): void => { this.glassReduceTransparency = value; } }).id('elements-glass-transparency')
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '程序化切换底栏', variant: SxxwButtonVariant.Text,
      onAction: (): void => { this.glassValue = this.glassValue === 'discover' ? 'profile' : 'discover'; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '重排底栏项目', variant: SxxwButtonVariant.Text,
      onAction: (): void => { this.glassTabs = [this.glassTabs[2], this.glassTabs[1], this.glassTabs[0]]; } })
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '修改底栏文案', variant: SxxwButtonVariant.Text,
      onAction: (): void => {
        this.glassTabs = this.glassTabs.map((tab: SxxwLiquidGlassTab): SxxwLiquidGlassTab => new SxxwLiquidGlassTab(tab.id,
          tab.id === 'updates' ? '消息更新' : tab.label, tab.iconKind, tab.imageSource, tab.selectedIconKind, tab.selectedImageSource));
      } })
    Text('API12兼容磨砂；系统原生沉浸光感在独立API26预览中展示。').fontSize(12).fontColor($$.theme.color(SxxwColorToken.contentSecondary).toRGBA())
  }
  @Builder private mainTabsSample($$: SxxwThemeContent) {
    Navigation(this.mainTabNavigation) {
      SxxwMainTabs({ tabs: this.mainTabs, value: this.mainTabValue, content: mainTabSamplePage,
        onSelect: (tab: SxxwMainTab): void => {
          this.mainTabRequests++;
          if (this.mainTabAccept) { this.mainTabValue = tab.id; }
        } }).width('100%').height('100%').id('elements-main-tabs')
    }.title('原生导航标题').titleMode(sxxwNavigationTitleMode(this.largeNavigationTitle ? SxxwNavigationBarStyle.Large : SxxwNavigationBarStyle.Inline))
      .hideBackButton(true).mode(NavigationMode.Stack).width('100%').height(320)
    Text(`当前：${this.mainTabValue}，请求 ${this.mainTabRequests} 次`).id('elements-main-tab-status')
    SxxwSwitch({ theme: $$.theme, value: this.mainTabAccept, label: '宿主接受选择',
      onValueChange: (value: boolean): void => { this.mainTabAccept = value; } }).id('elements-main-tab-accept')
    SxxwSwitch({ theme: $$.theme, value: this.largeNavigationTitle, label: '大标题',
      onValueChange: (value: boolean): void => { this.largeNavigationTitle = value; } }).id('elements-main-tab-title-mode')
    SxxwButton({ theme: $$.theme, label: '程序化切换', variant: SxxwButtonVariant.Text,
      onAction: (): void => { this.mainTabValue = this.mainTabValue === 'home' ? 'profile' : 'home'; } }).id('elements-main-tab-programmatic')
    SxxwButton({ theme: $$.theme, label: '重排标签', variant: SxxwButtonVariant.Text,
      onAction: (): void => { this.mainTabs = this.mainTabs.slice().reverse(); } }).id('elements-main-tab-reorder')
  }
  @Builder private layerOverlay($$: SxxwThemeContent) {
    if (this.overlayVisible) { SxxwOverlay({ theme: $$.theme, onBackdrop: (): void => { this.overlayVisible = false; this.lastResult = '已收到背景点击'; } }) }
  }
  @Builder private layersSample($$: SxxwThemeContent) {
    SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '显示局部蒙层', onAction: (): void => { this.overlayVisible = true; } })
    SxxwLayerStack({ content: (): void => { this.layerContent(); }, layers: (): void => { this.layerOverlay($$); } }).height(180).width('100%')
  }
  @Builder private sample($$: SxxwThemeContent) {
    if (this.category === 'icon') {
      Row({ space: 12 }) {
        SxxwIconButton({ theme: $$.theme, reduceMotion: this.reduceMotion, icon: SxxwElementIconKind.Search, label: '搜索图标操作', tooltip: '搜索', onAction: (): void => { this.clicks++; } })
        SxxwIconButton({ theme: $$.theme, reduceMotion: this.reduceMotion, icon: SxxwElementIconKind.Search, label: '禁用图标操作', isDisabled: true, onAction: (): void => { this.clicks++; } })
      }
      Text(`已操作 ${this.clicks} 次`).id('elements-icon-count')
    } else if (this.category === 'input') { this.inputSample($$) }
    else if (this.category === 'search') { this.searchSample($$) }
    else if (this.category === 'secure') { this.secureSample($$) }
    else if (this.category === 'checkbox') { this.checkboxSample($$) }
    else if (this.category === 'switch') { this.switchSample($$) }
    else if (this.category === 'segmented') { this.segmentSamples($$) }
    else if (this.category === 'card') { this.cardSample($$) }
    else if (this.category === 'badge') { this.badgeSample($$) }
    else if (this.category === 'divider') { this.dividerSample($$) }
    else if (this.category === 'state') { this.stateSample($$) }
    else if (this.category === 'skeleton') { this.skeletonSample($$) }
    else if (this.category === 'progress') { this.progressSample($$) }
    else if (this.category === 'dialog') { this.dialogSample($$) }
    else if (this.category === 'sheet') { this.sheetSample($$) }
    else if (this.category === 'menu') { this.menuSample($$) }
    else if (this.category === 'appbar') { this.appbarSample($$) }
    else if (this.category === 'tabbar') { this.tabbarSample($$) }
    else if (this.category === 'glass') { this.glassSample($$) }
    else if (this.category === 'mainTabs') { this.mainTabsSample($$) }
    else if (this.category === 'layers') { this.layersSample($$) }
  }
  @Builder private body($$: SxxwThemeContent) {
    Column({ space: 24 }) {
      Column({ space: 8 }) {
        Text(this.title()).fontSize(24).fontWeight(FontWeight.Medium)
        Text(this.descriptions.get(this.category) ?? '选择组件查看样式、状态与可操作示例。')
          .fontSize(14).lineHeight(22.4).fontColor($$.theme.color(SxxwColorToken.contentSecondary).toRGBA())
      }.alignItems(HorizontalAlign.Start).width('100%')
      if (this.category.length === 0) {
        SxxwButton({ theme: $$.theme, label: 'P1 扩展通用控件', variant: SxxwButtonVariant.Tonal,
          onAction: (): void => { this.getUIContext().getRouter().pushUrl({ url: 'pages/ElementsP1' }); } }).width('100%').id('open-elements-p1')
        Column({ space: 8 }) {
          ForEach(this.components, (component: SxxwElementOption) => {
            Button(component.label, { type: ButtonType.Normal }).width('100%').constraintSize({ minHeight: 56 })
              .fontSize(14).fontColor($$.theme.color(SxxwColorToken.contentPrimary).toRGBA())
              .backgroundColor($$.theme.color(SxxwColorToken.backgroundWidget).toRGBA()).borderRadius(8)
              .border({ width: 1, color: $$.theme.color(SxxwColorToken.borderPrimary).toRGBA() })
              .onClick((): void => { this.activate(component.id); })
          }, (component: SxxwElementOption): string => component.id)
        }.width('100%')
      } else if (this.showMotionLab && this.hasMotionLab()) {
        this.motionLab($$)
      } else if (this.category === 'button') {
        this.heading('四种外观')
        ElementsPreviewCard({ theme: $$.theme, caption: 'Filled / Tonal / Outlined / Text，共用主题与用户事件契约。', content: (): void => { this.buttonVariants($$); } })
        this.heading('五档尺寸')
        ElementsPreviewCard({ theme: $$.theme, caption: '视觉高度 28 / 32 / 36 / 40 / 48，触控区域独立保留。', content: (): void => { this.buttonSizes($$); } })
        this.heading('状态与操作')
        ElementsPreviewCard({ theme: $$.theme, caption: '加载与禁用阻止操作，加载期间保留原内容占位。', content: (): void => { this.buttonStates($$); } })
      } else {
        this.heading('交互预览')
        ElementsPreviewCard({ theme: $$.theme, caption: '直接操作组件，切换右上角外观对照黑色与亮色样式。', content: (): void => { this.sample($$); } })
        if (this.category === 'input') {
          this.heading('状态对照')
          ElementsPreviewCard({ theme: $$.theme, caption: '只读允许阅读复制，禁用禁止编辑，错误文案由宿主提供。', content: (): void => { this.inputStates($$); } })
        }
        if (this.category === 'secure') {
          this.heading('只读安全文本')
          ElementsPreviewCard({ theme: $$.theme, caption: '隐藏时仍使用掩码，不提供复制明文或旁路可访问性文本。', content: (): void => { this.secureReadOnlySample($$); } })
        }
        if (this.category === 'switch') {
          this.heading('状态对照')
          ElementsPreviewCard({ theme: $$.theme, caption: '开启、关闭与禁用分开表达；禁用不会伪造变更。', content: (): void => { this.switchStates($$); } })
        }
        if (this.category === 'segmented') {
          this.heading('选项更新')
          ElementsPreviewCard({ theme: $$.theme, caption: '稳定 ID 保留选择，重排、失配与恢复均由宿主控制。', content: (): void => { this.segmentControls($$); } })
        }
        if (this.category === 'dialog' || this.category === 'sheet' || this.category === 'menu' || this.category === 'search' || this.category === 'layers' || this.category === 'appbar' || this.category === 'state') {
          Text(this.lastResult).fontSize(13).fontColor($$.theme.color(SxxwColorToken.contentSecondary).toRGBA()).id('elements-result')
        }
      }
    }.alignItems(HorizontalAlign.Start).width('100%').constraintSize({ maxWidth: 820 })
      .padding({ left: this.viewportWidth >= 900 ? 40 : 20, right: this.viewportWidth >= 900 ? 40 : 20, top: this.viewportWidth >= 900 ? 32 : 24, bottom: 32 })
  }
  @Builder private catalog($$: SxxwThemeContent) {
    Column() {
      Row() {
        SxxwIconButton({ theme: $$.theme, reduceMotion: this.reduceMotion, icon: SxxwElementIconKind.Back, label: this.category.length > 0 ? '返回组件目录' : '返回主题目录',
          onAction: (): void => { if (this.category.length > 0) { this.activate(''); } else { this.getUIContext().getRouter().back(); } } }).id('elements-back')
        Text('Elements').fontSize(18).fontWeight(FontWeight.Medium).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
        SxxwButton({ theme: $$.theme, reduceMotion: this.reduceMotion, label: this.showMotionLab ? '样式' : '动效', variant: SxxwButtonVariant.Text, controlSize: SxxwElementSize.XS, isDisabled: !this.hasMotionLab(),
          onAction: (): void => { this.stopDemoClock(); this.showMotionLab = !this.showMotionLab; this.scrollController.scrollTo({ xOffset: 0, yOffset: 0 }); } }).id('elements-motion-lab')
        SxxwMenu({ theme: $$.theme, reduceMotion: this.reduceMotion, label: '组件目录', options: this.components,
          onSelect: (option: SxxwElementOption): void => { this.activate(option.id); } }).id('elements-catalog-menu')
        SxxwIconButton({ theme: $$.theme, reduceMotion: this.reduceMotion, icon: $$.theme.appearance === SxxwAppearance.Dark ? SxxwElementIconKind.Sun : SxxwElementIconKind.Moon,
          label: $$.theme.appearance === SxxwAppearance.Dark ? '切换到浅色预览' : '切换到深色预览',
          onAction: (): void => { this.themeController.setMode($$.theme.appearance === SxxwAppearance.Dark ? SxxwThemeMode.Light : SxxwThemeMode.Dark); } }).id('elements-theme-toggle')
      }.width('100%').height(56).flexShrink(0).backgroundColor($$.theme.color(SxxwColorToken.backgroundWidget).toRGBA())
        .border({ width: { bottom: 1 }, color: $$.theme.color(SxxwColorToken.borderPrimary).toRGBA() })
      Scroll(this.scrollController) { this.body($$) }.align(Alignment.Top).layoutWeight(1).width('100%')
      SxxwDialog({ theme: $$.theme, reduceMotion: this.reduceMotion, session: this.dialogSession, title: '通用确认', closeLabel: '关闭对话框',
        content: (): void => { this.dialogContent($$); },
        actions: [new SxxwElementAction('cancel', '取消', SxxwButtonVariant.Text), new SxxwElementAction('confirm', '确认')],
        onAction: (action: SxxwElementAction): void => { if (action.id === 'cancel') { this.dialogSession.cancel(SxxwDismissReason.Cancel); } else { this.dialogSession.action(action.id); } },
        onRequestClose: (reason: SxxwDismissReason): void => { if (!this.preventDismiss) { this.dialogSession.cancel(reason); } else { this.lastResult = '已收到关闭请求，宿主暂时保留对话框'; } } })
      SxxwSheet({ theme: $$.theme, reduceMotion: this.reduceMotion, session: this.sheetSession, title: '通用底部面板', closeLabel: '关闭面板', content: (): void => { this.sheetContent($$); } })
      SxxwChoiceSheet({ theme: $$.theme, reduceMotion: this.reduceMotion, session: this.choiceSession, title: '选择一个选项', options: this.choices, closeLabel: '取消选择' })
    }.width('100%').height('100%').backgroundColor($$.theme.color(SxxwColorToken.backgroundPage).toRGBA())
      .onAreaChange((_previous: Area, current: Area): void => { this.viewportWidth = Number(current.width); })
  }
  build() {
    Column() { SxxwThemeScope({ controller: this.themeController, content: ($$: SxxwThemeContent): void => { this.catalog($$); } }) }.width('100%').height('100%')
  }
}
