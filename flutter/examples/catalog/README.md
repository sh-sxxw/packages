# SXXW Theme 与 Elements 画廊

默认 theme 入口使用 Flutter 原生 Material 控件消费 sxxw_theme，提供原生控件、66 基础色、设计基础、112 组件角色四页；顶部选择 system/light/dark，调色板按钮切换固定宿主品牌覆盖，恢复按钮回到初始黑色模式。输入内容由宿主持有，切换主题时保留。原生对话框/底部面板用于检查主题继承。另有独立的 Elements P0/P1 画廊，消费同仓 sxxw_elements；统一 route 暂未实现。

从仓库根进入示例目录后运行：

```sh
cd flutter/examples/catalog
flutter pub get
flutter run
flutter analyze
flutter test
flutter build web
```

项目包含 Android、iOS、Web 工程。iOS 实机签名由宿主自行配置，仓库不写个人 development team。示例不使用持久化，仅当前进程保留主题偏好；刷新/重启回到初始状态。组件角色色块展示数据，不表示对应组件已经交付。

`sxxw_theme` 通过仓库内相对 path 依赖接入，无需克隆参考库或修改本机包路径。

示例声明 Material Icons 和 Flutter 模板中的 Cupertino Icons 字体。中文由示例宿主通过 `SxxwThemeController.fontFamily` 注入 `CatalogNotoSansSC`，避免原生运行环境缺失系统中文回退字体时显示方框。资源采用与 Swift example 相同的 [Google Fonts Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) 完整可变字体，约 17.8 MB，随 App 附带 [OFL 1.1 许可](assets/fonts/OFL.txt)，运行时不下载。SDK 包继续默认使用平台字体，不携带此资源；示例没有引入参考库字体或品牌资源。

## iOS 原生验收

使用专用、已启动的模拟器，并在每条命令中指定 UUID。以下命令在本示例目录执行；替换 `CATALOG_SIMULATOR_ID`，不要使用 `booted` 代替设备 ID。

```sh
export CATALOG_SIMULATOR_ID='<SIMULATOR_UUID>'
flutter pub get
xcrun simctl ui "$CATALOG_SIMULATOR_ID" appearance dark
SXXW_THEME_ARTIFACT_DIR=/tmp/sxxw-flutter-integration \
  flutter drive --target integration_test/theme_native_test.dart \
  --driver test_driver/native_theme_driver.dart \
  -d "$CATALOG_SIMULATOR_ID" --no-pub --timeout 240
```

该测试在 iOS Flutter 引擎运行，检查亮色、黑色、系统模式解析出的实际背景 token、同一 controller 的中文内容、选区和焦点，并保存原生截图与 `native-report.json`。测试另对中文段落的真实渲染像素比较普通/中等字重与显式 `wght=400/500`，防止可变字体落到默认 Thin 轴。这里的文本由 `WidgetTester` 注入编辑值；系统键盘通道由下面的独立测试覆盖。持续进度动画使用有界等待，不依赖 `pumpAndSettle`。

独立 XCUITest 需要 Xcode 与已安装的 XcodeGen。先构建并安装普通入口的 App，再选择一个新的产物目录运行：

```sh
flutter build ios --simulator --debug --no-codesign --no-pub --target lib/main.dart
xcrun simctl install "$CATALOG_SIMULATOR_ID" build/ios/iphonesimulator/Runner.app
python3 native_test/run_ios_input.py \
  --device "$CATALOG_SIMULATOR_ID" \
  --artifacts /tmp/sxxw-flutter-native-input
```

该测试通过 iOS `XCUITest.typeText` 输入 `中文主题保留123`，切换亮色、黑色和系统模式后检查文本与原生键盘保留，并采样原生截图背景像素。随后宿主脚本把模拟器系统外观从黑色改为亮色，检查系统模式跟随且输入保留。结果写入 `summary.json`、`xcodebuild.log` 和 `NativeInput.xcresult`，截图附件可用以下命令导出：

```sh
xcrun xcresulttool export attachments \
  --path /tmp/sxxw-flutter-native-input/NativeInput.xcresult \
  --output-path /tmp/sxxw-flutter-native-input/attachments
```

`typeText` 覆盖系统输入通道，不代表真人拼音候选组合、所有输入法或实机已经验收。宿主也可给集成测试设置 `SXXW_THEME_OCR_TOOL`，工具协议为 `<tool> <screenshot.png> <output.json>`，JSON 中 `observations[].text` 用于核对最终截图可见的中文输入；不设置时仍保留截图供视觉检查。

实际执行结果由本次交付记录报告；Web 构建或浏览器截图不证明移动设备、输入法和读屏路径已通过。


## Elements P0 画廊

Xcode 27 的 iOS 交互窗口由 [Device Hub](https://developer.apple.com/documentation/xcode/device-hub/) 提供，可从 Xcode → Open Developer Tool → Device Hub 打开。先运行下方 elements 入口，再在 Device Hub 选择对应设备查看屏幕；仅有 `flutter run` / simctl 进程或截图不表示窗口已经打开。不需要为旧 `Simulator.app` 路径不存在另行拼装模拟器。

原 theme 入口保持可用；工具栏的“通用控件”也可进入 elements。独立入口在本示例目录运行：

```sh
flutter pub get
flutter run --target lib/elements_main.dart
```

画廊参考 `a_elements` 的目录与组件专页组织：宽屏侧栏 220、窄屏目录 drawer 280、56 header、内容最大宽 820，标题/说明与分组 preview cards 分开；预览区在上、caption 在下，整体边框和圆角包含两部分。20 组 P0 都有实际专页，按钮有五档尺寸/加载启停与事件计数，Switch 有同值两尺寸/程序化更新，Segmented 有六组合/重排/长文案/失配值；输入、面板、菜单与蒙层均可实际操作。

固定 header 的明暗按钮在键盘显示和滚动时仍可用。专页“状态与适配”可切换禁用、减弱动画、RTL 和字体倍率；字体继续由示例宿主持有，组件不打包字体。P0历史交付时未含P1，当前P1扩展另见文末；交易与统一 route 未加入。组件 API 与适配差异见 [elements](../../packages/sxxw_elements/README.md)。

## Elements 原生验收

先使用专用、已启动的 iOS 模拟器，并显式指定 UUID；不要用 `booted`。下列命令在本示例目录执行：

```sh
export CATALOG_SIMULATOR_ID='<SIMULATOR_UUID>'
SXXW_ELEMENTS_ARTIFACT_DIR=/tmp/sxxw-elements-native \
  flutter drive --target integration_test/elements_native_test.dart \
  --driver test_driver/elements_native_driver.dart \
  -d "$CATALOG_SIMULATOR_ID" --no-pub --timeout 240
```

原生引擎测试遍历 20 专页并保存当前实现 PNG，测试普通中文值/选区/焦点与明暗、Secure 显隐、Dialog 取消/确认，以及打开菜单时的局部主题与类型化选择。这里的编辑值由 framework 注入，不能描述为真人系统输入法。

独立系统输入通道用例使用 XCUITest（需要 XcodeGen），先安装普通 elements 入口 App：

```sh
flutter build ios --simulator --debug --no-codesign --no-pub --target lib/elements_main.dart
xcrun simctl install "$CATALOG_SIMULATOR_ID" build/ios/iphonesimulator/Runner.app
python3 native_test/run_ios_input.py --suite elements \
  --device "$CATALOG_SIMULATOR_ID" --artifacts /tmp/sxxw-elements-input
```

`--suite elements` 不运行原 theme XCTest，也不切换模拟器系统外观；它通过真实 iOS 键盘输入，检查普通中文与明暗、掩码 ASCII 安全文本、显示状态下中文→掩码→再显示、按钮事件和 Dialog 结果。未传 suite 时仍是原 theme 用例。结果写入 summary、xcodebuild.log 和 NativeInput.xcresult；附件导出方式同上。

2026-12-01 的限定状态：iOS 26.2 模拟器原生引擎 4 项业务测试通过（日志另含 tearDown），遍历了 20 专页并保留代表页 PNG。独立 XCUITest 1/1 通过。随后修正显式按钮档位的 body/heading 字重，并将示例关闭结果改为中文；该有限修改复验为包 analyze 无问题、34 项测试通过，catalog analyze 无问题、6 项测试通过，包含 foundation/scoped/callsite 字重优先及确认/取消文案区分。普通 elements App 已重新编译、安装并启动，目录截图中文清晰；这不替代控件交互复验。此前原生 4+1 结果是这两处小修前的基线，没有再次运行键盘 suite。

Widget 编辑注入保留中文与组合/选择范围，不等于真人拼音候选流程。直接在掩码状态用 XCUITest.typeText 输入“安全中文123”的尝试**未通过**：实际只送入 ASCII 尾部“123”；工具/平台路径的确切原因待确认，没有把该路径称已修复或把预期改成123。独立验证分别采用掩码 ASCII 和显示状态真实中文，再检查隐藏/显示的值保持。Android、实体机、真人拼音组合、VoiceOver/TalkBack 与最低工具链尚未验收；iOS 系统键盘工具栏字体环境也未由 App 字体修复。

本机当轮临时证据：有限修改复验为 `/tmp/sxxw-elements-flutter-weight-followup/summary.json`；此前基线为 `/tmp/sxxw-elements-flutter-verification/summary.json`、`/tmp/sxxw-elements-flutter-native-verified/native-report.json` 与该目录 PNG，独立系统输入结果为 `/tmp/sxxw-elements-native-xcui-delivery/summary.json`、`xcodebuild.log`、`NativeInput.xcresult`。失败的直接掩码中文尝试保留于 `/tmp/sxxw-elements-native-xcui-v3/NativeInput.xcresult`，不属于最终通过的输入路径。

## Elements 动效验收

Checkbox、Switch、Segmented、输入、Skeleton、Dialog、Sheet、Menu、TabBar 专页现在有“动效演示”预览卡片，说明实际时序并提供直接可用的减弱动画开关。Skeleton 另有独立扫光预览，组内继续共享时钟。现有受控值切换、程序化更新、文案/顺序调整、骨架/内容和打开/关闭交互都消费本次 SDK 动效。Button/IconButton 保留原生 Material 反馈，其他无对应动效的装饰控件不额外弹跳。

源检查更新为 sxxw_elements analyze 无问题、47 项测试通过，catalog analyze 无问题、7 项测试通过。其中新增 13 项动效用例检查勾形/扫光/共享滑块真实像素、有限动效中间帧、快速反向、颜色与下划线、滚动、中途减少动画、入场返回、卸载与退场后的 Future。原 34 项行为/语义/布局/像素回归仍保留。宿主用 TickerMode/Visibility 隐藏保留页面时停止资源；裸 Offstage 不会通知 Flutter 的 ticker，本库不宣称可以自动感知。

独立原生动效入口在本示例目录执行；沿用上面的专用 UUID：

```sh
SXXW_ELEMENTS_ARTIFACT_DIR=/tmp/sxxw-elements-motion-native \
  flutter drive --target integration_test/elements_motion_native_test.dart \
  --driver test_driver/elements_native_driver.dart \
  -d "$CATALOG_SIMULATOR_ID" --no-pub --timeout 240
```

该入口有 3 项业务测试，检查实际 iOS Flutter 引擎的选择动效采样、减少动画终态、骨架保留/内容淡入和入场返回后的资源释放。采样数值在截图收集前记录，收集 PNG 自身需要时间，因此不把 PNG 称为精确 35ms/45ms 帧。中间帧的精确时序和像素由受控 widget 时钟测试负责。该入口不重复系统键盘、真人拼音或主题专项验收。

独立骨架的定向原生入口为 `integration_test/elements_skeleton_native_test.dart`，可使用同一 driver 与专用 UUID。它只检查独立扫光的真实渲染像素发生变化、开启减少动画后的像素稳定，以及卸载无异常；组内共享/独立时钟切换、后台、TickerMode 和释放的计时回归由 widget 测试覆盖。

2026-12-01 本次动效实际结果：包 47 / 示例 7 项测试通过，两处 analyze 无问题。iOS 26.2 专用模拟器上的动效入口 3 项业务测试通过；随后补充独立骨架，并通过它的 1 项定向原生测试。前者实际采样到滑块宽度 18.077（静态 18）、Checkbox scale 1.0033、内容淡入 opacity 0.438 和面板入场 offset 0.0926；数值受真实帧调度影响，不当作精确 35ms 的预期值。独立骨架验证使用局部 RepaintBoundary 像素，避免把系统状态栏变化误算为扫光。

证据目录分别为 `/tmp/sxxw-elements-flutter-motion-native-verified/` 与 `/tmp/sxxw-elements-flutter-skeleton-native/`，均有 `drive.log`、`native-report.json` 和当前 PNG。此前一次原生尝试在 Xcode build 完成后尚未进入测试，按设备服务恢复协调而取消，记录为启动阶段取消，不计通过或控件失败。系统掩码中文输入的既有失败边界保持上节记录；本次动效测试没有重新验收或更改该结论。

补齐独立骨架后的普通 elements App 也已构建成功（Xcode 34.6s），独立保存于 `/tmp/sxxw-elements-motion-ordinary/Runner.app`，目标为 `lib/elements_main.dart`。本次源检查、3+1 原生动效、构建和保留范围汇总于同目录 `summary.json`。3+1 是动效的定向验收，未将此前的 20 专页或系统键盘记录改称本次全量原生重验。

随后独立审查补充了骨架组内单块的局部减少动画/TickerMode，以及后台重建后恢复共享相位的三项回归；三项均先在原实现失败，修复后同断言通过。最新包测试为 50 项、analyze 无问题，实际比较受限块静态像素、兄弟块继续扫光、解除限制后恢复、实例身份、单时钟与卸载清理。日志为 `/tmp/sxxw-elements-flutter-scope-{red,green,package-tests,package-analyze}.log`；本次没有重跑示例 7 项或 3+1 原生基线，也不把它们描述成局部 scope 新路径的原生验收。

局部 scope 修复后的普通 App 已通过现有 `ios/Runner.xcworkspace` 构建（`xcodebuild -jobs 2`，仅 arm64 模拟器，119.97s），其 Flutter build/embed 脚本重新编译 `lib/elements_main.dart`。新的独立副本为 `/tmp/sxxw-elements-motion-scope-ordinary/Runner.app`，同目录 `summary.json` 保留命令、源码/内核 SHA、红绿回归与未重跑范围；没有覆盖先前的 3+1 原生证据，也没有操作手动预览设备。

## 本次 TabBar 与玻璃主底栏

用户已指定 ALiquidGlassTabBar 为主底栏参考，不另建普通 MainTabBar。TabBar 专页增加横向长标签、程序化首末项与可见位置保持示例；目录新增“LiquidGlassTabBar 主底栏”，打开独立全屏预览，宿主持有页面、下标、重选次数、主题与减弱动画。示例文案为首页/浏览/消息/设置，不含交易功能。

catalog 显式 path 依赖可选 sxxw_elements_glass；该依赖的 iOS plugin 要求15.0，catalog既有15.0目标保持不变，core P0不传递该plugin。普通 main.dart / elements_main.dart 在 runApp 前完成初始化，预览页面也在准备完成后挂载玻璃层。正文使用 extendBody，并由宿主预留底栏空间。

按用户优先顺序完成的本轮包级结果：core61项、可选glass6项、catalog8项测试通过，三处分析无问题，所有测试顺序使用concurrency=1；未重跑theme包suite。新增catalog流程验证目录进入主底栏、选择/重选、程序化更新、明暗与返回，保留原P0示例。iOS arm64模拟器普通App与独立navigation测试App使用xcodebuild -jobs1串行构建成功；iOS26.2专用模拟器上的新导航/玻璃5组原生定向全部通过（框架输出6包含tearDownAll）。此前原生3+1不作为这次TabBar/Liquid通过证明，系统掩码中文的既有失败限制保持。

新增原生脚本为 `integration_test/elements_navigation_native_test.dart`。首帧探针临时使用 `onlyPumps`，initialize后首次挂载玻璃；匹配提交engine frame与真实raster timing后才调用iOS原生窗口截图，不再pump或替换为settled场景。实际engine frame3与raster frame3相同，Flutter绘制计数1→2，截图及像素读取后仍为2；固定背景RGBA49/93/129/255，玻璃内83/110/131/255。它取证的是保持不变的首个已提交Flutter玻璃场景；并非App启动屏、首个显示器vsync或完整启动过程无白闪的证明。

其余四组分别覆盖真实选择/重选/拒绝拖动后指示器及语义回位、中文/明暗/RTL/减少动画，TabBar受控更新不发事件/禁用/失配/仅局部横向显露，无Theme/系统暗色的默认Theme一致性及原生插件API降级，以及实际catalog主底栏入口的选择/重选/切主题/返回。声明iOS15下限不等于在iOS15运行过，未补跑Android、实体机、读屏或系统拼音。

本轮最终原生证据在 `/tmp/sxxw-flutter-navigation-native/verified/`，包含driver日志、`native-report.json`与7张PNG。首轮过早截图实际是黑底“Test starting…”占位图，次轮同步正确但fixture自己的语义句柄在测试核查之后才释放；两个失败均保留在同目录的 `attempt1/`、`attempt2/`。仅修正integration的真实raster等待与try/finally清理，未放宽原颜色/绘制次数断言，未修改37个已验收的库/示例/包级测试冻结文件。

```sh
SXXW_ELEMENTS_ARTIFACT_DIR=/tmp/sxxw-flutter-navigation-native \
  flutter drive --target integration_test/elements_navigation_native_test.dart \
  --driver test_driver/elements_native_driver.dart \
  --use-application-binary /tmp/sxxw-flutter-navigation-integration-v3/Runner.app \
  -d E63500C2-D27F-465B-996E-5DB773882283 --no-pub --timeout 240
```

本轮包级日志：`/tmp/sxxw-flutter-final-packages/`。Tab焦点未选中显露的中途降级经历真实失败并修复；其他首次测试问题分别为未等主题动画完成、虚拟列表回收后应滚回结果行、Semantics的Tristate类型匹配，原预期值与行为断言均保留。原生验证开始前按冻结清单核对源。

初次构建记录为 `/tmp/sxxw-flutter-navigation-build/summary.json`，测试fixture后续两次构建另有同目录的v2/v3日志与JSON。普通入口独立副本在 `/tmp/sxxw-flutter-navigation-ordinary/Runner.app`，最终测试入口在 `/tmp/sxxw-flutter-navigation-integration-v3/Runner.app`；各自的 `artifact.json` 记录kernel SHA及全bundle manifest SHA，`bundle-manifest.json`覆盖全部相对路径、文件内容、权限和符号链接。测试App与供用户浏览的普通App分别保留。只操作专用E635测试设备，结束后已关闭；未操作手动31F或主机GUI。完整源码/构建/运行记录汇总于 `/tmp/sxxw-flutter-navigation-native/summary.json`。


## P1 通用控件示例

2026-12-03新增10个独立目录入口：`p1-radio`、`p1-mixed`、`p1-slider`、`p1-date`、`p1-date-range`、`p1-popup`、`p1-tooltip`、`p1-progress`、`p1-count-badge`、`p1-input-combinations`。在现有elements入口运行并从目录选择，继续使用现有中文字体、预览卡片、明暗/禁用/减少动画/RTL/大字号控制。

场景提供接受/拒绝请求、程序更新、Slider事件计数、纯日期草稿/确认/取消、禁用日、Popup手动关闭/结果、进度模式、零值与上限角标、数字分隔符和输入对，均为实际交互而非静态样图。布局复用a_elements画廊风格；参考缺少独立实现的能力及契约增强见[Flutter P1 通用控件](../../packages/sxxw_elements/README.md#p1-通用扩展)。

2026-12-03最终合并源的core全量116项、catalog全量10项通过，两处analyze无问题。运行输入147项SHA为`48de44fe20e018c6c694da891e9a95d4b317945fed1292f14c238396ad98bd6a`；已逐文件确认与执行116项测试的隔离副本一致，没有拿旧P0结果代替新能力。

P1原生引擎入口为`integration_test/elements_p1_native_test.dart`，仍使用现有driver与显式专用UUID。iOS27.0实际执行5组业务用例通过，报告保留原focus断言、同一EditableText、正反选区2/6和6/2、分组退格两步、Slider数值边界及日期/浮层结果，并保存9张PNG。证据副本在`/tmp/sxxw-p1-flutter-final/peer-merged-native/`，单独的integration产物SHA见`peer-merged-integration/`。

普通App另以`lib/elements_main.dart`、arm64模拟器、`xcodebuild -jobs1`构建，冻结于`/tmp/sxxw-p1-flutter-final/ordinary-v3/Runner.app`。安装前先terminate本bundle，安装后及巡检结束均核对全部81项相对路径/类型/大小/内容SHA或符号链接目标；kernel为`97f7d08f4e42c7ae51c97c749f7154b427a4faf575098dca6f122b87de47ffc3`。simulator会规范化权限，原始mode清单单独保留；不将mode-inclusive manifest SHA误称完全相同。

对该普通App的XCUITest巡检1/1通过、exit0：目录、Slider、日期、Popup、数字输入各亮/暗共10图，范围触发器补2图，12张原始附件已逐张查看。Slider宿主设置10后明暗保留；日期内联草稿由3改4并确认，锚定日期浮层另由原生引擎用例覆盖；Popup实际打开并选择；数字输入从`1,234.50`切为`1.234,50`仍保留规范值`1234.50`，局部action计数和中文输入对保留。日期选中端点文字可读，当前402pt宽度下范围末日与chevron有可见间距，无重叠或截断。证据在`ordinary-visual/verified/`，`images-manifest.json`逐张绑定xcresult附件、设备、时间与SHA；普通App与integration的kernel、manifest各自保留。

普通巡检的两次失败没有删除：attempt1误点合并语义卡片而未打开Popup，失败诊断超时，实际exit−15；attempt2目录仍在减速，首次点Slider未打开，exit65。只修复仓库外临时XCTest的精确宿主控件定位与有界导航重找，SDK/示例/integration断言及147项源均未改，attempt3才exit0。更早iOS26.2的v2批次输入focus断言实际失败，当前合并版在iOS27同断言通过；不据此推断旧失败根因或回填其结果。冷启动未进入业务测试也不算通过。

源码、产物与分批证据见 [Flutter P1 验收记录](../../P1_VALIDATION.md)。交槽后只使用同packages专用QA222；结束已terminate Flutter并shutdown，保留Swift App及数据，未操作其他项目设备。实际Flutter3.47.7 / Dart3.13.5，声明下限Flutter3.41 / Dart3.11 / catalog iOS15未改变且未在下限运行；Android、实体机、完整真人IME、VoiceOver/TalkBack未验收。framework/native engine的编辑注入不是完整实体IME流程；本轮未重启theme专项或可选glass专项。
