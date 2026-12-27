# sxxw_elements

P0 与 P1 通用控件，依赖同仓的 `sxxw_theme`。P1 包含日期、Slider 和数字串格式化等扩展；不包含交易控件或 route，也不初始化宿主服务。最低声明保持 Flutter 3.41 / Dart 3.11；发布源与新库许可尚未确定。

## 接入

按 [App 主题接入](../../../docs/app-theme.md) 在应用根部配置一次品牌色。页面背景、自有组件的标题和 Elements 按钮都读取当前主题。宿主直接依赖两个包。

```yaml
dependencies:
  sxxw_theme:
    path: /path/to/packages/flutter/packages/sxxw_theme
  sxxw_elements:
    path: /path/to/packages/flutter/packages/sxxw_elements
flutter:
  uses-material-design: true
```

```dart
import 'package:flutter/material.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

void main() => runApp(const App());

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final controller = SxxwThemeController(
    initial: SxxwThemeSettings(brandColor: const Color(0xFF7755CC)),
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SxxwThemeScope(
    controller: controller,
    child: Builder(builder: (context) {
      final theme = SxxwThemeScope.of(context);
      return MaterialApp(
        theme: theme.lightTheme,
        darkTheme: theme.darkTheme,
        themeMode: theme.mode,
        home: const SettingsPage(),
      );
    }),
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.sxxwColors[SxxwColorToken.backgroundPage],
    body: const Center(child: AppearanceControl()),
  );
}

class AppearanceControl extends StatelessWidget {
  const AppearanceControl({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = SxxwThemeScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final brand = context.sxxwColors[SxxwColorToken.brandDefault];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text('外观', style: TextStyle(color: brand)),
      SxxwButton(
        onPressed: () => theme.setMode(dark ? ThemeMode.light : ThemeMode.dark),
        child: const Text('切换明暗'),
      ),
    ]);
  }
}
```

把 `SxxwThemeScope` 放在 `MaterialApp` 上方，后续路由继承同一控制器，只有根节点负责释放。调用 `controller.setBrandColor(...)` 后，核对已打开页面的标题和按钮常态背景一起更新。[画廊](../../examples/catalog/README.md) 的 `ElementsPage` 为独立预览复制了初始设置，业务页面不要照搬。

图标使用 Flutter Material Icons。本包不携带中文字体或下载资源，画廊的字体只属于示例 App。

## P0 能力

| 组 | 公开入口 | 契约 |
| --- | --- | --- |
| Button | `SxxwButton` | filled/tonal/outlined/text，五档视觉尺寸，loading/disabled 不发送操作；加载保留文案占位和名称 |
| IconButton | `SxxwIconButton` | 必填非空本地化名称、tooltip、primary/disabled 角色、8 padding、controlIconSize、默认48热区 |
| Input | `SxxwInput` | controller/initialValue 互斥，标签/提示/错误、前后缀、清除、只读、显式多行 |
| SearchInput | `SxxwSearchInput` | 提交原始字符串，不 trim、防抖或请求 |
| SecureInput | `SxxwSecureInput` | `obscured`+`onObscuredChanged` 可受控；不传 obscured 时 initiallyObscured 只初始化临时状态；只读/禁用阻止显隐 |
| Checkbox | `SxxwCheckbox` | 受控二态，16 视觉方框、12 正文字重标签，标签与方框一次激活；本期不提供 mixed |
| Switch | `SxxwSwitch` | md 40×24 / sm 28×16，滑块 18/12，48×48 交互区；物理左关右开 |
| Segmented | `SxxwSegmented<T>` | sm/md × brand/neutral/ghost；变更/重选分开；中尺寸需要有界宽度 |
| Card | `SxxwCard` | 内容容器默认不可点击且无边框，显式 padding/border/color/radius/clip 优先 |
| Badge | `SxxwBadge` | info/success/warning/error 状态标签；不是计数角标 |
| Divider | `SxxwDivider` | 横/纵方向、缩进、非负有限厚度；不产生读屏节点 |
| Empty/StateView | `SxxwEmpty`、`SxxwStateView` | 外部标题/说明/图标/action；empty/error/loading；不推断业务状态 |
| Skeleton | `SxxwSkeleton`、`SxxwSkeletonGroup`、`SxxwSkeletonView` | 同组一个时钟；独立块使用本地时钟；内容保留实例，加载时隔离点击、焦点、语义和 ticker |
| Progress | `SxxwProgress` | 圆形不定进度，无虚构百分比；减弱动画时显示静态等待图形 |
| Dialog | `SxxwDialog`、`showSxxwDialog<T>` | 可滚动正文、窄屏/大字垂直动作、宿主关闭请求；返回类型化原因 |
| Sheet/ChoiceSheet | `SxxwSheet`、`showSxxwSheet<T>`、`showSxxwChoiceSheet<T>` | 键盘避让与有界滚动；选择保留原始 T；取消不提交选择 |
| Menu | `SxxwMenu<T>`、`SxxwActionMenu` | 选择与动作 API 分开；空/全禁用不打开；取消不选中；原生锚定与焦点 |
| AppBar | `SxxwAppBar` | 不自动推导 leading；返回/关闭由宿主传入，不持有页面栈 |
| TabBar | `SxxwTabBar<T>` | 滚动/等宽、下划线、受控选择与重选；不持有内容页 |
| Overlay/Layers | `SxxwOverlay`、`SxxwLayerStack` | 局部蒙层、可选 blur、稳定同层顺序；背景仅报告点击，不自行关闭 |

选择 API 使用不可变 `SxxwOption<T extends Object>`；复制列表并在 release 同样拒绝重复 value。空选项收起，缺失 value 不自动选择第一项。宿主必须提供稳定相等语义；不把泛型值转换为字符串索引。外部值更新不触发用户变化事件。Checkbox/Switch 缺省回调是只展示当前受控值，`enabled` 决定交互可用性。

## 样式与输入

颜色和语义角色读取现有 theme；字体保留宿主 family、缩放和基础字重，不强制 Inter。Button 优先级为调用处 `ButtonStyle` → 显式 size 几何配方 → `SxxwElementsTheme` 对应 variant → 组件 role 默认 → 原生 ButtonTheme 未接管字段。size 不传时继承宿主尺寸；传入时从现有 font/spacing 档位读取；名义字号不大于14使用 `font.weight.body`，大于14使用 `font.weight.heading`，宿主 ElementsTheme 与调用处显式字重优先。字号覆盖不改变名义档位分组。字体放大允许增长，不用 fixedSize 截断。调用处的局部文字样式继续合并字号、字重、family。

IconButton 显式使用 content.primary / content.disabled、spacing.s8 和 control.iconSize，覆盖原生 IconButtonTheme 的 secondary 默认；调用处 ButtonStyle 与 SxxwElementsTheme.iconButton 继续优先。Segmented 消费 segmentedOutline、segmentedHoverForeground 与 segmentedGhostHoverForeground，不把 ghost 悬停色替换为普通色。

`SxxwElementsTheme` 是可选的 ThemeExtension，仅提供各 variant 与 IconButton 的宿主样式入口；不是第二套颜色 token。常规颜色覆盖使用已有 theme。tonal 使用自己的组件角色，不被已有 Material filled 品牌背景覆写。

默认 Input 是12号字、12水平内距、48输入交互区内上下各留4的视觉表面（标准字号下40）；标签/辅助/错误与视觉表面间距为8。外部布局扣除4的热区补偿，不能把外padding再次设8而叠加成12。多行和大字自然增长。显式 `InputDecoration` 接管原生装饰外观，调用者决定该覆盖的布局。组件不格式化数字、不改 composing；controller 和 focusNode 的创建者负责释放，替换时解除旧监听，不释放外部对象。程序改 controller 不产生 onChanged；清除仅在 editable（enabled且非readOnly）、真实focused、非空时显示；激活发送一次 onChanged 和一次 onCleared。只读可阅读/选择，不能通过清除或显隐修改状态。

## 呈现、取消与资源

```dart
final answer = await showSxxwDialog<String>(
  context: context,
  builder: (context, handle) => SxxwDialog(
    title: '确认操作',
    content: const Text('内容由宿主提供。'),
    actions: [
      SxxwButton(
        variant: SxxwButtonVariant.text,
        onPressed: () => handle.dismiss(SxxwDismissReason.cancelled),
        child: const Text('取消'),
      ),
      SxxwButton(onPressed: () => handle.confirm('accepted'), child: const Text('确认')),
    ],
  ),
);
```

`SxxwDismissResult<T>` 区分 confirmed、cancelled、barrier、back、programmatic、hostRemoved；confirmed(null)（T 允许 null 时）与取消仍可区分。一个 `SxxwPresentationController<T>` 只能呈现一次。第一次关闭锁定结果，后续请求返回 false；公开 Future 在退场结束、overlay 内容卸载后交付，宿主此后才能释放仍在退场使用的编辑资源。Navigator 或呈现容器卸载时以 hostRemoved 结算；异常不转换成取消。发起调用的局部 Widget 消失、但 Navigator 仍存在时，Function API 不会自动关闭弹层；宿主应在离开前通过持有的 handle.dismiss 关闭，并在结果交付后释放呈现仍使用的资源。

默认使用当前 Navigator，`useRootNavigator` 显式可选；不查进程窗口，不依赖 route。`allowBack:false` 仅阻止用户返回，宿主仍能 close。异步动作不会自动关闭，宿主完成业务后再调用 confirm/dismiss。关闭回调是请求，库不会额外再次关闭。`SxxwThemeScope` 的 controller 更新会同步已显示 dialog/sheet 和 scrim；普通局部 Theme 在打开时捕获，动态模式推荐同一 SxxwThemeScope。Menu 使用 MenuAnchor/OverlayPortal 继承当前局部主题，LocalHistoryEntry 处理用户返回，关闭恢复可用锚点。

## 适配差异与验证

原 P0 按 `a_elements` 的职责、样式和动效独立实现；本次用户明确允许相关 Flutter 源码直接迁移后，TabBar 改为参考标签实现的适配，来源见 [记录](THIRD_PARTY_NOTICES.md)。没有迁入字体、品牌 SVG 或业务状态。SkeletonView 仍保留原内容实例，与参考加载时卸载的策略不同。键盘支持 Tab、Enter/Space 和原生焦点遍历；菜单增加 Escape 与上下键遍历，不宣称完整 ARIA tabs/roving tabindex。

| 控件 | 实际动效 |
| --- | --- |
| Checkbox | 勾选 240ms、取消 220ms；初次勾选延迟 80ms 后用 160ms 绘制勾形，取消 120ms；220ms 缩放至 1.18 / 0.88 再回到 1；表面颜色 120ms |
| Switch | 220ms `Cubic(.34,1.56,.64,1)` 位移；同周期滑块 md 18→21→18、sm 12→14→12 挤压，挂载也有挤压；颜色 120ms |
| Segmented | 一个按实际选项布局绘制的共享指示块，220ms 同上 spring，随值、文案、顺序、RTL、字体布局重新定向；文字颜色 120ms |
| Input / Search / Secure | 自绘边框及库提供的附属图标颜色 120ms `fastOutSlowIn`；不改文字、composing 或选区 |
| TabBar | 标签与下划线颜色 120ms easeOut；受控目标超出视口时 160ms easeOut 滚到可见位置 |
| Skeleton | 组内一个 1400ms 线性扫光时钟；就绪内容 180ms 淡入。再次 loading 立即隔离内容；独立 block 使用本地 1400ms 时钟，无宽度时须有界容器 |
| Dialog | 对应参考居中 Material Dialog：150ms 入/出 easeOut 淡入淡出，scrim ease |
| Sheet | 对应参考显式贴底 DialogPanel：220ms 上移淡入，`Cubic(.32,.72,0,1)`；180ms easeIn 淡出并下移自身高度的 0.3，scrim 160/150ms ease |
| ChoiceSheet | 对应参考 Material BottomSheet：250ms 入/200ms 出，`Cubic(0,0,.2,1)` 上下移动；scrim ease 与相同时长 |
| Menu | 对应参考 Material PopupMenu 默认 300ms：容器淡入、宽高揭示和逐项错开淡入；反向前 1/3 保持，随后按原间隔回收；锚定采用支持当前局部主题的 RawMenuAnchor |
| Button / IconButton | 保留 Material 状态颜色、焦点、按压和 ripple；没有额外 bounce。Card、Badge、Divider、AppBar 和局部 Overlay/Layers 不新增无参考来源的入场动画 |

上述有限动效快速改变目标时从当前画面重新定向；已入场弹层提前返回、菜单入场中取消同样保持连续。减少动画在当前帧切到静态目标，并停止本库计时；`TickerMode(enabled:false)` 停止相应有限动画与骨架时钟，组件卸载释放 controller。Flutter 的裸 `Offstage` 不传播可见性，宿主隐藏保留页面时应配合 TickerMode 或 `Visibility(maintainState:true, maintainAnimation:false)`。骨架组与独立块还在 App 后台停止时钟。按钮的 Material ripple 等平台反馈由 Flutter 维护。

组内单块仍遵循它所在子树的 `MediaQuery.disableAnimations` 和 `TickerMode`：该块静态展示，其他未受限的块继续消费同一共享时钟；解除限制后从当前组相位恢复，不重建内容或增加本地 ticker。组在后台发生宿主重建后，回前台也重新通知其子块消费共享相位。

Material 默认动效参数以 Flutter SDK 为依据；本库未使用较新的 `MenuAnchor.animated` API，`RawMenuAnchor` 在声明下限 [Flutter 3.41.0 源码](https://github.com/flutter/flutter/blob/3.41.0/packages/flutter/lib/src/widgets/raw_menu_anchor.dart) 中已存在。当前实测工具链见仓库兼容性文档，不能据此声称最低版本已运行验收。

```sh
flutter pub get
flutter analyze
flutter test
```

行为测试覆盖禁用、loading、一次事件、controller 所有权、组合范围/选择、显隐、重复/失配值、骨架保留、减少动画、弹层竞态/取消/卸载和局部主题；另有实际像素检查验证 warning 明暗前景与 loading 图形颜色。示例的目录、20 个专页、主题与输入保留另有测试；原生范围和失败尝试见[画廊验收](../../examples/catalog/README.md#elements-原生验收)。Widget/像素测试不等于系统输入法、实体机或读屏验收。

## P0 标签栏适配基线

SxxwTabBar 保留原 `SxxwOption<T>`、value、onChanged/onReselect、滚动/等宽及分隔线接口；新增独立 tab_bar.dart 实现，旧公开总入口保持有效。标签与整项下边框/focus outline 使用120ms easeOut，选中/焦点显露使用160ms easeOut；仅操作标签条的横向 ScrollPosition，已可见时保留用户手动位置。边框覆盖整项、禁用选中使用 disabled 角色，单行长文案省略，字号放大可提高行高。现有 icon 字段可显示宿主图标。快速更新从当前视觉继续，减少动画/TickerMode 停到终态。

本次 MainTabBar 已确认为主底栏场景，使用可选 [sxxw_elements_glass](../sxxw_elements_glass/README.md) 的 SxxwLiquidGlassTabBar，不另设普通 MainTabBar 类。core 不导入或依赖该扩展，保留原 P0 的依赖和最低支持。

TabBar 专项和原动画断言已运行；包级全量61项通过，包含原50项、标签/样式回归和焦点未选中显露的中途降级。焦点与已选项由同一显露owner协调，宿主value变化仍优先；减少动画或关闭TickerMode不会继续旧滚动。core分析无问题。后续iOS26.2原生定向验收5组通过，其中TabBar验证选择/重选、禁用、宿主更新不发事件、只滚动横向标签条、暗色RTL与失配无选择；没有重新验收全部P0或系统输入法。

2026-12-02 源码整理补充：核修 IconButton role/几何默认与 Input 清除可见条件；Card 无默认边框及 Segmented 的 outline/普通/ghost hover role 现有实现已保留。这些专项回归已纳入61项包级全量并通过。普通与navigation测试App通过arm64模拟器构建；新的5组原生结果只覆盖本次导航与玻璃场景，不沿用旧原生证据作扩大证明。

本次包级验证使用 `flutter test --concurrency=1 --reporter expanded`，未重跑theme包测试。core/可选glass/catalog分别61/6/8项通过，三处flutter analyze均无问题；日志与冻结清单位于 `/tmp/sxxw-flutter-final-packages/`。后续原生结果位于 `/tmp/sxxw-flutter-navigation-native/verified/`，测试脚本的两次取证/清理失败与修正均保留；首个提交场景的保持截图不代表启动屏或首个显示vsync录制。


## P1 通用扩展

P1复用既有theme与同一个core包，不增加第三方依赖。下列API已有实现；本轮合并源的验收见本节末尾，原P0历史结果单独保留。

| 能力 | API与控制权 |
| --- | --- |
| 单选 | `SxxwRadioGroup<T>`复用`SxxwOption<T>`，变化/重选分开，方向键和Home/End跳过禁用项 |
| 三态 | `SxxwCheckState`、`SxxwMixedCheckbox`，unchecked→checked→mixed→unchecked；P0 Bool Checkbox不变 |
| 数值 | `SxxwSlider`、`SxxwSliderScale`，有限clamp与可选step、最大端点、start/change/end/cancel、拒绝后归回 |
| 纯日期 | `SxxwCivilDate`、`SxxwCivilDateRange`、`SxxwDateConstraints`，不借DateTime或时区归一化 |
| 日期编辑 | `SxxwDateCalendar`/`SxxwDateRangeCalendar`内联草稿；`SxxwDatePicker`/`SxxwDateRangePicker`复用同一日历并锚定呈现 |
| 浮层 | `SxxwPopup<T>`/`SxxwPopover<T>`、`SxxwPopupController<T>`，结果复用`SxxwDismissResult<T>`；`SxxwTooltip`为同一底层的信息组合 |
| 展示 | `SxxwLinearProgress`/`SxxwCircularProgress` value=null为不定；`SxxwCountBadge`及`.dot`与状态Badge独立 |
| 输入组合 | `SxxwInputNumberFormat`、`SxxwNumberInput`、`SxxwInputPair`、`SxxwInputAction`、`SxxwInputAffixDivider` |

Slider网格总含max，例如0…10/step3为0/3/6/9/10；等距向大值。有限值夹到范围，NaN/Infinity和非法域拒绝；宿主同步静默。一次pointer取消只发cancel，生命周期清理不伪造用户事件。

日期默认weekdayLabels为周一到周日的英文缩写，`firstWeekday`为0…6（周一=0）；宿主可提供中文weekdayLabels、monthLabelBuilder、确认/取消与placeholder。严格验证1…9999 Gregorian日期，范围内部不能跨过disabledDates。约束使既有宿主值失效时保留原值并禁用确认；同值/theme更新保留草稿，外部值改变才重置。合法日期跨过禁用日时改为新anchor，避免困在旧起点。确认只请求写回，拒绝后回读原宿主值。可取消且仅结束一次。

`SxxwNumberInput.controller`存展示文本，`onChanged`报告使用`.`且不分组的规范字符串。`SxxwInputNumberFormat.canonicalize/display/reformat`可用于宿主同步；active composing保持原样且不提前报告规范值。不会转浮点、舍入或内置金额/精度规则。InputPair用同一Wrap保持子树身份，在240+8+96不足时整块换行。

普通Popup无额外入/退场，日期面板单独160ms easeOut入/120ms easeIn出，含淡入、y−4和scale .96；关闭结果在内容已退出后交付。count/dot不增加无参考装饰动画。参考实现见[来源说明](THIRD_PARTY_NOTICES.md)。


P1审查后的开发定向记录（2026-12-03）：当时仅运行 `flutter test --no-pub --concurrency=1 --reporter expanded --timeout=30s test/p1_review_regression_test.dart`，原9项通过。覆盖同一editor/controller在IME组合期间更换分隔符、反向选区与规范事件次数，日期确认后120ms退出完成才报告、退出期间保留草稿，重复点击/焦点/语义隔离，业务回调抛错与宿主卸载仍保留已锁确认，以及有界宿主内日期触发器的自然高度。这是完整验收前的历史开发记录，后续合并源结果另列。

回归证据保留在 `/tmp/sxxw-p1-flutter-review/`：`red2`是在合法48高锚点中重现的8失败/1通过；早先未限定锚点的弹层点击失败由独立自然高度回归覆盖，不用它证明业务回调问题。语义断言改用已发布根语义树，避免旧widget finder读到脱离树的缓存节点；`red3`揭示打开时遮罩屏蔽整棵内容的独立边界问题，补该边界后`red4`仍证明旧关闭行为在退出1ms保留tap/focus操作。`red5`重现延后提交时单日/范围草稿提前回跳；最后`green2-locked-draft`在原9项中增加草稿保留断言并全部通过。原始失败日志均保留，没有降低断言来通过。

Slider精度的早期开发定向验证：`flutter test --no-pub --concurrency=1 --reporter expanded --timeout=30s test/p1_slider_precision_regression_test.dart` 的原6项通过。旧实现实际5失败/1通过，覆盖最小正/负连续跨度、多个ULP的相邻移动、step极细导致无穷商、可表达的小域网格，以及负min十进制网格重复归一化；修复使用相同的 `min+n×step` 网格表达，无法按步长前进时才采用IEEE754相邻值。日志在 `/tmp/sxxw-p1-flutter-slider-precision/`，既有9项review断言未改。

2026-12-03最终合并源验收：core全量116项、catalog全量10项通过，两处`flutter analyze --no-pub`无问题。116项包含原P0的61项，以及P1模型9、控件11、动效4、审查15、精度12、选区4项；原9项review和6项precision断言保留。另补纯选区2→6、6→2不移动、分组符退格、非对称极值插值、短尾最大端点、巨大网格索引、Slider后台/减少动画与pointer竞争、Popup控制器替换和日历宿主月份同步。实际工具链为Flutter3.47.7 / Dart3.13.5。

同一合并源在iOS27.0专用模拟器上的5组原生引擎测试通过，包含原focus断言、同一EditableText、正反选区、两次退格、数值边界与日期/浮层结果；保留9张PNG。普通`elements_main.dart`入口独立串行构建、安装后校验全部81项bundle内容与kernel，再以XCUITest完成目录、Slider、日期、Popup和数字输入各明暗一图，另加范围触发器间距2图；12图均已实际检查，中文与选中态可读，当前402pt设备上日期末日和chevron无重叠。普通日期图覆盖内联草稿确认，锚定日期浮层由上述原生引擎用例覆盖。模拟器已关闭。

最终运行输入147项的SHA为`48de44fe20e018c6c694da891e9a95d4b317945fed1292f14c238396ad98bd6a`；源码、产物与分批证据见 [Flutter P1 验收记录](../../P1_VALIDATION.md)。较早iOS26.2批次的输入focus失败、冷启动未进入测试和普通App的误点/滚动定位失败均保留，不用当前iOS27结果回填历史。最低声明版本、Android、实体机、完整真人IME、VoiceOver/TalkBack尚未验收；framework/native engine编辑通道不能等同于这些路径。本轮未重启theme专项或可选glass专项。
