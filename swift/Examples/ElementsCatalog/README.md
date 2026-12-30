# ElementsCatalog · UIKit 与 SwiftUI

独立 iOS 示例，消费本仓 `SXXWElementsUIKit` / `SXXWElementsSwiftUI`，复用既有 theme。两种宿主均提供 P0 的 20 组控件、P1 的 12 个示例页、原生主底栏和业务列表场景。交易组件和 route 没有入口或占位实现。

目录与页面的信息结构参考 a_elements 的 component catalog、SamplePage、SpecPreviewFrame、UIKitPreviewCard 及对应控件示例：目录 → 标题/说明 → 状态调节 → 分组预览 → 下方 caption。手机使用原生列表与 push 替代网页侧栏；正文上限 820pt，窄屏水平 20pt、顶部 24pt，预览卡片 r8、1pt 边框、预览区 24v/20h、caption 10v/16h。UIKit 与 SwiftUI 页面中的控件均为同一 UIKit 实现，SwiftUI 只组合宿主内容和包装器。

按钮提供四样式、五档尺寸、禁用、开始/结束 loading 与计数；输入支持编辑、外部更新、只读/禁用/错误对照；Switch 提供双尺寸与程序同步，Segmented 提供六组合及失配/重排；弹层提供输入、键盘避让、确认/取消和类型化选择。P0导航栏固定明暗切换，P1提供系统/亮色/暗色与宿主接受、减弱动画状态控件。API 与适配差异见 [elements 接入](../../ELEMENTS.md)。

## 主题继承与局部预览

[窗口入口](Sources/AppDelegate.swift)为每个场景设置一次 `window.sxxwTheme = theme`，并同步窗口明暗和系统底栏文字。UIKit [目录](Sources/CatalogDirectory.swift)和[基础控件页](Sources/ElementsSampleController.swift)通过 `SXXWThemeViewController` 继承。页面里的自有标题、预览卡片和 `SXXWButton("开始加载")` 等控件无需逐个传主题。视图挂载前还不能确定所在窗口，样式更新放在 `applyTheme` 中。

[SwiftUI 入口](Sources/ElementsSwiftUISample.swift)在每个新建的 `UIHostingController` 根部使用 `SXXWThemeScope(theme: theme)`。卡片内部另起一个宿主，首次创建和更新内容都传递同一主题。普通按钮和输入框直接读取环境，弹层由 `SXXWModalHost` 在呈现时绑定，工厂只需接收结果回调。

在两个目录分别打开「按钮」，切换亮色和暗色。页面、卡片和普通按钮跟随宿主，「独立预览」按钮通过显式 `theme:` 保持浅色与青绿色。再打开「输入与校验」输入文字并切换明暗，检查原有内容和焦点。

## 打开和运行

Xcode 27 使用 [Device Hub](https://developer.apple.com/documentation/xcode/device-hub/) 显示可交互模拟器；可从 Xcode → Open Developer Tool → Device Hub 打开，选择设备并查看其屏幕。独立旧路径 `Developer/Applications/Simulator.app` 不存在，不能据此判断模拟器 GUI 未安装。CLI 构建、simctl 启动和截图各自不证明 GUI 窗口已经显示，窗口及实际操作需另行核对。

可直接打开 `ElementsCatalog.xcodeproj`，选择 ElementsCatalog scheme 和独立模拟器。工程声明 App iOS 15，SDK 仍为 iOS 13；实际运行系统、Swift 编译器与未覆盖项在本轮验证记录中单列。需要重生工程时在本目录执行：

```sh
xcodegen generate --spec project.yml
```

从本目录命令行构建/测试（替换明确的设备 UUID，不用 `booted`）：

```sh
xcodebuild -project ElementsCatalog.xcodeproj -scheme ElementsCatalog \
  -destination 'platform=iOS Simulator,id=<DEVICE_ID>' \
  -derivedDataPath /tmp/sxxw-elements-catalog \
  -parallel-testing-enabled NO -collect-test-diagnostics never \
  CODE_SIGNING_ALLOWED=NO test
```

`-collect-test-diagnostics never` 只关闭失败时耗时的系统 sysdiagnose 收集；行为断言、日志、xcresult 和截图仍保留。根 SDK 行为测试单独执行，避免把没有 UIApplicationMain 的 SPM runner 当作原生呈现宿主：

```sh
# 从仓库根运行
xcodebuild -scheme SXXWTheme-Package \
  -destination 'platform=iOS Simulator,id=<DEVICE_ID>' \
  -derivedDataPath /tmp/sxxw-elements-sdk \
  -only-testing:SXXWElementsTests -parallel-testing-enabled NO \
  -collect-test-diagnostics never CODE_SIGNING_ALLOWED=NO test
```

普通示例可用以下方式安装/启动，`--swiftui` 切换纯 SwiftUI 包装宿主：

```sh
xcrun simctl install '<DEVICE_ID>' /tmp/sxxw-elements-catalog/Build/Products/Debug-iphonesimulator/ElementsCatalog.app
xcrun simctl launch '<DEVICE_ID>' org.sxxw.packages.ElementsCatalog --page button
xcrun simctl launch '<DEVICE_ID>' org.sxxw.packages.ElementsCatalog --page input --swiftui
```

原生主底栏可用 `--page liquidGlassTabBar` 打开 UIKit 入口，加 `--swiftui` 打开 SwiftUI 入口。演示会隐藏外层宿主选择栏，两个入口均通过 `SXXWMainTabBarController` 承载首页、发现、动态和我的。点击或重选标签、“允许切换”开关、程序化按钮和明暗切换可用于检查选择状态。各页有独立滚动内容，iOS 26 起可观察系统 Liquid Glass。

宿主自行切换页面时，可使用独立玻璃栏。接入示例展示如何传入普通图标和可选的选中图标，图标淡化由 UIKit 处理。[独立玻璃栏示例](../../ELEMENTS.md#独立玻璃栏兼容入口)

若 App 已运行，先关闭该 App 再启动，新的 launch arguments 才会生效。可用页面 ID 为 `button`、`iconButton`、`input`、`searchInput`、`secureInput`、`checkbox`、`toggle`、`segmented`、`card`、`badge`、`divider`、`state`、`skeleton`、`progress`、`dialog`、`sheet`、`menu`、`appBar`、`tabBar`、`liquidGlassTabBar`、`overlay`、`table`。不传 page 时显示目录；两种宿主均通过同一 UIKit 导航容器 push 页面，未实现 route 模块。

## 业务列表

打开任一宿主的「页面示例 → 业务列表」，也可用 `--page table` 或 `--page table --swiftui` 直接进入。两个宿主使用同一套示例数据，各自保存当前页面的选择。退出示例后重置，不请求通知权限。

1. 在「文章排序」选择「最受欢迎」。初始「更新提醒」关闭，「提醒频率」不可点。
2. 打开「更新提醒」，进入「提醒频率」选择「即时提醒」，返回后检查该行的值。
3. 点击右上角切换明暗，确认勾选、开关和频率保留。点击「恢复默认设置」，确认排序回到「最新发布」，提醒关闭，频率回到「每日摘要」。

[目录控制器](Sources/CatalogDirectory.swift) 在原有导航栈中打开两级页面。UIKit 使用 `SXXWTableViewController`，由宿主处理 `onAction` 后调用 `update(sections:)`。[SwiftUI 示例](Sources/ElementsSwiftUISample.swift) 观察相同的数据模型，把新分组传给 `SXXWTableView`。两者都沿用当前主题，行 ID 在选择和换肤后保持不变。

[SwiftUI 桥接测试](Tests/SwiftUIBridgeTests.swift)中的 `testTableUpdatesInPlaceAndRestoresTheLatestThemeScope` 检查主题来源、禁用、回调替换和释放。[原生交互测试](UITests/ElementsCatalogUITests.swift)中的 `testBusinessTableInBothHosts` 操作两套入口，检查开关、勾选、详情返回和复位，并保留浅深色截图。

### 分组单选列表

仍用 `--page table` 或 `--page table --swiftui`，打开「更新提醒 → 提醒频率」。两套宿主复用[同一组选项](Sources/CatalogDirectory.swift)，UIKit 从 `SXXWGroupedChoice` 获取分组并处理请求，[SwiftUI](Sources/ElementsSwiftUISample.swift) 把展开集合绑定给 `SXXWGroupedChoiceView`。

1. 初始勾选「每日摘要」。展开「更多频率」，「每月摘要」禁用。
2. 选择「每周摘要」，检查「每日摘要」的勾选已移除。收起再展开，选中项应保持。
3. 切换明暗，检查箭头、勾选和文字，返回后确认「提醒频率」显示「每周摘要」。

[双宿主交互测试](UITests/ElementsCatalogUITests.swift)的 `testExpandableFrequenciesInBothHosts` 覆盖上述操作并保留截图。[桥接测试](Tests/SwiftUIBridgeTests.swift)的 `testGroupedChoiceUsesLatestBindingAndOnlyCommitsHostSelection` 在两组之间插入一个没有选项的组，检查展开前后该组不占间距，后续选项的下标、回调、绑定和主题继承保持正确。

## 字体与布局

本例宿主使用兄弟 ThemeCatalog 已有的完整 Noto Sans SC/OFL 字体与字体选择策略，许可位于 [OFL.txt](../ThemeCatalog/Resources/Fonts/OFL.txt)。资源归 App，SDK 不带字体、不改系统字体、不运行下载。导航 titleView 和示例文字均通过同一个 UIKit 字体解析器，系统字体环境缺字时也能显示示例中文。

SwiftUI 桥接以 UIKit `systemLayoutSizeFitting` 处理提议宽度和自然高度，避免在预览容器的宽松测量中把输入框拉成巨大空白；iOS 16 起提供 sizeThatFits 适配，旧版保留 UIKit intrinsic size/hugging 回退。大字号仍可增长，不固定成仅适合单行的截图。

控件动画参考 a_elements：勾形/弹跳、Switch spring与挤压、Segmented共享指示块、Input与TabBar状态过渡、Skeleton shimmer/内容淡入，以及不同弹层各自的时序。完整参数和原生适配见[动画说明](../../MOTION.md)。骨架保留内容实例，加载时隔离编辑/点击/语义，与参考卸载内容不同。P0 图标按钮的 tooltip 在 iOS15 起使用原生 interaction；P1 独立 Tooltip 复用库的 UIKit 锚定 Popup，可点击/长按打开。完整说明见 [API](../../ELEMENTS.md)。

## 验证范围

测试入口分为 SDK 行为、App-host SwiftUI 集成和原生 XCUITest。原生测试遍历 UIKit/SwiftUI 各 20 页并保留真实截图，另外验证中文键盘输入、明暗后输入/键盘保留、Checkbox 受控状态、Dialog 键盘避让/取消、ChoiceSheet 取消、Menu 取消/选择、Secure 显隐后继续输入，以及两宿主骨架切换后保留内容。App-host 测试保护初始呈现、最新回调、原生对象身份、选区/焦点、自然尺寸、拆卸后的结果交付和骨架同值刷新时的宿主标记。

基础版本（动画迁移前）于2026-12-01 在 Xcode 27.1 / Swift 6.4、独立 iOS 26.2 模拟器上，SDK 19 项通过，App-host 5 项通过；原生 8 项基线（包含 40 页）通过，之后骨架修复定向 1 项通过。Badge 的局部圆角修复另外在两个宿主查看新截图，确认四种 pill 底色恢复。最终两个 elements 模块均以 `arm64-apple-ios13.0-simulator` 重新 emit-module 通过，这只证明 API 可用性编译，不是 iOS 13 运行结果。精确批次、日志和限制见[本轮验证记录](../../../docs/elements-validation.md)。

动画与自绘玻璃栏的历史版本于2026-12-02完成定向复验：SDK42项通过（基础21、动画9、Glass12）。最后增加同目标拖动→释放回归：旧guard真实产生位置/速度两处断言失败，修补后沿用同一断言通过，释放时切换到350ms/.15弹簧且位置、速度连续；双宿主Glass原生UI1条在最终源码重新通过。App-host15项是此前冻结点通过，本次未重复运行。原生其它范围共7条：Menu、Choice/Dialog、两宿主输入、Skeleton和两宿主Tab在native3通过；该批整体曾因Glass drag触发宿主返回而失败，局部横向pan修复后Glass定向复验通过。后续真实长按复现了提前tap加drag重复提交，按参考hybrid分支改为按下即时预览、抬起/拖动结束一次提交，其红绿回归通过。没有重新运行旧40页作为本次新增能力的证明。

最终SDK两个模块以Swift5语言、`arm64-apple-ios13.0-simulator`再次emit-module通过；每条命令的实际exitCode、输入SHA和输出SHA保存在本次审计ledger。普通App另行build通过，测试与普通预览副本分开。实际日志、批次和剩余限制仍以仓库的[验证记录](../../../docs/elements-validation.md)为准。

这些测试不等于已经覆盖实机、iOS 13/15 最低版本运行、所有第三方输入法、真人拼音候选组合、完整 RTL/大字号/VoiceOver 矩阵。当前 iOS runtime 的系统键盘工具栏仍可能缺中文字体，App 自带字体无法修复系统键盘。实际命令结果、失败后复验和未覆盖项以仓库的本轮 elements 验证记录为准。


## P1 页面与操作

页面包括 `radio`、`mixedCheckbox`、`slider`、`numberInput`、`inputPair`、`datePicker`、`dateRangePicker`、`monthGrid`、`popup`、`tooltip`、`valueProgress`、`countBadge`。同一 page 加 `--swiftui` 查看 SwiftUI 封装，也可在目录切换 UIKit。每项都提供操作入口，样式和动效复用 UIKit。新增 API 见 [Swift elements](../../ELEMENTS.md)。

打开 `--page slider`，滚动到[双端时间滑块](../../ELEMENTS.md#双端时间滑块)。拖动起点或终点，观察下方时间。平移高亮部分时，起止间隔保持不变。轻点分布柱，页面显示该小时的数量。关闭「允许宿主更新」后，松手应返回上一次已接受的时间。

用 `--page monthGrid` 或 `--page monthGrid --swiftui` 打开[受控月历](../../ELEMENTS.md#受控月历)。点选 6 日，向左滑动到来年 1 月，再滑回 12 月可检查选中日保留。每月 10 日禁用。关闭“允许宿主更新”后，点选或翻月只记录请求。点按“程序选中 6 日”可静默更新高亮。

Slider 可拖动、程序更新或关闭“允许宿主更新”观察回弹。数字串可切换分隔符、填入精确示例；输入对在窄宽度整项换行。日期同时提供 inline 与组件面板，12月10日默认禁用，点击只改草稿，确认/取消各有入口。Popup 可编辑中文，退出重开保留原 content 对象；Count/Dot 独立示例允许0和超过上限。系统/亮/暗与减弱动画由宿主显式控制，不改变 theme 模块。

Swift/鸿蒙对比页使用相同初值：Mixed 为 mixed、Slider 为3、Number 为1234.50、Pair为空、日期为12月3日/区间3…5日、Progress为25%、Count为120（99+）。“允许宿主更新 / 减弱动画 / 启用控件”仅控制相应演示，程序按钮仍可操作。Mixed、Slider、日期/区间与进度提供“播放对应动画 / 快速反向 / 中途减弱动画”，离开页面会取消延迟动作。日期内联与弹出场景分卡，线形/圆形进度同时切换不定模式，零值和Dot显隐独立控制。

2026-12-04 对齐最终源SDK68/68、P1 Apphost21/21及两个elements的iOS13目标编译通过。完整44场景来自rev6，最终SF图标修复后只重跑Number/Date/Range两宿主明暗12页与日期展开/确认；普通App另行构建并检查稳定画面，两种App SHA分列。精确适用范围见 [P1验收记录](../../P1_VALIDATION.md)。

手绘Slider、Progress、Count/Dot提供SDK自然尺寸入口，SwiftUI预览保持真实非零绘制区域；此前leaf自然尺寸修复批次曾定向刷新这三类与输入对的两宿主明暗16场景，该历史批次见[P1验收记录](../../P1_VALIDATION.md)。

P1最初图库使用 iPhone17Pro / iOS26.2、QA `812D46F1-C136-429E-A320-D032E8A56E4C`；最终审查修复使用iOS27、QA `222CF29D-EC5A-4260-8618-33704F50FFC2`。SDK与示例仍声明iOS13 / iOS15。模型/行为、Apphost、原生交互与截图分层记录，历史P0图库不作为P1证据。

前轮合并源SDK67/67、定向P1 Apphost7/7、日期原生1/1与iOS13目标编译通过。7项包含受影响旧5项和新增2项，原有其它5项未在该轮最终源重跑。该轮实际测试App、源SHA、日期4图和输入法限制见 [P1验收记录](../../P1_VALIDATION.md)；这些历史结果不代表本轮对齐源码已通过。

P1 SwiftUI预览卡片caption使用整行backgroundPage与1pt borderPrimary分隔，和UIKit/P0保持同一分区规则。该项历史chrome批次的普通App构建和Slider明暗两图单列；leaf批次64/10/16保护当时的自然尺寸和绘制，不将其称为最终合并源全部重跑。
