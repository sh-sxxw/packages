# elements P0 实现与接入

状态：P0通用控件、[对应动画](elements-motion.md)与[TabBar/玻璃主底栏](elements-navigation-alignment.md)已落地并定向验证。2026-12-03追加的P1已按[独立契约](elements-p1.md)实现，SwiftUI/鸿蒙优先、Flutter最后；本页保留P0接入，P1 API见下方平台入口，实际结果见[P1验证](elements-p1-validation.md)。交易组件和route暂不做。[P0验证](elements-validation.md)保留历史范围，不以目录或API名称代替验收。

## 包与所有权

先按 [App 主题接入](app-theme.md#首次接入)找到现有主题入口。页面和控件从同一份配置获取样式，跨导航或呈现容器时核对继承，更新后执行[联动验收](app-theme.md#联动验收)。

| 平台 | 本轮产品 | 直接依赖 | 实现方式 |
| --- | --- | --- | --- |
| Swift UIKit | `SXXWElementsUIKit` | `SXXWThemeUIKit` | 唯一 UIKit 控件与组件级呈现实现 |
| SwiftUI | `SXXWElementsSwiftUI` | `SXXWElementsUIKit`、`SXXWThemeSwiftUI` | Representable、Coordinator、Binding 和环境/尺寸适配 |
| Flutter | `sxxw_elements` | `sxxw_theme` | 独立 Flutter package，catalog 显式 path 依赖 |
| Flutter 可选玻璃 | `sxxw_elements_glass` | `sxxw_theme`、`liquid_glass_widgets 1.17.2` | 单独适配参考玻璃主底栏，不使 core 强制依赖 iOS 15 plugin |
| HarmonyOS | `@sxxw/elements` HAR | `@sxxw/theme` HAR | 原生 ArkUI 组件，catalog HAP 消费 |

平台 API 与可运行接入示例分别见 [Swift](../swift/ELEMENTS.md)、[Flutter](../flutter/packages/sxxw_elements/README.md)、[HarmonyOS](../harmony/packages/elements/README.md)。

不依赖 route、消费 App 或参考库。宿主提供值、文案、图标、业务动作、错误和 loading；本库不引入账户/钱包、订单、交易计算、网络或持久化。组件消费共享主题的颜色角色、基础参数、字体及作用域。

### Swift 页面与控件

从 `v0.0.5` 起按[就近继承规则](app-theme.md#swift-主题继承)接入。窗口已设置 `sxxwTheme` 时，UIKit 页面可直接创建 `SXXWThemeViewController()` 和 `SXXWButton("保存")`。SwiftUI 根视图已有 `SXXWThemeScope` 时，使用 `SXXWButtonView("保存", action: save)`。将宿主的保存动作作为 `save` 传入。

组合控件应让内部视图随所在层级更新。显式 `theme:` 会固定主题来源，UIKit 需要恢复继承时调用 `inheritTheme()`。对于原生控件和静态样式，在主题变化时重新应用相应属性。

从 `v0.0.6` 起，iOS 设置和选项页可用[业务列表](../swift/ELEMENTS.md#uikit-与-swiftui-业务列表)。UIKit 推入或嵌入 `SXXWTableViewController`，SwiftUI 直接显示 `SXXWTableView`。两者共用行 ID 和事件，由宿主回写选择、确认开关并执行导航。保留自有数据源的页面可以继续使用[列表样式工具](../swift/ELEMENTS.md#uikit-列表页面)。

## P0 的 20 组能力

| 组 | 范围 | 本轮核心契约 |
| --- | --- | --- |
| Button | filled / tonal / outlined / text，loading，尺寸配方 | 禁用或 loading 不触发操作；文案布局及名称保留 |
| IconButton | 图标动作与可读名称 | 图标尺寸与有效触控热区独立 |
| Input | 标签、前后缀、清除、提示/外部错误、只读/禁用 | 宿主持有编辑值，程序更新不伪造用户事件，不破坏组合输入 |
| SearchInput | 搜索图形、原始文本、清除和提交 | 不自动 trim、防抖或发请求 |
| SecureInput | 安全文本和宿主控制的显隐 | 不改真实文本，不产生文本变化事件，保留选区和焦点 |
| Checkbox | 二态、可见标签/语义名、禁用 | 标签与方框同一次激活；混合态留给 P1 |
| Switch | md / sm 两档受控开关 | 不持久化、不推断权限，禁用不回调 |
| Segmented | sm / md，brand / neutral / ghost | 受控选择，变化/重选区分，缺失值不擅自选首项 |
| Card | padding、表面色、圆角、可选边框 | 参考缺省无边框；内容容器不隐含点击动作 |
| Badge | info / success / warning / error 状态文字 | 不只靠颜色表达，不作计数角标 |
| Divider | 横/纵、厚度、缩进 | 装饰性，不增加读屏噪音 |
| Empty / StateView | 空、错误、loading 及注入 action | 文案/图形由宿主提供，重试仅通知 |
| Skeleton | block / text、骨架与内容容器 | 保留内容实例；loading 隔离内容的交互、焦点及语义 |
| Progress | 圆形不定进度 | 不显示虚构百分比或自动完成请求 |
| Dialog | 标题、可滚动内容、操作与结果 | action 不擅自结束异步任务；关闭结果最多一次 |
| Sheet / ChoiceSheet | 底部内容及可滚动选项 | 取消不提交，宿主接管关闭请求后不重复关闭 |
| Menu | 操作/受控选项菜单、文字/图标触发器 | 空或全禁用时不开；取消不触发选择 |
| AppBar | 标题、leading/actions、底部区域 | 仅通知宿主返回/关闭，不维护导航栈 |
| TabBar | 受控标签、等宽/滚动、下划线 | 空列表收起，变化与重选分开，不拥有内容页 |
| Overlay / Layers | 局部蒙层、背景点击和层级 | 不自行关闭，不改变系统窗口或页面路由 |

主底栏在上述 P0 基线之外单列。Swift 使用 `SXXWMainTabBarController` 承载宿主提供的顶级页面，SwiftUI 包装共享同一个 UIKit 实现。鸿蒙的 `SxxwMainTabs` 使用 ArkUI Tabs 呈现宿主页面。独立玻璃栏的共同交互与平台材质见[导航外观对齐](elements-navigation-alignment.md)。[Swift 接入](../swift/ELEMENTS.md#原生主底栏) · [鸿蒙接入](../harmony/packages/elements/README.md#标签栏与玻璃主底栏)

## 共同状态与呈现规则

宿主是值的唯一权威。程序更新值、主题或文案不触发用户事件，用户事件每次激活最多一次。禁用/loading 真正阻断动作；只读允许阅读和适用的选择/复制，与禁用分开。所有权属于宿主的 controller、focus 或主题实例不由控件释放。

Swift 与 Flutter 保留泛型选择值；ArkUI 控件使用稳定字符串 ID 和具名 option 类型，回调提供稳定 ID 与完整选项数据，避免将值降为列表索引；不跨 ArkUI @Prop 边界承诺对象引用身份。重复值/ID 在实际运行中拒绝；空列表有效并收起，外部值缺失时不自动选择第一项。

ArkUI API 12/V1 使用稳定的 callback 与 controller 身份；回调通过词法闭包在调用时读取宿主的当前 state/handler，不依赖替换函数参数来刷新捕获快照。函数不是可用的 `@Prop` 类型，不能承诺普通函数参数在每次父级重建时被替换，参见[华为 @Prop 限制](https://developer.huawei.com/consumer/cn/doc/HarmonyOS-guides/arkts-prop/)。SwiftUI 则由 Coordinator 在 update 时更新最新 Binding/回调，两个平台的机制分别说明，不以跨语言签名强行统一。

Dialog/Sheet/Menu 将选择或确认与取消分开表达。遮罩、系统返回、显式关闭、程序关闭与呈现容器卸载有明确路径；同一次呈现只完成一次，容器卸载不遗留等待者。异步动作的 loading/错误和何时关闭由宿主控制。所有呈现使用当前宿主作用域，不查找全局窗口。

Flutter 函数式呈现绑定所选 Navigator/Route 容器；已验证的 `hostRemoved` 是该容器/路由卸载。发起调用的局部 Widget 消失而 Navigator 仍在时，不自动关闭已打开的弹层；需要这个所有权的宿主应在离开前显式关闭对应 handle，而不是假设库能追踪任意调用点。SwiftUI 的呈现封装与 ArkUI ModalHost 则在各自组件拆卸时取消自身呈现，范围分别以平台接入说明为准。

## 参考样式与平台适配

颜色使用既有 component/semantic token，不追加一套硬编码色板。显式样式覆盖主题缺省；单项未覆盖时继续继承相应 theme。字体采用宿主 theme 解析，不打包参考库字体；相对参考 Segmented 固定字体栈的差异在这里明确保留。

Button 显式尺寸的参考配方如下；这些是视觉值，触控热区单独处理。未指定档位时继承宿主的 `control.height`（标准 48）、`labelLarge`（14/400）、`radius.button`（8）及基础间距，而非隐式选取显式 48 档的 16/500/r12 配方。系统字体放大时允许布局增长。

| 视觉高度 | 水平间距 | 字号 | 圆角 | 图标 |
| --- | --- | --- | --- | --- |
| 28 | 8 | 12 | 4 | 12 |
| 32 | 12 | 12 | 4 | 12 |
| 36 | 12 | 14 | 8 | 14 |
| 40 | 16 | 14 | 8 | 16 |
| 48 | 20 | 16 | 12 | 20 |

显式档位按名义字号分组：不大于 14 使用 `font.weight.body`（标准 400），大于 14 使用 `font.weight.heading`（500）；宿主覆盖字号值不改变其名义分组，显式控件样式仍优先。Segmented 的参考文字为 12/500，字体族继续来自宿主。

Input 参考主体 40、文字 12、水平 padding 12，默认暗色圆角 8 / 亮色 4，错误描边优先于焦点与正常态；Swift 采用 44pt 原生有效编辑行作为适配，Flutter 将 40 的视觉表面放在独立 48 交互范围内，ArkUI 保留 40 的视觉配方。Checkbox 参考图形 16、文字间距 6；Switch 轨道 md 40×24 / sm 28×16，滑块 18/12、inset 3/2。Swift point、Flutter 逻辑像素、ArkUI vp/fp 按平台映射，热区与紧凑外观不混为一谈。布局仍须在窄屏、RTL 和大字号分别检查，平台原生行为或未对齐动效须按实际结果记录。

Input 的标签/说明与视觉表面相隔 8，清除入口只在可编辑、聚焦且非空时显示；独立交互区域的内缩计入实际可见间距，不重复加大外部 padding。Card 缺省无边框，显式边框能力保留；Segmented 的外轮廓、非品牌选中块轮廓和 hover/focus 前景消费现有组件角色。上述配方与实际通过范围分别记录，不能把静态源码相同当作三端所有交互已通过。

标准按钮前景为 filled 的 `contentInverse`、tonal/outlined 的 `contentPrimary`、text 的 `brandDefault`，IconButton 为 `contentPrimary`、四周 padding 8；outlined/text 在禁用或 loading 时仍保持透明底。此前把 IconButton 写为 secondary 的说明已按参考源码纠正，三端受影响实现与验证同步更新。状态 Badge 的 info 使用品牌前景/透明品牌底，success/error 分别使用既有正向/负向功能色，warning 的亮色前景为 `warningDefaultHover`、暗色为 `warningDefault`，底色均为 `warningDefaultOpacity`。这些值来自参考标准配方，不在各端重新选色。

SkeletonView 与参考卸载模式不同：保留原内容实例，loading 时隐藏内容并阻断其交互/焦点/语义。组内骨架共享动画源或由单容器绘制；普通形状可静态展示。减少动画时立即切换到静态状态，移除/后台不留下本库的无用计时器。

最初 P0 基线中 Swift 的 Switch/Segmented 采用立即最终态；用户现已明确要求迁移控件对应动画，新的配方、原生适配与生命周期约束见[动画迁移](elements-motion.md)。UIKit 维护 Swift 的唯一动效实现，SwiftUI 只传递状态与环境。原 P0 验证不作为新增动画已通过的证明，新增检查单独记录；各端不借用参考截图声称逐帧一致。

## 当前边界

P0 批次未实现的 RadioGroup、混合态 Checkbox、Slider、Date/DateRange、Popup/Popover、确定或线形 Progress、计数/dot Badge、数字串/Pair/局部输入动作、Tooltip 已由后续 P1 指令纳入，见[P1](elements-p1.md)及[P1 验证](elements-p1-validation.md)。Toast/Push 仍不在当前范围。不存在交易组件或 route 占位模块。许可证与分发决策不因本轮实现改变，不自动提交、推送或发布包。

## example 的交互、布局与样式

用户明确要求 example 同样参考 `a_elements`。依据其 `example/lib/uikit/uikit_example_page.dart`、`preview_card.dart`、`sample_page.dart`、`spec_preview_frame.dart` 和各组件预览页，独立编写三端画廊；不复制参考代码、品牌资产或交易演示。

目录按操作、输入/选择、展示、反馈、导航外观和布局组织，选择后进入对应组件预览。宽屏可使用约 220 的侧栏，窄屏使用目录抽屉或原生目录页面；不把挤满一行的分类标签作为唯一入口。页面标题、说明、组件分组和状态说明有明确层次，结果使用可读文案，调试字段不代替面向使用者的交互反馈。

参考 shell 的内容最大宽度为 820，窄屏水平 padding 20、顶部 24，宽屏水平 40、顶部 32；原生导航栏、安全区和键盘避让按平台适配。旧 SamplePage 的最大宽度 760 可用于组件专页。预览卡片使用主题表面与边框、圆角 8，预览区参考垂直 24/水平 20，下方说明区参考垂直 10/水平 16，并有分隔。页内标题参考 24/500、组标题 18/500，说明采用次级文字与正常换行；系统文字缩放不能为保持固定截图而关闭。

按钮展示四样式、五档尺寸、禁用与 loading，对可用按钮提供次数反馈及开始/结束 loading 控制。输入展示普通、错误、只读、禁用、搜索原文、清除和显隐操作。Switch 展示双尺寸共享受控值、程序更新与状态对照；Segmented 展示六组合、禁用项、重选及外部失配/重排。反馈、弹层和蒙层页面提供实际加载、打开、确认、取消和背景点击操作。P0 没有的能力不为照搬参考目录而创建占位入口。

同一控件的直接 UIKit 与 SwiftUI 接入继续复用同一 UIKit 实现；SwiftUI 页也需有真实 Binding 和状态反馈。三端最终截图与交互记录必须来自更新后的 example，不能用先前的裸控件测试页或 theme 历史截图代替。
