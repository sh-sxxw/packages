# @sxxw/elements

依赖 `@sxxw/theme` 的原生 ArkUI P0/P1 通用控件 HAR，包含系统主标签容器和独立玻璃栏。兼容/目标声明保持 API 12，使用 SDK API 26 编译。P1 的结果见 [P1 验收记录](../../P1_VALIDATION.md)。

## 接入

在消费模块的 [oh-package.json5](../../examples/catalog/oh-package.json5) 中按实际相对路径引入 `@sxxw/theme` 与 `@sxxw/elements`。按 [App 主题接入](../../../docs/app-theme.md) 在窗口根部配置一次品牌色。页面背景、自有组件的标题和 Elements 按钮都使用当前 `$$.theme`。

```ts
import {
  SxxwAppearance, SxxwColor, SxxwColorToken, SxxwThemeConfig, SxxwThemeContent,
  SxxwThemeController, SxxwThemeMode, SxxwThemeOverrides, SxxwThemeScope
} from '@sxxw/theme';
import { SxxwButton } from '@sxxw/elements';

@Entry
@Component
struct Index {
  private controller: SxxwThemeController = new SxxwThemeController(
    new SxxwThemeConfig(SxxwThemeMode.System, new SxxwThemeOverrides()
      .withColor(SxxwColorToken.brandDefault, SxxwColor.fromHex('#7755CC'))));

  aboutToDisappear(): void { this.controller.dispose(); }

  @Builder
  private appearanceControl($$: SxxwThemeContent) {
    Column() {
      Text('外观').fontColor($$.theme.color(SxxwColorToken.brandDefault).toRGBA())
      SxxwButton({ theme: $$.theme, label: '切换明暗', onAction: (): void => {
        const dark = this.controller.theme.appearance === SxxwAppearance.Dark;
        this.controller.setMode(dark ? SxxwThemeMode.Light : SxxwThemeMode.Dark);
      } })
    }
  }

  @Builder
  private settingsPage($$: SxxwThemeContent) {
    Column() {
      this.appearanceControl($$)
    }.width('100%').height('100%')
      .backgroundColor($$.theme.color(SxxwColorToken.backgroundPage).toRGBA())
  }

  build() {
    Column() {
      SxxwThemeScope({ controller: this.controller,
        content: ($$: SxxwThemeContent): void => { this.settingsPage($$); } })
    }
  }
}
```

在 `@Builder` 间原样转发 `$$`，避免缓存首次解析的主题。跨路由时由窗口宿主向各页注入同一控制器，只在宿主销毁时释放。通过 `controller.setConfig(...)` 更换品牌色，核对已打开页面的标题和按钮常态背景一起更新。画廊的 `Elements`、`ElementsP1` 各自创建控制器用于独立预览，业务页面不要照搬。

ArkUI API 12/V1 的 callback 和 controller 在组件生命周期内保持稳定；普通函数参数不是可用的 `@Prop`，不依赖父级每次创建的新函数来刷新捕获快照。需要更换逻辑时让稳定闭包在调用时读取宿主字段：

```ts
private currentHandler: () => void = (): void => {};
// 之后可由宿主更换 this.currentHandler，稳定闭包每次读取最新字段。
SxxwButton({ theme: theme, label: '操作', onAction: (): void => { this.currentHandler(); } })
```

`theme` 和值通过 ArkUI `@Prop` 同步。选项是 `SxxwElementOption(id, label, disabled)`，稳定 ID 是值，不是位置；重复 ID 在初次与更新时均抛错。空列表收起，失配值不自动选首项。UI 回调返回完整选项数据；`@Prop` 可能复制对象，不承诺与宿主对象的 `===` 身份。没有字符串化索引或隐藏的业务值转换。

## P0 控件

| 能力 | 公开入口与关键配置 |
| --- | --- |
| Button | `SxxwButton`；Filled/Tonal/Outlined/Text，未指定 `controlSize` 时继承 theme，显式档位 28/32/36/40/48，`isDisabled` / `isLoading` / `onAction` |
| IconButton | `SxxwIconButton`；必填可读 `label`，本库矢量 `icon` 或宿主 `imageSource` / `glyph`，默认主题control.iconSize=20、contentPrimary、radius.iconButton；长按 tooltip |
| Input | `SxxwInput`；受控 `value`、label/placeholder/prefix/suffix/hint/error、clearable、只读/禁用、原生 selection controller |
| Search / Secure | `SxxwSearchInput` 原样搜索；`SxxwSecureInput` 的显隐值由宿主持有，不在切换时重设文本 |
| Checkbox / Switch | `SxxwCheckbox` / `SxxwSwitch`；宿主值与变更回调；Switch md40×24、sm28×16，thumb18/12 |
| Segmented | `SxxwSegmented`；sm/md × Brand/Neutral/Ghost，选择与重选分开，禁用项保留状态但不可选 |
| Card / Badge / Divider | `SxxwCard` 组合内容、`SxxwBadge` 四种带文字状态、`SxxwDivider` 横/竖分隔 |
| Empty / StateView | `SxxwEmpty` / `SxxwStateView`；宿主标题/说明/动作，空态/错误/加载不读取业务服务 |
| Skeleton | 独立 shimmer 的 `SxxwSkeleton`、共享 clock 的 `SxxwSkeletonGroup`、始终保留内容实例的 `SxxwSkeletonView` |
| Progress | `SxxwProgress`；圆形不定进度，`diameter` / label / reduceMotion；减弱动画时显示静态原生弧，不隐藏、不显示虚构百分比 |
| Dialog | `SxxwDialog` + 宿主 `SxxwPresentationSession`；内容、actions、关闭请求与一次性结果 |
| Sheet / ChoiceSheet | `SxxwSheet` 组合内容、`SxxwChoiceSheet` 类型化选项；取消不选中 |
| Menu | `SxxwMenu` 原生锚定菜单；空/全禁用不可开，取消不调用选择 |
| AppBar / TabBar | `SxxwAppBar` 只通知 leading 动作；`SxxwTabBar` 等宽或滚动、120ms标签/焦点与160ms显露，选择/重选分开，不拥有页面 |
| MainTabs | `SxxwMainTabs` 承载宿主页面，以稳定 ID 受控选择。`sxxwNavigationTitleMode` 为宿主的系统导航栏配置 inline 或 large 标题 |
| LiquidGlassTabBar | `SxxwLiquidGlassTabBar`。栏体 64vp，标准总高 88vp，支持拖动、备用选中图标和兼容磨砂 |
| Overlay / Layers | `SxxwOverlay` 仅通知背景点击；`SxxwLayerStack` 只组织当前容器层级 |

Checkbox / Switch 保留真实原生选择节点与语义，以本库绘制层承载紧凑勾形、spring、挤压；Segmented 使用一个共享指示块。宿主拒绝受控值时恢复原值，不把内部的原生 toggle 值变更视作最终选择。

没有自动业务请求、校验、钱包或账户文案，也不依赖 route。组件构建或绑定弹层不会自动执行页面导航。

## P1 扩展通用控件

P1 继续从当前作用域消费同一 theme，不添加 token 或平行样式系统。

| 能力 | 公开入口与关键契约 |
| --- | --- |
| Radio | `SxxwRadioGroup`；稳定 `SxxwElementOption`、120ms easeOut选择标记、选择/重选、方向键/Home/End、跳过禁用项、RTL；空列表不创建选项，失配值不选首项 |
| 三态 Checkbox | `SxxwMixedCheckbox` + `SxxwCheckState`；unchecked→checked→mixed→unchecked，保留 P0 Bool API；实际裁短勾线与横线、240/220ms/弹跳和120ms角色颜色 |
| Slider | `SxxwSlider` + `SxxwSliderConfiguration(min,max,step?)`；有限有序范围和有限跨度，值clamp，网格包含max、等距向大；start/change/end/cancel独立，程序更新静默 |
| 单日 / 日期区间 | `SxxwDatePicker` / `SxxwDateRangePicker`；`SxxwCivilDate` / `SxxwCivilDateRange` / `SxxwDateRangeDraft`，草稿与确认分离，取消保留已提交值，类型化禁用日与范围边界；可选 `inline: true` 复用同一日历/草稿，默认仍为锚定面板 |
| Popup / Popover / Tooltip | `SxxwPopover` / `SxxwTooltip` + 局部 `SxxwPresentationSession`；原生锚定/焦点/Back，内容Builder，直接显示/隐藏，普通Popup不套Menu动画；默认Above且不添加阴影，高度受可用视口限制，显式方向和 `maxHeight` 保留 |
| Progress | `SxxwDeterminateProgress`；线形默认，可选Circular，有限值clamp0…1、undefined不定，确定值160ms；Circular默认24/描边2.4、不定75%弧1000ms，线形30%段1400ms；减少动画保留静态等待形，不推断完成事件 |
| Count / Dot Badge | `SxxwCountBadge` / `SxxwDotBadge`；整数非负count、cap默认99、零默认隐藏、显式showZero；Dot要求可读label |
| Input 组合 | `SxxwNumberInput` 数字串、`SxxwInputPair` 独立240/96输入与8间隔、`SxxwInputAction` 局部动作；宿主保有值、controller和动作；Number可选 `actionLabel/actionIcon/onAction` 复用原输入的尾部动作，有操作名称时默认显示省略号图标 |

局部`@Builder`创建的节点归当前页管理时，使用本页`@State`接收同一controller的theme，并在本页生命周期订阅/注销；Scope继续负责WithTheme。不能假设另一个View的`@Prop`代理自动为本页登记观察依赖。完整接入见catalog的`ElementsP1.ets`，换肤不重建key或输入。

数字串的分组符只用于展示。光标紧跟分组符时，首次退格只跨到符号前，规范值保持且值回调为零。再次退格由原生编辑器删除前一数字。改变分隔符会分别映射选区的两个端点，保留分组符两侧的光标位置。删除和 pre-IME 钩子兼容 API 12，输入法组合期间保留当前展示。分批构建、模型和原生证据见 [P1 验收记录](../../P1_VALIDATION.md)。

```ts
// 宿主状态：@State date: SxxwCivilDate | undefined;
// 本页观察状态：@State previewTheme: SxxwTheme = this.controller.theme;
// 宿主资源：private dateSession = new SxxwPresentationSession();
SxxwDatePicker({ theme: this.previewTheme, value: this.date,
  initialMonth: new SxxwCivilDate(2026, 12, 1),
  constraints: new SxxwDateConstraints(new SxxwCivilDate(2026, 12, 1),
    new SxxwCivilDate(2027, 1, 31), [new SxxwCivilDate(2026, 12, 10)]),
  session: this.dateSession, label: '日期', confirmLabel: '确认', cancelLabel: '取消',
  onDraftChange: (draft: SxxwCivilDate): void => { this.preview = draft.key; },
  onConfirm: (date: SxxwCivilDate): void => { this.date = date; } })
```

日期仅使用公历年/月/日，支持1…9999，不经JS Date或UTC转换。先选更早的第二日会重设起点；跨禁用日、旧起点被约束禁用时也重设为此次合法日，不交换两端或自动提交。范围内部检查显式禁用集合，不逐天遍历整个域。外部值更新重置草稿，同值换肤与文案刷新保留草稿；约束失效保留原值但禁用确认。日期trigger视觉高32、暗/亮圆角8/4、尾部calendar图标14/间距6，独立响应区至少48且Popup间距仍从32高视觉边缘计算；面板明/暗圆角6/8、宽268，160ms easeOut淡入/上移4/scale .96→1，120ms easeIn反向退出，确认回调等实际退场后交付；同步closed重开不会覆盖上一轮已锁定结果。

Popup原生层负责首选方向与翻转，库在API12路径通过实际`UIContext.getWindowName()`找到当前ownerWindow，监听本窗口的安全区、尺寸和固定软键盘高度；按实测内容几何限制Scroll并补偿offset，保留12vp视口边距。缓存的原生Popup内容通过稳定`@Observed`/`@ObjectLink`对象消费最新主题、草稿、动效和可用视口，关闭卸载解除本实例监听。库不调用进程getLastWindow、不更改宿主全局键盘模式，也未引入API15的keyboardAvoidMode；固定键盘造成气泡沿箭头方向大幅平移、箭头已不能指向锚点时，保留原content/editor并隐藏箭头；未平移的普通弹出仍按首选方向显示。浮动键盘、2in1等额外形态需另验。

原生Popup按内容自然测量；包含百分比Input的表单须由宿主给出首选有限宽，不能假设松约束下的`100%`就是气泡内宽。内容context提供可选只读`maxContentWidth`，由库按`min(publicMaxWidth,扣除12vp边距的窗口可用宽)−2×contentPadding`计算并截到非负。示例表单取`min(256,maxContentWidth)`，随窄视口收缩；普通短文本Tooltip继续自然测量，不统一撑成280宽。实例Builder传递使用词法箭头保留宿主this，全局纯context模板可直接传递。

可选 `onDraftChange` 只报告用户实际改变的不可变日期/起止快照；程序同步、重开、主题和约束刷新不冒充用户草稿事件。区间回调可携带仅有start的未完成草稿，和 `onConfirm` 完成范围明确分离。回调在内部草稿赋值后执行，允许宿主预览、换肤或更新约束，返回后不再次覆盖宿主状态。

Slider 相邻网格包含最后不足step的一段，因此0/3/6/9/10上减小10得到9。手势start读取宿主初始规范值，change/end/cancel为请求值；同手势相同请求不重复change，pointerCancel只发cancel、不发end，禁用/失活/卸载静默清理。API12原生Slider保留其百分比角色，以额外可读文本提供真实业务域的值/min/max；没有将normalized百分比伪装成业务域原生AX值。辅助与键盘离散调整按相邻业务网格处理，指针跟踪期间键盘调整不会中断当前手势。三态在API12使用可本地化状态文字，未用布尔checked谎报mixed；真实读屏行为仍需独立验证。

数字输入的宿主规范串使用`.`、无分组，不转Double/金额，保留`-`、`.`、`-.`和小数末尾零。分隔符必须是不同的单个非代理UTF16码元，不能是数字或负号。活动marked/composing期间保留原文本和选区；提交时先按输入原先显示的分隔符解析，再按最新格式显示，双端/反向选区分别映射。原生API12的预编辑元数据由P0 Input可选`onEditingChange`传递；原有`onValueChange`时序和次数不改变。模型覆盖不等于真实拼音输入法验收。输入对宽窄更新保持同一Flex及两个TextInput，窄时保留240/96首选宽度（各自最多容器宽）整项换行，不把两个输入都拉满。

双端映射是模型能力；原生分隔符切换时选区端点折叠（collapse）的已知问题本轮未修，同editor/focus保留用例不等于原生选区端点保留证明。

## 样式与原生适配

颜色/语义/组件角色、文字档位、间距和圆角复用现有 theme，不新增平行色板。`SxxwElementStyle` 的显式颜色、字体、padding、radius 优先于主题。原生宿主仍可使用 ArkUI 外层布局修饰符。

Button 未指定尺寸时消费 theme 的 control.height / iconSize、LabelLarge、spacing.base、radius.button；显式尺寸沿参考五档配方，图文单行溢出省略。支持 `leadingIcon`、宿主 `imageSource` 或文字前缀。按压和悬停时，Filled 采用 `brandDefaultDim`，Tonal 采用 `buttonTonalHover`，Outlined/Text 采用 `overlayHover`。各档前景色和外层最小 48vp 触控区保持稳定。Checkbox 图形 16vp、圆角方形；Switch 图形 md40×24 / sm28×16；两者真实图形与至少 48vp 命中区分开，相邻控件不叠加热区。Segmented 的紧凑视觉外留纵向命中区；md 等宽需要有界宽度，sm 长标签由宿主组合横向滚动。禁用文字始终使用 segmentedDisabled 角色，包括保留的选中项。单项普通文字不强制 Inter 或导入参考字体。

图标是本库原创以16vp为坐标基准的Path几何，不引入字体或品牌资产。Path 指令使用物理 px，按当前 UIContext 的 `vp2px` 换算，布局和线宽仍用 vp；不能把固定 0…16 指令误当作 16vp。选项业务值保持稳定 ID；标签或 disabled 等展示数据改变时，只更新对应按钮节点的渲染 key，避免 ArkUI ForEach 保留旧项；单纯主题/选中值更新不重建 Input 或 Scope。API 12 的选中按钮通过宿主可本地化的 `selectedLabel` 描述选中状态，没有无保护调用 API 13 `accessibilitySelected`。

Input 首期为单行；不格式化、trim 或清洗输入法候选。默认高40、文字12，圆角亮4/暗8，独立使用 radius.input 显式覆盖或 r4/r8，避免 Button 圆角覆盖影响 Input。默认亮色正常边框透明、聚焦 inputValue，暗色正常 borderPrimary、聚焦 contentFaint；错误优先于默认焦点状态，显式 style.outline 仍最高。外部 `TextInputController` 仅供宿主控制光标/选择，组件不释放宿主资源。只读使用可复制的原生 Text 适配 API 12，切换只读会替换编辑节点，因此不承诺跨只读切换保持编辑焦点/选区；单纯换肤或安全显隐保持同一个 TextInput。清除使用14vp圆形负形图形与inputClear/inputClearHover角色120ms，眼睛16vp；两者采用28vp高透明按钮，不再把40vp输入行撑到48。水平方向仍预留各自48vp响应槽，垂直响应区扩至48，不与相邻动作重叠；这比参考24vp的清除布局槽更宽，是明确的原生触控适配。原生 showPassword 会折叠选区，组件通过 API 12 postFrameCallback 在渲染后恢复既有选区；新编辑、失焦、禁用/只读、后续显隐或卸载会阻止过时恢复，不重写文本或主动抢焦点。隐藏的只读安全输入仍使用掩码，关闭复制与明文可访问性文本。`onSelectionChange` 报告原生选区变化，包括通过 controller 设置与恢复的选区，不等同于用户编辑事件。禁用/只读均关闭清除与显隐动作。密码的初始显隐、文案由宿主提供，库不默认定义“密钥”业务。

SkeletonView 始终挂载内容，loading 从开始即禁用交互并排除其子树语义，180ms 交接保留同一实例。它与参考 ASkeletonView 加载时卸载内容的行为不同，刻意保护宿主编辑状态。独立 block 使用原生 1.4 秒 shimmer clock；Group 每组只使用一条 clock，经显式 `$$: SxxwSkeletonContent` builder 上下文提供 `clock / phase / active / theme`。推荐组内 block 传 `clock: $$.clock`，通过同组只读订阅接收实际每帧相位，避免 API12 多层 BuilderParam 传 primitive 时冻结，也不新建独立 clock；可选 clock 字段保留旧显式上下文字面量的类型兼容。子块自身的 reduceMotion/isActive/可见性仍可单独停止绘制，不影响同组其它块。API12 无可选 @Consume，未引入全局组注册表。字体缩放、系统减少动画与宿主可访问性策略仍需按设备验证，不能据普通截图声明读屏通过。

## 动效与减少动画

下列配方依据参考控件与实际 Flutter SDK 默认，使用 ArkUI API12 原生 animator 和本库几何实现。日格颜色120ms是Swift/鸿蒙共同增强；参考日格及外层disabled/邻月Opacity直接更新，不将该增强写成参考原有效果。快速改值从当前呈现值续接，`reduceMotion=true` 中途落到最终状态；离屏停止、后台暂停、卸载取消并解除当前 UIContext 窗口监听，不使用全局当前窗口或 JS 周期计时器。`reduceMotion` 是宿主策略，未声称已接入所有系统可访问性设置。

| 控件 | 配方与平台适配 |
| --- | --- |
| Button / IconButton | 状态颜色、可控边框/圆角/文字样式 200ms linear；保留原生按压反馈，不新增 bounce。Button loading 在减少动画、不活动、不可见或后台时保留可见静态弧。IconButton `animateForeground=false` 可直接消费宿主已插值的前景色。 |
| Checkbox | 选中240ms、取消220ms；勾形选中延迟80ms再160ms easeOut，取消120ms easeIn；220ms 弹跳至1.18/.88再归1，颜色120ms standard。16vp 绘制层保留独立48vp原生热区与焦点。 |
| Switch | 220ms cubic(.34,1.56,.64,1)；thumb md18→21→18 / sm12→14→12，45%分段；颜色120ms standard。 |
| Segmented | 一个220ms spring 指示块同时插值位置与宽高；文字/hover120ms standard；重排读取新布局，失配值清除指示块。 |
| Input / Search / Secure | 默认边框、底色、圆角及前后缀颜色120ms standard；清除/显隐 IconButton 旁路第二次200ms前景动画。编辑节点、选区恢复与值所有权契约不变。 |
| TabBar | 标签/整项底边/焦点外框120ms easeOut，14/body=400、16/8 padding、2vp底边；超出可见范围时仅滚动标签条160ms easeOut；用户触摸打断旧滚动，不移动外层页面。 |
| Skeleton | 1400ms linear 移动渐变；内容与骨架180ms linear 交接；加载/就绪反转从当前透明度续接。 |
| Dialog | 居中150ms入/出 fade easeOut；scrim ease，不新增scale。 |
| Sheet | 显式底部面板220ms入 cubic(.32,.72,0,1)，180ms出 easeIn、下移自身高度0.3；scrim160/150ms ease。 |
| ChoiceSheet | Material对应250ms入/200ms出，纵向位移cubic(0,0,.2,1)，scrim随route ease，不新增面板淡入。 |
| Menu | 真实 `bindMenu` / Menu / MenuItem 保留原生锚定、焦点与长列表滚动；可控内容300ms容器与错开单项渐入，unit=1/(n+1.5)。API12不能拦截原生菜单退出，外壳进退场及退出时长沿用系统；未称完整迁移Flutter300ms反向interval。减少动画立即停止内容层插值，系统外壳仍由OS控制。 |

2026-12-02 P0 已用 CLI26/SDK26 实际构建 elements HAR、默认 catalog HAP 与独立 native26 HAP，17项纯逻辑测试通过。API26 phone 模拟器按不可变HAP分层完成10类P0×normal/reverse/reduce的原生几何/颜色/透明度检查；旧Skeleton/Tab记录中不足的扫光/颜色证明已被新clock/标签定向取证替代。新增global组合标签、选项更新/删除/清空、Skeleton子scope、7组玻璃触摸/受控/RTL检查，以及先看到spring实际位移再中断的原生帧检查通过。独立API26预览已验证真实浮动留白、标准外壳切换、暗色标题/卡片像素与缓存Scroll节点保留。最终P0默认HAP另外定向重跑Input/Secure/Segmented三组：中文输入两次换肤保持同一原生节点/焦点，安全显隐保持同一节点与3→3→3部分选区，分段选择/重选、禁用和同ID选项更新通过。各HAP覆盖范围和SHA分别记录，不能把分层结果称最终HAP重跑全部历史用例；详见[P0验证记录](../../../docs/elements-validation.md)。Card / Badge / Divider 无参考独立动画，不新增装饰动画。P1使用新的分组和HAP证据，不继承历史通过标签。

## 标签栏与玻璃主底栏

TabBar 的动态 `label` 支持直接传入全局纯上下文 `@Builder` 模板，模板读取单对象 `$$: SxxwTabBarContent`（option/theme/foreground/font/iconSize/selected/focused/disabled）。原生已证明组合图标/文字在同一节点上响应中间前景色。捕获 Host `this` 的多层 Builder（含 `@LocalBuilder`）在此 API12 路径会冻结初始样式，不承诺其动态响应；普通事件回调的稳定词法闭包约定不受此限制。模板是组件生命周期内稳定配置；示例切换模板会重建该栏并保留宿主选择值，没有逐帧重建 label。`showDivider` 默认true、`isDisabled`控制整组、`semanticName`提供每项宿主语义名。动态选项按ID查当前完整数据，不依赖最初的ForEach对象；重排、文案/禁用更新与失配不选首项。

```ts
private destinations: SxxwLiquidGlassTab[] = [
  new SxxwLiquidGlassTab('discover', '发现', SxxwElementIconKind.Search),
  new SxxwLiquidGlassTab('profile', '我的', SxxwElementIconKind.Moon)
];
// 宿主持有 @State selectedId；点击与重选均请求一次，不创建页面。
SxxwLiquidGlassTabBar({ theme: $$.theme, tabs: this.destinations, value: this.selectedId,
  reduceMotion: this.reduceMotion, selectedLabel: '已选中',
  onSelect: (tab: SxxwLiquidGlassTab): void => { this.selectedId = tab.id; } })
```

玻璃项目列表必须非空，ID 和文案非空，ID 唯一且 `value` 有效。同帧 `tabs`、`value` 更新在渲染后合并校验。宿主提供 `iconKind` 或模板 `imageSource`，也可传入 `selectedIconKind` 或 `selectedImageSource` 添加备用选中图标。栏体高 64vp，两侧和顶部各 20vp，底部 4vp，`SXXW_GLASS_EXTENT` 为 88vp。宿主负责额外安全区与正文避让。

未选和选中图文使用互补的胶囊裁切，备用图标随选择淡入淡出。普通点击按下时显示压力反馈，抬手后开始移动。拖动持续预览，抬手按最终坐标及最近 40ms 的速度确定目标。胶囊或图标开始朝目标变化后报告请求，尚未交付的连续请求保留最新目标。重选仍报告，宿主拒绝后恢复已提交值。普通触摸取消只清除按压，已拖动时取最近项，后台、不活动和卸载时清除待交付选择。`reduceMotion` 直接更新视觉后交付，`isActive` 和 `isDisabled` 阻断输入，`reduceTransparency` 使用不透明的主题背景。

`SxxwMainTabs` 使用系统 `Tabs` 呈现 1 至 5 个标签页。`SxxwMainTab(id, title, icon?)` 接受可访问标题与可选资源图标或 `TabBarSymbol`。通过 `content: ($$: SxxwMainTabContent) => void` 按稳定 ID 构建页面。宿主持有 `value`，在 `onSelect` 中提交切换或继续保留旧值。程序更新不产生请求。标签重排按 ID 复用连接中的页面。首次配置需要有效的 `value`，后续无效更新保留之前的标签和选择，宿主可在同帧更新目标列表与选择。

```ts
Navigation(this.pathStack) {
  SxxwMainTabs({ tabs: this.tabs, value: this.selectedId, content: mainTabPage,
    onSelect: (tab: SxxwMainTab): void => { this.selectedId = tab.id; } })
}.title(this.title).titleMode(sxxwNavigationTitleMode(SxxwNavigationBarStyle.Large))
```

`Inline` 对应 ArkUI `Mini`，`Large` 对应随滚动收起的 `Free`。宿主原有 `Navigation` 继续拥有导航栈、返回操作和标题内容。

API26增强为独立 `glassPreview` product / bundle，使用真正横向 `Tabs` 的 End 浮动栏和 `systemMaterial`，不改变default API12 SDK或catalog。其系统Tabs外壳与独立玻璃组件的几何、动效和材质参数差异分别验证，不声称光学等价。接入、构建与启动见 [原生玻璃预览](../../examples/native-glass-preview/README.md)，第三方参考许可见 [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES.md)。

### 2026-12-04 Swift / 鸿蒙 P1 对齐变更

Radio与三态的图形起点为行首、标签间距6、文字12、有效行48；Radio外框16/1.2、内点8和可见焦点框独立绘制。Slider标签从视觉顶部33开始，正文40/带标签自然高至少46，复用既有网格、数值与事件算法。日历宽268、padding10、翻月视觉22/响应48、星期至少24、日期至少30，无行列间距；随字体自然增高，确认/取消有效行48、视觉32，面板不额外显示草稿串。

`inline: true` 的Date/Range只切换展示容器，复用相同Panel、Draft、禁用边界及草稿回调；确认向宿主请求值并在本帧后回读最新提交值，同值拒绝恢复提交高亮；revision/generation保护更新的用户草稿、翻月、取消、重入改写和卸载。取消从宿主提交值恢复草稿。默认 `inline: false` 的原生Popup、局部session、退场后结果及关闭重开语义保持。内联分支不打开session。Number的尾部动作沿用原编辑对象，禁用/只读不执行填入；格式化、组合态和展示分组符删除路径未改。

对齐批次保留生产 Draft 与 inline 确认/取消 hook 四项轻量测试，增加两项生产参数复制、真实改变与清空回归，模型共 52/52。Calendar 复用稳定 WrappedBuilder，Visual 独立观察动画策略。min/max、规范化 disabled 集合及完整有序 weekLabels 等值时保留 Draft 中的原参数引用，真实变化仍更新。之后的行为批次增加了大负起点 Slider 离散网格和数字分隔符切换时的选区修复。两批的构建、测试和设备证据见 [P1 验收记录](../../P1_VALIDATION.md)。

## 弹层与生命周期

`SxxwDialog` / Sheet / ChoiceSheet 通过当前组件的原生 `bindContentCover` 执行模态和 Back 拦截。控制器是宿主持有的局部 `SxxwPresentationSession`，不是导航栈或全局窗口单例。

```ts
private dialog = new SxxwPresentationSession();

// 用户动作中：
this.dialog.open().then((result: SxxwPresentationResult) => {
  // Action / Selected / Cancelled，取消另带 reason，空值不是成功选择。
});

// 组件常驻当前宿主树：
SxxwDialog({ theme: theme, session: this.dialog, title: '确认操作',
  actions: [new SxxwElementAction('confirm', '确认')], closeLabel: '关闭',
  onAction: (action: SxxwElementAction) => {
    // 自定义回调接管完成：可在宿主异步操作成功后再调用，组件不会自动再关一次。
    this.dialog.action(action.id);
  }
})
```

未提供 onAction/onSelect 时，默认操作完成 session；提供后由宿主决定何时完成，不把 Promise 或业务异常吞掉。自定义 `onRequestClose` 也是接管请求：可拒绝、等待，或调用 `session.cancel(reason)`。默认关闭区分 Back、Backdrop、CloseButton；宿主取消按钮应明确调用 `cancel(Cancel)`，不能仅凭文字“取消”推断行为。程序结束、确认与取消竞争只完成一次；挂载呈现宿主后，第一次完成锁定结果，退场/原生关闭后交付 Promise。closing 期间重复 open 仍返回原 Promise；卸载结束等待者，并保留已先锁定的确认/选择结果。纯模型未挂 presenter 时保持即时结算。订阅异常与通知中的同步取消不破坏返回值或其它订阅者。

原生 cover 使用 `ModalTransition.NONE`，由当前组件控制上述内容与遮罩进退场；结果交付晚于退场，过期 native callback 不能关闭下一次呈现。宿主拥有 slot 内 controller/业务资源，不由库销毁。Overlay 自身不负责模态焦点或关闭。焦点恢复、真实键盘和读屏的实际覆盖以本轮原生证据为准。

## 构建与测试

在 Harmony 工作区执行：

```sh
node scripts/build-native.mjs elements
node scripts/build-native.mjs catalog
node tests/run-elements-tests.mjs
```

P1设备入口为 `python3 tests/run-native-p1.py`，参数同上，可用`--checks selection,slider,date,range,popovers,progress-badges,input,motion,gallery`按影响选择；`date-theme`可定向核对草稿触发的实际面板/触发器/文字颜色、节点身份和单次草稿事件。示例可由P0目录的“P1 扩展通用控件”进入，或首次启动Ability传 `--ps example elements-p1`；已运行实例先force-stop当前示例bundle。它保存本次HAP/测试源码SHA、真实uitest树/PNG和有界FrameNode呈现帧，不向SDK增加诊断属性。

可用`--motion-categories date,range --motion-modes normal,reverse,reduce`定向运行原断言，默认仍为五类/十五组合；`--gallery-categories date,range`保留trigger/inline明暗八目标的整卡可见断言。`inline-date,inline-range,calendar-disabled,waiting-motion`分别检查内联、禁用合成及独立圆环/线形呈现。P1定位采用有界小步Scroll，不放宽full-height、焦点或真实帧标准。

最终删除与程序打开定向入口为 `--checks input-backspace,slider-endpoint,popover-unavailable`。每批显式指定本任务target、对应HAP与全新产物目录；不要把旧build目录产物或旧summary当作当前源码的新执行结果。

可在已启动、解锁的专用模拟器运行可复现的原生测试（使用新产物目录）：

```sh
python3 tests/run-native-elements.py \
  --hdc /absolute/path/to/hdc --target '<Connected目标>' \
  --hap examples/catalog/build/default/outputs/default/catalog-default-unsigned.hap \
  --artifacts /tmp/sxxw-elements-native-new
```

动效帧入口是 `tests/run-native-elements-motion.py`，玻璃/原生26/模板与删除边界入口是 `tests/run-native-navigation.py --suite glass|native26|supplementary|tab-removal`；各自 `--help` 列出明确目标、已安装HAP和新产物目录。动效截图为真实JPEG，文件头校验成功才计入；请求延迟与耗时有记录，不把请求时刻当精确曝光时刻。FrameNode样本来自原生呈现树，不用纯数学进度代替；有界采样仅在example内，不暴露SDK诊断属性。

原始交互脚本通过真实 HDC/uitest 输入、点击、系统 Back、布局与 PNG 检查；`--checks` 可定向重跑发生变化的组。它要求明确目标、逐命令超时和全新目录，保存 HAP SHA、原生运行 API 与命令记录，不读取旧 JSON 作为通过条件。

第一项是真实 elements HAR，第二项是消费两个 HAR 的 catalog HAP；Node 执行实际选项/结果模型、纯动效数学、glass数学与P1模型。Calendar草稿测试从生产文件提取原类，仅为未使用的theme默认字段使用空类适配，覆盖用户事件和关闭重开逻辑，不验证`@Observed`刷新或Popup渲染。所有Node检查都不编译ArkUI、不代替原生UI；Hypium及API12/真机运行未由这些结果证明。

### 动效迁移前的 P0 原生基线（2026-12-01）

最终 elements HAR 与 catalog HAP 均通过 CLI 26 / SDK API 26 的真实编译，模型测试 6/6。API 26 phone 模拟器的原生证据分批累计覆盖 10 个唯一行为组与 20 页预览遍历，不能把页面遍历当成全部交互状态验收，也不宣称最终 HAP 重跑过全部组：

| HAP SHA-256 | 本轮实际覆盖 |
| --- | --- |
| `5bf67a994d6022a16d18cd1acb01de137c35b137a8c1cb20fdddb7c873bd58d2` | Button、Input、SecureInput、Checkbox、Switch 五组；Segmented、Dialog、ChoiceSheet/Menu 三组。输入换肤与安全显隐保持原生节点、焦点和部分选区。 |
| `1b7c554bb64279f5df6f566bf4196fc63e3b2810ad3a579a211484d0013e8564` | 仅修 Progress 的 reduceMotion 可见静态分支后重新编译；Skeleton 内容保留/焦点隔离与 AppBar/TabBar/Overlay/State 动作组、Progress 普通/静态/换肤/StateView 使用处组，以及 20 页布局截图。 |
| `dd9a2d1c5b72a25422ec577eb39c26fd7d9d9efa0a3a68815c05939fb38d04dc` | 最终只修 Segmented md 选中背景满等宽槽与文字居中，sm 保持包内容；定向重跑完整 Segmented 行为组与选中样式 PNG，通过。其余组件源码沿用上述基线，未重跑无关组。 |

三次自动化 fixture 失败记录保留：自定义内容 Button 标签在子 Text 上、原生文本输入是在既有值上插入、reduceMotion 示例值跨页共享。修复定位/预置条件后保留原行为断言复验，没有把失败运行改记为通过。真实中文拼音预编辑、物理键盘、读屏、API 12 运行、真机与平板/2in1 未在本轮覆盖；工作区相对路径依赖已构建，不等同于独立 HAR 分发/发布验证。

完整分组证据与三端边界见 [elements 验证记录](../../../docs/elements-validation.md)。

catalog 入口“Elements 通用控件”进入组件目录，或通过原生菜单选择独立组件页。预览布局参考 a_elements 的 catalog / SamplePage / SpecPreviewFrame / UIKitPreviewCard：标题与说明、分组标题、预览与下方 caption、可调的状态与动作；不复制其源码、字体、品牌或交易演示。样式来源记录见 [仓库参考审计](../../../docs/reference-audit.md)。
