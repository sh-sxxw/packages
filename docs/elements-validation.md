# elements P0 验证记录

日期：2026-12-01～02。状态：P0 基线、用户追加的[对应动画迁移](elements-motion.md)与[TabBar/玻璃主底栏对齐](elements-navigation-alignment.md)已完成下列定向验证，各冻结产物与覆盖范围分别记录。Swift、Flutter 独立窗口已建立，最终产物已安装启动；刷新后的窗口快检暂受 `cgWindowNotFound` 阻碍，当前原生截图另列。以下区分通过、失败尝试和未验收范围。范围为 P0 通用控件、追加的玻璃主底栏、Swift UIKit 与 SwiftUI 封装、Flutter package、ArkUI HAR 及示例；其余 P1、交易组件和 route 不在本轮范围。theme 专项检查已结束，本轮只验证控件对现有 theme 的消费。

## 目标工具链与验证边界

- Swift 保持现有 SDK iOS 13 / Swift tools 5.9 / Swift 5 language mode，示例 iOS 15；实际可用 Xcode 27.1 / Swift 6.4 和 iOS 26.2 模拟器。最低版本的编译与运行须分别记录。
- Flutter 保持 >=3.41 / Dart >=3.11；实际本机 3.47.7 / 3.13.5。iOS 模拟器可用，Android 和实体机不能由 Web/Widget 测试推定通过。
- HarmonyOS compatible/target 保持 5.0.0(12)，实际独立 CLI 26.0.0.865 / SDK API 26 / API 26 模拟器可用。HAR、HAP、安装和交互分别记录，Node 逻辑测试不替代 ArkTS 或 ArkUI 运行。

## P0 原始基线结果

| 平台/检查 | 当前状态 | 证据 |
| --- | --- | --- |
| Swift UIKit / SwiftUI 编译 | 通过 | 两个 elements 产品、示例 App 与测试宿主成功编译；最低 target 与编译器边界另列 |
| Swift 控件行为与桥接测试 | 通过 | 最终 19 项 SDK 行为测试；5 项 App-host 桥接测试；日志见下文 |
| Swift 原生示例布局/交互 | 通过，视觉补验另列 | 8 项 XCUITest 含两宿主各 20 页；Skeleton 另有当前修复后的原生补验，Badge 以真实新 PNG 核对 |
| Flutter analyze / widget 测试 | 通过 | 最终 package 34 项、example 6 项；两处 analyze 无问题。`/tmp/sxxw-elements-flutter-weight-followup/summary.json` |
| Flutter 示例布局/原生交互 | 通过的路径与失败路径分别保留 | 原生引擎 4 项业务测试、独立 XCUITest 1 项通过；覆盖 20 页。最终字重/中文结果小修后重新构建安装启动，未重复键盘 suite，详见下文 |
| Harmony elements HAR / catalog HAP | 通过 | 最终 `assembleHar` 37 tasks、`assembleHap` 49 tasks，均 BUILD SUCCESSFUL；见下文日志 |
| Harmony 控件逻辑/原生交互 | 通过，分组与版本分别列明 | 实际 ElementModels 6/6；10 个唯一行为组、20 页 Gallery，以及最终 Segmented 定向复验通过 |
| 文档、依赖与变更范围检查 | 通过 | 最终本地链接/空白与依赖检查见下文；theme/token 路径与 HEAD 无差异 |
| example 参考目录、分组卡片和实际交互 | 通过所列范围 | 三端已更新目录、分组预览及实际交互；采用本轮原生画面核对，不以旧裸控件页或 theme 截图代替 |

## 行为重点

验证 disabled/loading 阻断、外部值更新无用户事件、选择变化/重选、空/禁用/重复选项、输入组合区/选区/显隐及资源所有权、Skeleton 交互/语义隔离、弹层取消/卸载与一次性结束。样式检查消费同一 theme 角色，包含实际明暗控件、长内容、窄屏、大字号和 RTL。

纯 SwiftUI 宿主和 UIKit 直接使用分别验收；不能以包装可编译代替 Binding、稳定实例、尺寸及生命周期验证。图片/OCR 与辅助功能树分别使用，树中的文字存在不等于截图字形正常。

构建、行为、视觉、原生平台、最低版本和实体机互不替代；未验收项保留明确状态，不放宽断言或借用 theme 历史截图充当本轮证据。20 页遍历只证明当前配置的页面可达与可见，各状态和明暗专项按下文记录，不表示每页所有组合均已运行。

## Swift 当次检查

专用 iOS 26.2 模拟器为 `E7E08A9B-9A96-4184-A920-F74B9E76479C`。本轮不运行原 theme 专项测试；SDK 仅选择 elements 测试：

```sh
xcodebuild -scheme SXXWTheme-Package \
  -destination 'platform=iOS Simulator,id=<DEVICE_ID>' \
  -derivedDataPath /tmp/sxxw-elements-sdk-test \
  -only-testing:SXXWElementsTests -parallel-testing-enabled NO \
  -collect-test-diagnostics never CODE_SIGNING_ALLOWED=NO test
```

最终 `/tmp/sxxw-elements-swift-unit-final10.log` 为 19 项测试、0 失败、TEST SUCCEEDED；对应结果为 `/tmp/sxxw-elements-sdk-test/Logs/Test/Test-SXXWTheme-Package-2026.12.01_20-45-32-+0800.xcresult`。覆盖五档视觉尺寸与独立热区、默认/显式字重及 spacing token、显式样式优先、disabled/loading 阻断、输入组合区/选区/只读/显隐/焦点、受控选择/重选、骨架隔离/保留、一次性结果及观察释放。

App-host 测试使用真实 UIApplication、UIHostingController 和 UIKit presenter，独立于 hostless SPM runner。5 项通过：初始呈现与程序关闭、拆卸一次 hostRemoved 且不写旧 Binding、原生 Input/Button 身份和最新回调、输入自然尺寸、Skeleton 同值刷新保留宿主交互/语义配置。日志及结果位于 `/tmp/sxxw-elements-skeleton-final.{log,xcresult}`；这批同时通过 1 项 Skeleton 原生用例，分别操作两种宿主的加载/换肤，UIKit 还验证输入 123 后收键盘、隔离并恢复原内容。

完整专页/交互基线为 `/tmp/sxxw-elements-controls-final-v2.{log,xcresult}`：8 项 XCUITest、0 失败，其中一个用例遍历 UIKit/SwiftUI 各 20 页并保存截图；另外检查中文键盘与换肤后的文本/键盘保留、受控选择、Dialog 键盘避让与取消、ChoiceSheet 取消、Menu 取消/选择，以及 Secure 显隐后继续编辑。49 个附件 PNG 导出到 `/tmp/sxxw-elements-controls-final-v2-images/`。其后局部修复 Skeleton 与 Badge，没有重复运行无关的 40 页，分别使用上述 Skeleton 原生补验、最终 19 项 SDK 和 Badge 新截图验证。

本轮真实发现并修复：SwiftUI 高度提议使 Input 拉成大空白、空 affix 栈吞掉编辑宽度、原生导航标题中文字形缺失、输入正常/焦点/错误样式映射、Skeleton 同值更新覆盖宿主标记，以及 Badge 超界圆角在原生合成时丢失底色。Skeleton 的新增回归先产生 4 条失败断言，原日志 `/tmp/sxxw-elements-skeleton-red.log` 保留。Badge 的软件 CALayer.render 曾通过但原生截图仍无底色，因此改以真实几何上界及原生截图确认；不以软件渲染代替原生视觉结果。最终新图为 `/tmp/sxxw-elements-badge-{uikit,swiftui}-after-clamp.png`，两种宿主四种状态的底色已分别直接查看确认恢复。

初期模态测试曾放在没有 UIApplicationMain 的 SPM runner，不能成功呈现；相同断言移入真实 App-host 测试，没有通过放宽关闭/回调断言绕过。iOS 13/14 对 UIFocusSystem 新 API 加可用性分支，SwiftUI sizeThatFits 仅在 iOS 16 起使用，旧系统保留 intrinsic size/hugging 回退。

最终源码的最低 target 编译单独执行两条 `swiftc -emit-module -swift-version 5 -target arm64-apple-ios13.0-simulator`，UIKit 与 SwiftUI 均退出 0。审计记录 `/tmp/sxxw-elements-ios13-final-ledger.json` 包含完整命令、当前源 SHA、产物前后 SHA/mtime 和实际退出码；相同序列化产物可保留原 mtime，未仅凭旧产物或空日志宣称成功。复用已编译的 theme 依赖，没有重开 theme 检查。这是当前编译器的 iOS 13 target 检查，不是 iOS 13 设备运行或 Swift 5.9 编译器验证。

## HarmonyOS 当次检查

从 `harmony/` 工作区运行实际构建，不以 Node 测试或 assembleApp 代替 HAR：

```sh
node scripts/build-native.mjs elements
node scripts/build-native.mjs catalog
node tests/run-elements-tests.mjs
```

最终 Segmented 布局修复版构建日志为 `/tmp/sxxw-elements-harmony-har-segment-final.log` 与 `/tmp/sxxw-elements-harmony-hap-segment-final.log`，elements HAR 37 tasks、消费 theme/elements 的 catalog HAP 49 tasks，均为 BUILD SUCCESSFUL。前一批 Progress 修复版日志为 `/tmp/sxxw-elements-harmony-{har,hap}-progress-final.log`。未改动的模型逻辑 6 项测试通过、0 失败，日志为 `/tmp/sxxw-elements-harmony-models-final.log`。构建保留 unsigned signingConfig、HAR 本地依赖、API 能力等警告，不声明无警告或已满足发布签名。

模型测试执行实际 `ElementModels.ets` 的选项/结果逻辑，覆盖重复/失配 ID、空/全禁用菜单、完整选项数据、一次性结果、通知重入和抛错订阅者隔离。它不编译 ArkUI，不证明 `@Prop` 跨边界对象引用身份，也不代替 API 12、Hypium 或原生交互验收。

实际原生运行使用专用 API 26 模拟器及显式 HDC target；可复现脚本为 `harmony/tests/run-native-elements.py`，要求新的产物目录并保存 HAP SHA、脚本 SHA、命令 ledger、布局树、PNG 和逐项断言结果。

10 个唯一行为组已通过：按钮、输入、安全输入、Checkbox、Switch、Segmented、Dialog、ChoiceSheet/Menu、Skeleton/局部 bars/layers/state，以及 Progress。分组运行保留原状态与完整证据，不能把部分失败的 run summary 改写成整套通过：

| HAP / 运行目录（均在 `/tmp/sxxw-elements-harmony-` 下） | 实际通过范围 | 运行状态 |
| --- | --- | --- |
| `5bf67a99…bd58d2` / `p0-final-v2/` | 前 5 个行为组 | 后续因按钮子 Text 定位假设停止，原 failed summary 保留 |
| 同 SHA / `p0-final-rest/` | Segmented、Dialog、ChoiceSheet/Menu，共 3 组 | 后续因 HDC 插入文本而非替换的 fixture 假设停止，原 failed summary 保留 |
| `1b7c554b…13e8564` / `progress-display-gallery-final/` | Skeleton 与局部 bars/layers/state 组合组 | 后续因共享减少动画状态未归一的 fixture 假设停止，原 failed summary 保留 |
| 同新 SHA / `progress-gallery-final/` | Progress 定向与 20 页 Gallery | 2/2 通过，保存 20 张 preview PNG |
| `dd9a2d1c…8d04dc` / `segment-final/` | 最后 md 选中背景满槽修复后的 Segmented 定向行为与布局 | 1/1 通过，未重跑无关组 |

Progress 与 md Segmented 背景宽度两处局部修复分别形成新 HAP，按实际影响复验，不重复无关运行。Gallery 的 SHA 为 `1b7c554bb64279f5df6f566bf4196fc63e3b2810ad3a579a211484d0013e8564`；最终 HAP 为 `dd9a2d1c5b72a25422ec577eb39c26fd7d9d9efa0a3a68815c05939fb38d04dc`，每份 run-config 单独记录实际 SHA/API。最终 Segmented 图为 `segment-final/032-segmented-selected-styles.png`：md 选中 Text/对应 Button 宽度 327/327px，sm 为 183/183px，保持包内容；边缘裁剪最多 1px 舍入差。动态数据、禁用、失配、重选等原断言同样通过。

修正 fixture 时保留完整原断言意图：按真实子 Text 找包含 Button，Skeleton 严格比较原完整值加插入串及前后节点/全文，Progress 先按原生 checked 值归一后检查普通→静态→换肤→StateView→恢复普通。三份先前 failed summary 仍保留原失败原因，不将其整体记为通过。

真实选区定向回归已通过，报告为 `/tmp/sxxw-elements-harmony-selection-fixed/results.json`：Input 原生中文输入后，两次换肤保持节点 `39:703`、焦点和 3 字符部分选区；清除仅一次用户变化，宿主外部赋值不伪造编辑事件。Secure 原先使用原生 showPassword 时会将部分选区折叠为 0，该原断言真实失败；修复为 API 12 帧后恢复原选区，不重设文本、不抢焦点，双向显隐后节点 `39:965`、焦点和选区长度 3→3→3 均保持，隐藏的只读安全值未在布局语义中泄露明文。此处 HDC 原生文本输入与原生 controller 选区是不同检查，不称为真人拼音候选流程。

收口时核对 SDK 声明，发现 `LoadingProgress.enableLoading(false)` 会隐藏指标，不能用于静态等待态。因此仅在减少动画分支改用同品牌角色色的原生 Circle 静态弧（24vp、2vp 线宽），普通分支仍为 LoadingProgress，不显示虚构百分比。新构建的实际亮/暗 PNG 位于 `/tmp/sxxw-elements-harmony-progress-gallery-final/007-progress-static.png`、`009-progress-static-dark.png`，StateView 使用处为 `012-state-static-loading.png`；已分别查看确认指标可见，换肤保持同 Circle 节点。该局部修复前后的 HAP 版本与分组结果分别记录，不把旧 SHA 的通过范围改写成新构建整套重跑。

## Flutter 当次检查

最终有限修改的日志位于 `/tmp/sxxw-elements-flutter-weight-followup/`：`package-analyze.log`、`package-tests.log`、`example-analyze.log`、`example-tests.log` 均退出 0，分别为无分析问题、34 项测试、无分析问题、6 项示例测试。`ios-build.log` 记录普通 elements App 重编；同目录 summary 记录安装、启动和当前中文目录截图。各命令不执行 theme 专项测试：

```sh
# flutter/packages/sxxw_elements
flutter analyze
flutter test

# flutter/examples/catalog
flutter analyze
flutter test test/elements_catalog_test.dart
flutter build ios --simulator --debug --no-codesign --no-pub --target lib/elements_main.dart
```

新增的字重回归先复现显式 48 档仍为 400、应为 heading 500 的错误；修复后验证 foundation、ElementsTheme 与调用处覆盖优先级，并保留 size=null 的宿主继承及名义字号分组。示例测试同时保护关闭结果中文化后的确认/取消区别。

原生引擎基线来自 iOS 26.2 专用模拟器 `E63500C2-D27F-465B-996E-5DB773882283`：4 项业务用例通过（日志另计 tearDown），遍历 20 个专页。检查普通中文值 `中文控件保留123`、选区 2…6 与换肤焦点保持、Secure 显隐、Dialog 取消/确认与退场后完成、菜单类型化选择/取消和已打开菜单的局部主题。此处编辑值经 framework 注入，不能记为真人输入法。报告和实际 PNG 位于 `/tmp/sxxw-elements-flutter-native-verified/`。

独立原生输入通道使用 `native_test/run_ios_input.py --suite elements`；XCUITest 1/1 通过，结果位于 `/tmp/sxxw-elements-native-xcui-delivery/{summary.json,xcodebuild.log,NativeInput.xcresult}`。它通过 iOS 键盘输入普通中文并切换明暗，验证掩码 ASCII 安全文本、显示状态的真实中文再隐藏/显示、按钮事件和 Dialog 结果；未运行原 theme suite，也未改模拟器系统外观。

直接在掩码状态使用 XCUITest.typeText 输入 `安全中文123` 的尝试**未通过**：实际只收到 ASCII 尾部 `123`，工具/平台路径的确切原因尚未确认。失败产物保留在 `/tmp/sxxw-elements-native-xcui-v3/NativeInput.xcresult`；没有把预期改成 123 或宣称此路径修复。最终通过路径分别是掩码 ASCII 和显示状态的真实中文。原生 4+1 是最终字重与结果文案两处小修前的交互基线；小修后执行上面的针对性检查和普通 App 重编安装，未再次运行键盘 suite。

本轮修复了实际观察到的输入/controller 所有权、只读附属操作、浮层退场资源释放、菜单历史项与父 Dialog 关闭竞争、已开菜单换肤，以及示例卡片外框和计数标签布局问题。相关行为由包/示例测试保护；不能以编译成功代替其原生基线。

## 对应动画增量验证

此节独立于上面的原始 P0 基线；本轮动画与导航对齐的实际结果按新产物列明，完成状态不从旧测试推断。实际配方见[动画说明](elements-motion.md)。

Flutter 已完成对应动效、独立骨架和局部减少动画修复：最终包 50 项测试通过、包 analyze 无问题。原 34 项行为回归保留，另有 13 项动画回归和 3 项局部作用域回归。13 项覆盖真实勾形像素、Switch 中间几何/挤压、共享指示块/重排/RTL、Input 颜色、TabBar 滚动、shimmer/淡入、独立与分组时钟、Menu 分段与中断、三类弹层与资源时序。最后 3 项先在原实现真实失败，再用相同断言通过：父骨架组运行时子树 MediaQuery/TickerMode 仍需停止该块扫光，以及后台重建 provider 后前台应恢复；兄弟块继续运行、内容实例和资源释放一并检查。证据为 `/tmp/sxxw-elements-flutter-scope-{red,green,package-tests,package-analyze}.log`。

示例 7 项与两处 analyze 已在独立骨架版通过；最后的 scope 修复只运行上述包级相关检查，没有再跑示例测试。iOS 26.2 原生动效 3 项在 `/tmp/sxxw-elements-flutter-motion-native-verified/`，检查实际 thumb/勾形中间几何、骨架中间内容透明度约 .438 与同实例，以及入场中 Back/退出和 disposal 后结果交付；随后独立骨架 1 项在 `/tmp/sxxw-elements-flutter-skeleton-native/`，以原生 raster 验证扫光变化、减少动画后稳定和卸载。场景 PNG 不冒称精确 35ms 截帧。两组 native 是最后局部 scope 修复前的基线，未扩写为该新路径的原生重验，也没有重跑键盘 suite。

第一次新 Flutter native 尝试在构建后启动阶段停滞，因恢复 CoreDevice 连接而协调取消，未开始测试；记录为启动阶段取消，不计通过，也不认定为组件失败。最终 scope 源码已用 arm64 simulator、`xcodebuild -jobs 2` 重建普通 App，稳定产物和完整命令/源码 SHA 位于 `/tmp/sxxw-elements-motion-scope-ordinary/{Runner.app,summary.json}`。实际嵌入的新 Dart kernel SHA 与旧产物不同，确认没有只复制旧 App。

已将此最终 Flutter 产物安装启动到手动 31F 预览设备，逐字节核对安装后的 Dart kernel SHA `b3869a583fb4a18c4fdcd00c8f756c2a5f563a4dba002af8b9dc783961433819` 与验证产物一致，feedback 源码 SHA 也匹配。当前 Device Hub 独立窗口实际点击 Switch 后，两档值一起 false→true、事件数为 1，中文与动效说明正常；证据摘要为 `/tmp/sxxw-elements-flutter-final-manual.json`。这次快检不替代上面未重跑的局部 scope 原生路径。已关闭空闲的 E635 QA 设备以释放资源，用户手动窗口继续保留。

Swift Menu 的重复触发真实回归已修复：旧方案在系统 popover 内容中自行做显隐，真实取消重开后选择仍失败；最终改为库自身的 UIKit 锚定面板，保留 300ms 分阶段运动、安全区/上下翻转/RTL/长列表和退出后结果语义。`/tmp/sxxw-elements-menu-complete-host.{log,xcresult}` 中 13 项 App-host 通过；`/tmp/sxxw-elements-motion-menu-overlay2.{log,xcresult}` 的同一真实取消→重开→可命中项→选择用例通过。旧失败日志未改写。后续样式修补仍需按影响复验。

Swift 当前 SDK 为 **42/42**（行为与样式 21、动画 9、玻璃 12），日志和结果 `/tmp/sxxw-elements-profile42-green.{log,xcresult}`。覆盖实际标签/图标/底线中间色、子骨架减少动画、菜单触发器样式、Input 清除条件、Card 缺省边框和玻璃互补裁切/拖动/受控拒绝。新增同目标拖动→释放回归先用旧 guard 真实失败：位置 `.9034` 对释放预期 `.9682`、速度 `6.0204` 对 `8.7236`；`/tmp/sxxw-elements-profile42-red.{log,xcresult}` 保留。修复为目标与弹簧 profile 都相同时才复用通道，从当前值/速度切换释放参数，同一断言在 42 项中通过。

最后受影响的双宿主玻璃 UI **1/1** 再次通过（38.356s），结果 `/tmp/sxxw-elements-profile42-glass-ui.{log,xcresult}`。此前 App-host **15/15** 的通过结果为 `/tmp/sxxw-elements-glass-native-final.{log,xcresult}`，相应桥接路径未因最后两文件修补重新运行；其余 Input/Menu/Tab/Choice/Dialog/Skeleton **7 条 UI** 在 `native3` 分组通过，该批整轮曾因玻璃拖动失败，不能写作整套通过，已单独修复复验玻璃。旧 40 页与 theme suite 未重跑。

真实失败分别处理：玻璃右拖曾被 iOS 26 内容返回手势抢走，视频/实际触点证明页面回到了目录，局部横向 pan 协调后同一拖动断言通过；另外 150ms 长按后拖动真实报告了起点与终点两个事件，红测 `/tmp/sxxw-elements-glass-longpress-red.log` 保留，采用参考 hybrid 的抬起提交后，同一断言变绿。示例初期类型编译失败、离屏黑底材质图均未计为通过；最终实际中间帧与双宿主终态位于 `/tmp/sxxw-elements-glass-native-final-images/readable/`，根代理已直接查看中文与互补裁切。这里的中间帧来自受控 App-host，不能当作完整 catalog 背景的视频或 Flutter shader 光学证据。

当前 42 项冻结源的 iOS 13 target 两模块 emit-module 均 exit 0，命令、源 SHA 与产物记录为 `/tmp/sxxw-elements-profile42-ios13/ledger.json`。此前 UIKit example 状态说明截断也已尾修：改为原生多行 UILabel 并沿用 theme 字体，原双宿主玻璃 UI **1/1** 在 `/tmp/sxxw-elements-glass-app-only-final.log` 通过，新 UIKit 图第二行“已切换页面”完整可见。这个尾修已保留在最后 App 与源清单中；旧 appfix ledger `05842ba6…992cef9` 是 41 项时的冻结点，后续版本不冒用其 SHA。

最终使用实际 UI 测试通过的稳定副本 `/tmp/sxxw-elements-final-preview-20261202-profile42-tested/ElementsCatalog.app`，来源和每个文件 SHA 在同目录 manifest；普通 arm64 App build 此前也 exit 0，测试重链接后的 debug dylib SHA 为 `a897fc9ec393db5cfe508cfa470834e081d2aab13f860124a591687541ed1973`。总 ledger `/tmp/sxxw-elements-final-source-ledger-profile42.json` 与源冻结清单中的 31 个源 SHA 已由根代理重新核对一致（aggregate `107aa53e…6517`）。

已将这份副本安装启动到手动 D87，launch arguments 为 `--page liquidGlassTabBar --swiftui`；39 个安装文件逐一匹配，报告 `/tmp/sxxw-elements-swift-final-manual-profile42.json`。当前原生截图 `/tmp/sxxw-elements-swift-manual-profile42.png` 已直接查看，中文、状态说明和底栏可见。此前 appfix 的 7 文件副本和“发现”窗口点击是上一冻结点记录；最终刷新后 Device Hub 窗口暂报 `cgWindowNotFound`，因此不把此前点击当成本次刷新后的窗口交互证明，待解锁后补验。

HarmonyOS 默认 API 12 HAR/HAP 已完成新增导航与受影响 P0 的编译和 API 26 原生分组检查；不同冻结产物分别记录，不把数学测试代替真实帧，也不把旧 HAP 的通过范围扩写为最终示例整套重跑。

其中 P0 动效采帧版的不可变 HAP 为 `05a50d1621f085f3c6148d374aca8a2a63526a0460c6700c77f9eb620c70eed4`，真实 API 26 设备在 `/tmp/sxxw-elements-harmony-motion-native-frames-3/` 记录 10 类×普通/快速反向/中途减少动画共 30 条基础帧断言和 90 张 JPEG。采样读取实际 FrameNode 几何/绘制/透明度，不是模型进度。该批发现的限制继续修复：Skeleton 的 3 条只证明内容交接，未证明 1400ms 扫光；TabBar 的 3 条只证明变化，滚动位置反馈曾反复重启 160ms 显露，不能据此称时长已对齐。后续新产物定向复验两者，结果另列。

### HarmonyOS 动画与导航增量

- 默认 TabBar 的 3 条普通/反向/减少动画在 `/tmp/sxxw-elements-harmony-tab-native-2/` 通过；真实 Text 为 14fp/400，至少 3 个中间色。显露从 54ms 到 211ms 的实际移动为 157ms，已修复视口反馈反复重启的问题。
- `/tmp/sxxw-elements-harmony-glass-native-3/` 的 7 组通过（HAP `4a22d5fa…1a985`）：点击、长按/重选、拒绝更新复位、拖动、RTL、减少动画与换肤、非活动隔离。点击/长按分别记录 22/14 个实际内容呈现样本。原生触摸纳秒时间戳另与同一单调时钟核对；最早连接失败与混用时钟导致的失败记录仍保留，不记为 SDK 时间戳缺陷。
- `/tmp/sxxw-elements-harmony-affected-native-1/` 的 IconButton/Input/Segmented/Skeleton 各 3 条共 12 条通过（HAP `1e46569d…05bd2`），有 36 张实际 JPEG。共享骨架的 3 个 Rect 各有 102 个实际位置，独立骨架有 103 个；同帧归一化位置最大差约 `2.85e-8`，确认共享时钟实际驱动绘制。旧跨 Builder 传 primitive phase 的冻结问题已修复为组拥有的只读时钟，子块释放自己的订阅。
- `/tmp/sxxw-elements-harmony-supplementary-native-5/` 的 9 条通过（HAP `bb2ac3b0…fa77`）：全局纯上下文组合标签使用同一 Text/Icon 节点呈现 6/10 个中间色，重排/改文案/禁用/失配保留受控值；局部减少动画/非活动骨架各只有 1 个位置，运行中的兄弟块有 85 个。玻璃普通/反向分别有 42/50 个实际指示器位置。该批玻璃减少动画在首个中间态呈现前到达，仅证明静态终态；更严格的可见中途打断另列，未由此推断。
- 删除当前标签→保留失配宿主值→清空→恢复在 `/tmp/sxxw-elements-harmony-tab-removal-native-1/` 真实通过（HAP `4fc11663…9223`），选择事件始终为 0，没有崩溃；未为静态猜测修改选项校验。
- 最后仅改示例中断编排后，`/tmp/sxxw-elements-harmony-glass-interruption-native-2/` 的 2 条强断言通过（HAP `0d6a6882a3aba0634de9bfe8b4219a5d7cb8f8d5b05a2746067c3d519397f15d`）：先观察至少 3 个实际指示器位置再触发反转/减少动画，反转有 47 个实际位置，减少动画已显示 4 个位置后 snap，700ms 后尾部完全静态。之前固定 144ms 的演示因 value 的 postFrame 合并晚于 reduce flag，在负载下没有建立先动再停顺序；红测保留，没有调整组件 spring 或放宽断言。
- 同一最终 HAP 的 `/tmp/sxxw-elements-harmony-final-contracts-native-1/` 有 3/3 通过：Input 跨两次明暗保留文本/焦点与节点 `42:746`；Secure 双向显隐保留节点 `42:1036`、焦点和 3 个字符的部分选区；Segmented 检查选择/重选、禁用、重排、失配和同 ID 文案/禁用更新。最后正常停止本任务专用 HVD 以交接资源，数据保留；`/tmp/sxxw-elements-harmony-final-hvd-stop.json` 记录实际退出，未操作其他 HVD。

ArkUI 自定义组合标签采用全局纯 `$$` 模板直接引用；捕获宿主 `this` 的转发模板及本轮 LocalBuilder 尝试实际保留初始色，失败记录保留在 `supplementary-native-1…4`。不承诺这些模板形式具有同样的动态刷新。Menu 采用原生 bindMenu 保留长列表滚动/结果语义，其退出时序由平台控制，不能声称 300ms 全段精确一致。实际逻辑/数学检查共 17 项通过，日志 `/tmp/sxxw-elements-harmony-elements-tests-final-3.log`；仍不代替 HAR 或 ArkUI。

分组索引 `/tmp/sxxw-elements-harmony-final-evidence-index.json` 汇总上述 9 份通过记录与完整 HAP SHA。根代理已重新计算每份 HAP、核对 summary 的通过状态和记录数全部一致；索引中的基础帧批次只采用注明未变的有效范围，不将重叠记录累加为唯一用例总数。

最终源清单 `/tmp/sxxw-elements-harmony-final-source-manifest.json` 的 90 个文件 SHA 已由根代理逐一复核一致（tree SHA `48a99746…d2fb`）。最后 SDK 变更后的 HAR 为 `custom-label-har-3`，37 tasks/6.019s；其后只有 catalog 演示/编排与测试文档变化，最终默认 HAP 为 `glass-interruption-hap-2`，49 tasks/6.503s。未把失败的 Observed 模板实验保留为公开实现。

### HarmonyOS API 26 原生玻璃预览

独立 `glassPreview` product/bundle 明确使用 API 26，默认 catalog 与 HAR 继续 API 12。`/tmp/sxxw-elements-harmony-native26-native-4/` 检查通过，HAP SHA `acf3a31db74eb25e28024a8fd28fbf816ea7de8c6222f5b97258ec8ad0c2c776`，构建日志为 `native26-hap6`。实际浮动底栏范围 `[206,2391,1074,2615]`，普通底栏 `[0,2461,1280,2685]`；暗色标题/卡片分别采到 6184/5884 个精确主文本色像素，缓存 Scroll 节点身份保持 `37:90`。根代理直接查看 `004-native26-dark.png` 确认文字和图标可见。

先前只有 build 或常规底栏的记录没有算作浮动材质通过；随后补齐 barOverlap，并修复缓存页 theme 快照与模板图标后，才完成上述真实检查。系统浮动栏的自适应宽度与独立兼容底栏不同，这个预览不证明 Flutter shader 与系统材质的逐像素一致性。接入步骤见[独立原生预览](../harmony/examples/native-glass-preview/README.md)。

### Flutter 导航与样式增量

最终包级检查在 `/tmp/sxxw-flutter-final-packages/summary.json`：core **61/61**、glass **6/6**、catalog **8/8**，三处 analyze 均无问题；包括原 P0 动画/作用域回归、TabBar、图标与输入样式和受控玻璃底栏。聚焦未选标签显露过程中开启减少动画/TickerMode 的真实红测已用同一断言变绿；推测的 ThemeExtension.lerp 修改在正确等待主题过渡后被撤回，没有无依据修改 theme。37 个冻结输入文件 SHA 已由根代理复核一致（manifest SHA `b32d55a7…9d98`），不运行 theme suite。

普通与 integration App 均以 arm64、jobs1 串行构建通过，构建命令与日志见 `/tmp/sxxw-flutter-navigation-build/summary.json`。普通副本为 `/tmp/sxxw-flutter-navigation-ordinary/Runner.app`，Dart kernel SHA `8a031f01c2e6351465cfa6bdcae25ac3fbc6b5bbcf8a4f45103e985a5b0fabea`，完整 bundle 清单 SHA `774853fb7c72d14d192202a44191e34feaf277533ea1e8ba5793a04a9896b3c4`。原生使用独立 E635 QA 设备与已封存测试 App，不把测试入口装入用户手动预览。

原生首轮 4 组交互通过，但整轮 exit1：首次截图仍是测试框架的 `Test starting…` 占位画面，未将后续正确 PNG 当作其通过证据。fixture 随后保持 `onlyPumps`，等待匹配提交的 engine frame 的 raster timing，再读取 native PNG；绘制计数仍须不增加，像素期望不放宽。第二次已读到正确背景/玻璃像素，但 fixture 的 Semantics 释放晚于 WidgetTester 核查而整轮失败；已改为在 test body 返回前 finally 释放。两份失败记录均保留在 `/tmp/sxxw-flutter-navigation-native/`，最终分组结果另列。

最终 `/tmp/sxxw-flutter-navigation-native/verified/` **5/5 业务组通过**，driver exit0（框架的 +6 包含 tearDownAll）。覆盖首提交场景、玻璃选择/重选/拒绝拖动后的实际指示器与语义复位、TabBar 禁用/程序更新与局部横向显露、无 Theme fallback/原生 reserved-region 路径、真实目录进入/换肤/返回。首提交 engine frame 与 raster frame 都为 3，Dart draw 1→2 后，截图及像素读取结束仍为 2；背景 RGBA `49/93/129/255`、玻璃内部 `83/110/131/255`。根代理查看对应 native PNG 与暗色 catalog 图，中文和玻璃内容可见。未将 runtime26 上插件正常返回扩写为 iOS15 最低系统运行通过。

37 个包级冻结输入在原生后再次匹配；两次失败仅改 integration fixture，普通 App 无需重新构建。最终已安装启动到手动 31F，61 个文件与普通稳定副本一致，kernel SHA 同上；根代理也复核 81 条 bundle 路径/权限/内容清单一致，记录 `/tmp/sxxw-elements-flutter-final-manual-navigation.json`。当前原生目录截图 `/tmp/sxxw-elements-flutter-manual-navigation.png` 已查看确认中文正常；窗口快检与 Swift 相同暂受访问错误阻碍，未借用历史点击作新证据。

这里的验证是首个已提交且已光栅化的 Flutter 场景，不能证明启动屏或第一显示 vsync 无闪，也不是性能 benchmark。

最终总 ledger 为 `/tmp/sxxw-flutter-navigation-native/summary.json`；source-ledger 另含 37 个冻结输入、实际 native fixture/driver SHA 及普通/最终测试产物映射。最终测试 App 为 integration-v3（kernel `738fe49c…50e63`），不同于首轮预构建版本；普通 App 仍为已核对的 `8a031f01…fabea`。E635 已 shutdown exit0 并复核为 Shutdown，未关闭用户手动预览设备。

## 变更与文档检查

最终根预检覆盖 157 个变更/新增文件（127 个新文件）、35 个 Markdown 和 242 个本地链接，UTF-8/合并标记、新文件与已跟踪差异空白检查均无问题。`swift package dump-package` 确认为三个 theme 与两个 elements 产品，依赖方向正确，无 route 产品；Flutter/Harmony elements 直接依赖各自现有 theme，Flutter core 不引入可选玻璃 plugin。根代理已复核 Swift 31 个冻结输入、Harmony 90 个源文件与 9 份 HAP 证据索引、Flutter 37 个包级输入及安装副本；具体批次和 SHA 见上文，不把分层结果称作最终产物重跑全部历史测试。

对 `design/`、`tools/tokens/` 及三端 theme SDK 源码与实现前基线作差异核对，包含禁止新增文件的检查，结果均无变化；没有重开 theme 行为审计。文档只澄清 theme 的历史状态及当前 elements 消费入口。上述实现验收阶段未暂存、提交或推送；后续用户已另行授权交付本次源码与文档，具体提交及远端状态以 Git 历史为准。未发布包。

## 模拟器画面与窗口

三端原生 example 均已在上述模拟器运行。用户要求查看模拟器时，又分别执行 `simctl io <UUID> screenshot` 获取 Swift / Flutter 当前画面，保存在 `/tmp/sxxw-elements-{swift,flutter}-simulator-current.png`；它们是原生截图，不是浏览器模拟页面，也不是可交互的窗口。

此前只检查旧版 `Simulator.app` 路径并将其不存在等同于 GUI 缺失，该判断不准确，现已纠正。当前 Xcode 27.1 已提供 Apple 签名的 `/Applications/Xcode.app/Contents/Applications/DeviceHub.app`；[官方 Device Hub](https://developer.apple.com/documentation/xcode/device-hub/) 提供可操作的模拟器窗口，无需拼装旧版 Simulator 或修改现有工具链。

此前的 `cgWindowNotFound` 已定位到 Mac 锁屏，用户解锁后原生管理界面恢复。随后观察到 `simctl` 中设备正常，而 Device Hub / CoreDevice 目录只有已不存在的旧设备，原生日志存在打开 interaction window 的 CoreDeviceError 1000。等待两端自动化空档后，仅刷新当前用户的 CoreDeviceService，设备目录立即恢复；没有关闭模拟器、清空内容或重置其他项目设备，也未更改锁屏安全设置。

现已打开两个独立的 iOS 26.2 compact 预览窗口：Swift 为 `D87D995A-4E67-42B4-992E-E7B5ED9D42C6`，Flutter 为 `31F4569C-8CE6-4E10-957F-2357738D9A4E`。已通过 Device Hub 的真实窗口点击输入专页，分别输入 `123`、`456` 并核对可见编辑值；Window 菜单同时列出 `Swift Elements Example` 和 `Flutter Elements Example`。这次有实际可操作窗口证据，手动预览与自动化 QA 设备保持隔离。Unicode 直接注入未在此 GUI 快检中产生中文编辑值，中文相关的既有原生结果仍按上文分别记录，不扩写本次 GUI 快检范围。

Harmony 已存在标题为 `Emulator` 的本任务窗口，停在最终 Segmented 页；自动前置请求未成功，不将请求激活记为已前置。窗口入口为 `/Users/dbb/.harmony/command-line-tools-26.0.0.865/command-line-tools/emulator/Emulator.app`。上述窗口连接状态不改变已有的原生测试结果。

2026-12-02 本轮增量收尾后，为串行运行 Swift/Flutter，已正常停止专属 `SxxwThemeQA20261201` HVD，保留数据。准确重启脚本为 `/tmp/sxxw-elements-harmony-restart-owned-hvd.sh`（语法检查通过，未立即重新运行）；不声称鸿蒙窗口此时仍连接。Swift/Flutter 手动预览设备与 QA 设备分开管理。

## 当前手动预览的中文缺字补验

用户再次确认问题为中文方框或缺字。本次明确补齐 ElementsCatalog 的原生底栏字体：三种 UITabBarItem 布局、normal/selected 等状态、standard/scrollEdge appearance 与 item 属性均消费现有宿主字体，换肤同步更新。字体资源继续属于 example，theme SDK 不新增字体或改默认族。按钮动画的 UIFont 端点保留原 resolver 对象，另保护插值前后的字体属性一致性。

修复后只在 QA 设备运行过新构建，手动 D87 仍显示旧 App，导致用户继续看到缺字；此交付漏项现已纠正。已实际安装稳定副本 `/tmp/sxxw-elements-font-preview/ElementsCatalog.app` 到 D87，来源 manifest 在同目录，随后通过 Device Hub 当前窗口核对：目录标题/分组/说明、导航标题与“目录”返回项、四类按钮、输入标签/placeholder/helper/error、两个底栏标题，以及 SwiftUI 输入封装页均显示正常中文。另直接查看同一字体修复构建的原生 Menu 场景 `/tmp/sxxw-elements-menu-before-selection-small.png`，菜单项和底栏中文正常；这张图只用于字形与场景，不证明菜单选择回归已通过。

独立源码核对覆盖目录、预览卡、SwiftUI 标签桥接、输入、选择、展示和弹层字体入口，未发现新的明确 App 字体漏项；源码审查不替代未实际展示的系统菜单验收。模拟器系统键盘工具栏的已知环境缺字仍单独保留，未把 App 自带字体修复称作系统字体已修复。上述稳定副本不是最终动画交付构建，后续 Menu/Skeleton 修复完成后仍需更新手动预览。

## 已知边界

- Swift SDK 的 iOS 13 target 编译与 iOS 26.2 运行分别记录；未在 iOS 13/15 最低系统运行，也未用 Swift 5.9 编译器验证。
- Flutter elements 的 Android/Web/桌面构建与运行、实体机、最低 Flutter/Dart 工具链未验收；原生 iOS 输入通道不证明所有输入法和真人拼音候选组合通过。theme 的历史 Web 结果不替代 elements 验证。
- HarmonyOS 使用实际 API 26 工具链与模拟器，API 12 最低运行、实体机和 Hypium 不由 Node/HAR/HAP 结果证明。
- 三端完整读屏、键盘遍历、RTL、大字号、减少动画和多窗口矩阵尚未完成；已验证的局部行为不扩写为全平台无障碍通过。
- iOS 模拟器的系统键盘工具栏仍有缺中文字形的环境现象；本例自带字体只覆盖 App 内容，未修复系统键盘字体。
- Switch/Segmented 的动效适配、Skeleton 保留内容、ArkUI API 12 的只读/回调身份与 Flutter 呈现所有权差异见 [实现说明](elements-implementation.md) 及平台 README；没有用截图宣称逐像素和逐帧一致。
- 玻璃底栏共同几何、受控交互与运动配方已定向验证；UIKit 系统玻璃、ArkUI API12 兼容磨砂、API26 系统 Tabs 与 Flutter shader 的光学效果不等价。ArkUI Menu 的系统外壳退出时序仍由平台控制；动态组合标签的纯上下文模板限制见[导航说明](elements-navigation-alignment.md)。

上述 `/tmp` 为本机本轮临时证据，不提交二进制测试产物；可复现命令和测试源码随仓库保留。文档与示例启动说明见 [Swift](../swift/Examples/ElementsCatalog/README.md)、[Flutter](../flutter/examples/catalog/README.md)、[HarmonyOS](../harmony/examples/catalog/README.md)。
