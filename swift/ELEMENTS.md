# Swift elements · P0

`SXXWElementsUIKit` 提供通用控件的唯一实现；`SXXWElementsSwiftUI` 只负责这些 UIKit 对象的生命周期、Binding、环境和呈现适配。直接依赖既有 theme，不依赖 route，不包含交易、钱包或网络行为。声明 iOS 13、Swift tools 5.9 / Swift 5 模式；示例宿主为 iOS 15。声明下限与本轮实际运行版本分别记录。

## 接入与所有权

```swift
import SXXWElementsUIKit

let theme = SXXWUIKitTheme()
let input = SXXWInput(label: "姓名", placeholder: "请输入", theme: theme)
input.showsClearButton = true
input.clearAccessibleName = "清除姓名"
input.onTextChanged = { value in /* 宿主更新自己的值 */ }

let button = SXXWButton("保存", variant: .filled, size: .extraLarge, theme: theme)
button.onPress = { /* 宿主开始操作并设置 isLoading */ }
```

组件持有显式注入的主题，监听同一 controller 并按当前 traits 更新样式；不创建全局主题或查找全局窗口。`setTheme` 可在保持同一控件时切换作用域。宿主提供值、文案、错误、操作和生命周期；主题刷新不重建编辑对象，不产生用户事件。

## P0 公开入口

| 能力 | UIKit | SwiftUI 适配 |
| --- | --- | --- |
| 按钮 / 图标按钮 | `SXXWButton`、`SXXWIconButton` | `SXXWButtonView`、`SXXWIconButtonView` |
| 标准 / 搜索 / 安全输入 | `SXXWInput`、`SXXWSearchInput`、`SXXWSecureInput` | `SXXWInputView`、`SXXWSearchInputView`、`SXXWSecureInputView` |
| 选择 / 开关 / 分段 | `SXXWCheckbox`、`SXXWSwitch`、`SXXWSegmented<Value>` | `SXXWCheckboxView`、`SXXWSwitchView`、`SXXWSegmentedView<Value>` |
| 卡片 / 状态标签 / 分隔 | `SXXWCard`、`SXXWBadge`、`SXXWDivider` | `SXXWCardView`、`SXXWBadgeView`、`SXXWDividerView` |
| 空态 / 错误 / 加载 | `SXXWEmpty`、`SXXWStateView`、`SXXWProgress` | `SXXWStateElementView`、`SXXWProgressView` |
| 骨架 | `SXXWSkeleton`、`SXXWSkeletonView` | `SXXWSkeletonBlockView`、`SXXWSkeletonContentView` |
| 对话框 / 底部与选项面板 | `SXXWDialogController<Value>`、`SXXWSheetController<Value>`、`SXXWChoiceSheetController<Value>` | 同一个 `SXXWModalHost<Value>`，factory 选择 UIKit controller，update 修改同一实例 |
| 菜单 | `SXXWMenu<Value>`、`SXXWMenuButton<Value>` | `SXXWMenuView<Value>` |
| 顶部 / 标签栏 | `SXXWAppBar`、`SXXWTabBar<Value>` | `SXXWAppBarView`、`SXXWTabBarView<Value>` |
| 玻璃主底栏 | `SXXWLiquidGlassTabBar`、`SXXWLiquidGlassTab` | `SXXWLiquidGlassTabBarView` |
| 蒙层 / 局部层级 | `SXXWOverlay`、`SXXWLayers` | `SXXWOverlayView`、`SXXWLayerStackView` |

另有 `SXXWUIKitElement<Native>` 可组合已有 UIKit 容器。内容 factory 对稳定 SwiftUI 身份只运行一次，update 闭包更新原对象；不要在 update 中替换用户正在编辑的内容。

## 样式与参考适配

Button 提供 filled、tonal、outlined、text；未指定 size 时消费 control.height、labelLarge（标准14/400）、radius.button 和 spacing.base。显式尺寸的视觉高度 28/32/36/40/48，分别对应 padding 8/12/12/16/20、字体 12/12/14/14/16、圆角 4/4/8/8/12、图标 12/12/14/16/20；28…40 使用 body 字重400，48 使用 heading 字重500（均可由 theme 覆盖）。视觉面居中在至少 44pt 的实际触控区域；大字号允许自然增长。字体由既有 theme resolver 与 Dynamic Type 解析，间距读取对应 `spacing.sN`，不另做字体或可变轴解析。

显式 `fillColor`、`foregroundColor`、`font`、`cornerRadius` 在默认 recipe 后应用。Button/Input/Card 的 `configureStyle(view, resolvedTheme)` 是最终样式钩子，在每次换肤后重用；SwiftUI 分别通过 `style` 透传同一钩子。钩子修改原生样式，不能在其中递归修改会触发 refresh 的控件配置。

```swift
button.configureStyle = { control, resolved in
    control.titleLabel.font = resolved.font(.bodyLarge)
}
input.configureStyle = { control, _ in
    control.inputContainer.layer.cornerRadius = 10
}
```

优先级为：显式最终样式钩子 → 显式控件样式属性 → 尺寸 recipe / 最近 theme 配置 → 标准 theme 值。禁用和 loading 阻止激活；outlined/text 在禁用或加载时保持透明底。IconButton 默认前景为 contentPrimary，内容 padding8，触控区仍至少44pt。图标按钮必须有非空可访问名称；iOS 15 起使用系统 tooltip interaction，iOS 13/14 保留可访问提示。

Input 当前明确为单行原生编辑，主体行最小 44pt，参考的 40px 视觉在此采用移动原生触控适配；不要据此声称逐像素相同。Search 不自动 trim、防抖或发请求。`setText` 是无用户事件的外部同步，组合输入期间返回 false，宿主应在组合结束后重试最新值。`setSecure` 同样保护 marked text、原文本、焦点与选区。默认圆角暗色8/亮色4；暗色正常描边、焦点与错误优先级从既有主题角色消费，显式 radius.input 与最终样式钩子可覆盖。label/helper与主体间隔8pt，左右内容留白12pt；clear仅在可编辑、聚焦且非空时出现。只读禁止编辑和清除/显隐动作，仍可选择与复制；disabled 禁止编辑及附属操作。前后缀通过 `leadingView`/`trailingView` 显式组合。

Checkbox 标签采用 bodySmall，标签与方框由一个控件处理点击。Switch 轨道保持 md40×24 / sm28×16、滑块18/12、inset3/2，不整体缩放 `UISwitch`；物理左关右开。两者外部赋值不会触发用户回调。Segmented 为 sm/md × brand/neutral/ghost，默认12/500并保留宿主字体，继续通过既有UIKit resolver消费基础字体覆盖；可用小尺寸视觉位于独立最小触控区内。Switch/Segmented 复现参考的220ms spring、thumb挤压与共享指示块滑动/伸缩；Checkbox、输入、标签栏、按钮、骨架和各类弹层使用各自参考配方，见[动画说明](MOTION.md)。

Card 默认无边框，UIKit 的 `showsBorder` 与 SwiftUI 同名参数可显式开启边框；最终样式钩子继续优先。Segmented 轨道消费 segmentedOutline，未选项 hover 前景分别消费普通/ghost 角色。

所有泛型选项保留 `Hashable` 原值。重复值在正式构建也拒绝；空列表有效并收起；当前值缺失不擅自选择首项。`onValueChanged` 只报告用户新选择，`onReselect` 单独报告重选。AppBar 不拥有导航栈，TabBar 不创建内容页。TabBar 默认 `isScrollable=true`、`showDivider=true`，没有额外项间距；图标与标签使用相同状态色，内容间距16h/8v。可切换等宽布局；禁用时选中线使用禁用角色。

## 玻璃主底栏

`ALiquidGlassTabBar` 对应 `SXXWLiquidGlassTabBar`，没有另建 MainTabBar 或内容导航器。宿主传入图标、标签与选中索引，并处理 `onSelected`；重选仍报告，程序更新不报告。SwiftUI 包装把同一次请求写入 Binding 并回读当前值，拒绝 setter 会让指示器返回已提交项。禁止空 tabs、失效索引和空的可访问名称，`setTabs(_:selectedIndex:)` 原子校验后更新。

```swift
SXXWLiquidGlassTabBarView(
    tabs: [SXXWLiquidGlassTab(icon: UIImage(systemName: "house")!, label: "首页"),
           SXXWLiquidGlassTab(icon: UIImage(systemName: "person")!, label: "我的")],
    selectedIndex: $selectedIndex,
    theme: theme
)
.frame(height: SXXWLiquidGlassTabBar.extent)
```

标准几何为64pt栏体、四周20pt留白、总高104pt、24pt图标/11pt标签；按压时指示器横/纵扩张12/8pt，内容放大至1.15的强度取决于按压和指示器距离，选中项静止时不固定放大。按下立即显示press/pill预览，tap up或drag release才提交一次（参考hybrid时机适配，与Flutter standard提前onTapDown提交不同）。指示器复用当前速度弹簧重定向，拖动、甩动和重选均保持单次用户请求；宿主取消、后台或卸载不生成选择。字体仍走已有 theme resolver 和 Dynamic Type。

`.automatic` 在编译器支持且 iOS 26 起使用 `UIGlassEffect`，旧系统采用 `.systemThinMaterial`；`.compatible` 强制兼容模糊，`.opaque`、系统减少透明度或 `reduceTransparency=true` 使用不透明主题底色。现有 `container.primary`、`content.primary`、`brand.normal` 决定基础色，不改 theme/token。UIKit材质的光学参数与Flutter shader存在平台差异，不声称像素一致。可用 `isActive=false` 暂停仍挂载但被宿主隐藏的底栏；SwiftUI减少动画继续复用同一UIKit实现。

## 呈现、取消与焦点

Dialog/Sheet 的 `finish(.value(value))` 和 `cancel(reason)` 共用一次性交付通道。取消原因有 cancelButton、backdrop、escape、programmatic、hostRemoved；gesture 枚举供平台回调使用，当前自定义 overFullScreen 对话框没有原生下滑关闭手势，不将其称为已支持交互。异步操作由宿主执行，添加 action 不会自动关闭。

`onCloseRequested` 存在时仅报告关闭请求，由宿主显式调用 finish/cancel；库不再次关闭。正文可滚动，iOS 13 兼容的键盘 frame 通知调整可用区域，保留操作区可达。可给 `restoresFocusTo` 传入弱触发视图；完成关闭后只恢复仍挂载、可用的触发点，触发点已卸载时由宿主选择后续焦点。

带标签的 MenuButton 使用 inputFill、border.primary的1pt描边、menu圆角、14pt正文与尾部箭头；空/全禁用列表使其外观和可访问性也处于禁用状态。Menu 必须提供当前 presenter 与同窗口的 anchor，空/全禁用列表不打开。库自身的 UIKit 锚定面板按安全区上下翻转，支持 RTL、长列表滚动、Escape 和辅助功能退出，列表文字、按钮继续消费 theme。300ms 分阶段展开/退出由同一时钟驱动；选择在退出且原生移除后交付，取消不触发选择。重复触发不能覆盖仍在呈现/退出的菜单回调。局部 Overlay 只报告背景点击，不自行关闭；Layers 的层级仅作用于自身容器。

SwiftUI `SXXWModalHost` 通过同一 UIKit presenter 执行，不使用第二套 SwiftUI sheet。初始 true 在宿主进入窗口后呈现；当前 callback 随 update 刷新；拆卸不写回旧 Binding，但仍向此次结果等待者交付一次 hostRemoved。显式主题通过 `@ObservedObject` 观察，方向和 disabled 环境传给底层控件。

## 骨架与减少动画

`SXXWSkeletonView` 明确采用保留内容实例模式：loading 时内容退出布局、结束编辑并隔离点击/可访问性，完成后重新挂载同一实例并恢复进入 loading 前的交互标记。同值赋值不重新捕获或恢复标记，保留宿主在非 loading 阶段设置的交互与可访问性状态。与参考库卸载内容的行为不同。需要保留的文本与业务值仍由宿主拥有，不承诺自动恢复此前键盘焦点。

SkeletonView 内的 block 共用一个 1.4s 横向shimmer时钟，独立块挂载窗口时运行自己的时钟；加载完成用180ms交叉淡入同一内容实例。离开窗口、应用后台、停止加载或系统减少动态效果时停止。Progress 同样在移出窗口/后台/减少动态效果时静态展示，不显示虚构比例，也不推断任务完成。

完整示例、原生运行与剩余边界见 [ElementsCatalog](Examples/ElementsCatalog/README.md)。P1、交易组件与 route 未在本轮实现。
