# theme 验证记录

日期：2026-12-01。本文保留已结束的 theme 验收记录，范围为三端 theme、共享 token、示例和接入文档；该次交付时 elements/route 尚未实现。后续 elements P0 的结果单独见 [elements 验证](elements-validation.md)，不以本页旧结果替代。包发布与应用上传不在该次范围，提交及推送状态以 Git 历史与远端为准。

## 工具链与范围

- Swift：Xcode 27.1（27A9275）、Swift 6.4；SDK 声明 tools 5.9 / Swift 5 mode / iOS 13，catalog 为 iOS 15。实际专用模拟器为 **iOS 26.2 (23C52)**，不是 iOS 27。
- Flutter：3.47.7 stable、Dart 3.13.5；包下限 Flutter 3.41 / Dart 3.11。本轮在专用 iPhone 17 Pro / iOS 26.2 模拟器运行；最低工具链、Android 和实机尚未覆盖。
- HarmonyOS：工程 compatible/target 保持 5.0.0(12)。本轮找到 `~/.harmony` 中已有的独立 CLI 26.0.0.865、SDK API 26、HDC 和模拟器 26.0.0.402，完成原生构建及运行；API 12 最低版本运行尚未覆盖。早期“缺工具”仅反映默认目录/PATH 的预检结果，不再作为当前状态。
- 早期构建曾遇磁盘空间不足（errno 28）；空间恢复后完成下列最终复验。该基础设施失败没有作为行为断言失败证据，也未修改断言或降低门槛。

## 共享数据核对

| 检查 | 状态 | 证据与范围 |
| --- | --- | --- |
| canonical 结构、来源解析与三端生成 | 通过 | `generate.py --check --reference …/a_theme`：66 基础色、112 角色映射一致，三个生成文件无漂移 |
| 独立参考公共 API | 通过 | `audit_reference.py` 只读依赖参考源码，实际导出并核对两模式共 410 组 RGBA、266 个标量值、全部 CSS 名；包括 27 通用语义色 |
| 数据版本 | 已记录 | canonical SHA256：`431f43bffd19ac7479affb2ab1025f9e63d0c68b69b21cab4c6c39a4ca7eef0d`；参考快照：`3c256f1dc2d470e3b9d7fe788f2d295528708e25` |

## Swift 检查

| 检查 | 状态 | 证据与范围 |
| --- | --- | --- |
| 三个 SDK product 与 Core/UIKit 测试 | 通过 | iOS 26.2 Simulator，27 tests / 0 failures（13 Core、14 UIKit）；包含静态自定义字体及文字缩放边界回归 |
| catalog 字体与恢复测试 | 通过 | 2 tests / 0 failures；完整中文映射、实际 `wght` 400/500、650→700、Dynamic Type、旧偏好恢复与 reset |
| 原生 catalog UI 测试 | 通过 | 2 tests / 0 failures；覆盖 UIKit/SwiftUI 封装的切换与输入保留，并留截图附件 |
| iOS 13 声明可用性 | 编译检查通过，运行未验证 | 三模块显式以 `arm64-apple-ios13.0-simulator`、Swift language 5 emit-module；未运行 iOS 13/15 设备或 Swift 5.9 编译器 |
| 外观截图 | 通过：本次示例所查范围 | UIKit 亮/暗与 SwiftUI 封装、导航/返回、输入提示、分段和按钮均显示正常中文；系统缺字时使用示例宿主的字体回退，未宣称系统字体环境已经恢复 |

此前中文方框同样出现在该模拟器的系统 Settings。这里更正最初诊断：`PingFangUI.ttc` 使用新 HVF 格式，约 61 MB，不能依据一次 CoreText 返回的 7 glyph 判定原文件是占位字体。实际证据是该环境的系统字体匹配返回 LastResort 或无法映射中文，截图显示方框。

本次按 [Apple 工程师说明](https://developer.apple.com/forums/thread/758189)，在专用模拟器通过公开 `CTFontDescriptorMatchFontDescriptorsWithProgressHandler` 请求 Regular/Medium；两次请求只有 didMatch/didFinish，没有触发下载。增加中文语言并重启后，真实示例截图仍复现方框。没有修改 runtime 字体文件或把文案改成英文。

Swift example 已配置带 OFL 许可的完整中文字体 fallback，仅当系统无法映射示例中文时注入。SDK 默认系统字体不变；显式自定义可变字体的 `wght` 映射由 UIKit 统一处理，按现有最近百档规则设置、保留其他轴后仅进行一次 Dynamic Type 缩放。修复前两种文字角色都停在字体默认 Thin 100，实际 trait=-0.6；修复后真实 App 与回归测试都得到正文 400、标题 500，650→700 同样通过。没有把字体可构造或 PostScript 名称当作正确字重证据。

修复后的实际运行图已逐项查看；相同 Apple Vision 工具从修复前图片的 0 个中文字符识别到空输入页的 69 个，包含“标准主题”“清晰，一以贯之。”“恢复默认”和完整输入提示。最终 UIKit 亮色及 SwiftUI 暗色图也各识别出 55 个中文，包含原生“返回”和“SwiftUI 封装”。OCR 使用实际 PNG 像素、关闭语言纠正，不读取辅助功能树；证据为 `/tmp/sxxw-theme-font-ocr-before.json`、`sxxw-theme-font-ocr-first-after.json`、`sxxw-theme-font-ocr-uikit-light-final.json` 和 `sxxw-theme-font-ocr-swiftui-final.json`，均在 `/tmp/`。

此前独立复核发现通用 `scalar("typography.…")` 没有继承字体基础覆盖，而字体便捷 API 已继承。新增三项回归先复现 16 个断言失败，再将字号、字重和行高统一到同一解析路径；该次 scalar 修复时 26 项通过。失败证据为 `/tmp/sxxw-theme-sdk-scalar-red.log`。

本次本机证据（临时路径，非仓库依赖）：

- `/tmp/sxxw-theme-sdk-variable-font-final-test.log`；结果包 `Test-SXXWTheme-Package-2026.12.01_18-13-29-+0800.xcresult`。
- `/tmp/sxxw-theme-chinese-font-final-test.log`；结果包 `Test-ThemeCatalog-2026.12.01_18-14-47-+0800.xcresult`。
- 结果包位于 `/tmp/sxxw-theme-sdk-build/Logs/Test/`；iOS 13 编译日志为 `/tmp/sxxw-theme-sdk-ios13-typecheck.log`。
- 最终中文截图位于 `/tmp/sxxw-theme-chinese-final-screenshots/`；原系统对照图及诊断为 `/tmp/sxxw-theme-system-font-diagnostic.png`、`sxxw-theme-font-diagnostic-test.log`。公开下载尝试在 `/tmp/sxxw-font-asset-probe/`，字重修复前证据为 `/tmp/sxxw-theme-chinese-font-weight-baseline.log`。临时探针未入库。

## Flutter 检查

| 检查 | 状态 | 证据与范围 |
| --- | --- | --- |
| 包静态分析、行为与 widget 测试 | 通过 | `flutter analyze` 无问题，15/15 tests；覆盖 token、覆盖继承、存储恢复、通知重入 FIFO、系统模式、输入/选择/焦点、RTL 和大字 |
| catalog 分析与 widget 测试 | 通过 | `flutter analyze`、1/1 test；补齐 Material/Cupertino 图标字体配置后复验 |
| Web release | 通过 | `flutter build web --release`；实际加载生成产物，字体成功加载 |
| 浏览器布局与交互 | 通过：本次所查范围 | 四页（原生控件/基础色/设计基础/组件角色）、明暗和品牌覆盖、当前输入保留、默认及 360 宽窄屏、原生对话框继承及关闭；console error/warn 为空 |
| iOS 模拟器构建与运行 | 通过 | 生成、安装并运行普通入口 Runner.app，应用下限保持 iOS 15；实际设备为 iOS 26.2 |
| iOS 原生集成测试 | 通过 | 2 项行为/像素测试；light/dark/system 的主题值、中文内容、选区 2…6、焦点及 controller 身份保留，实际背景为 `#F4F5F8` / `#08080B`；普通/中等字重像素分别匹配显式 400/500 且彼此不同 |
| iOS 系统键盘与系统外观 | 通过：所查通道 | 独立 XCUITest 1/1；通过 iOS `typeText` 输入“中文主题保留123”，三种模式保留输入和键盘；真实系统 dark→light 后 system 模式跟随且输入保留，截图背景采样一致 |
| Android 构建 | 未运行：工具链缺项 | 工程需 SDK 36、NDK 28.2.13676358、Gradle 9.3.1/AGP 9.1；本机版本不匹配且缓存不全，本次未补装或改版本 |
| 实机与拼音候选组合 | 未运行 | iOS `typeText` 不等于真人拼音组合输入；Android、实机和其他输入法未验收 |

两条存储竞态额外在隔离副本还原旧缺陷后分别复现失败：通知重入导致保存顺序倒置，恢复未等待已接受写入。相同断言在最终实现定向 2/2 通过；旧副本删除，证据为 `/tmp/sxxw-theme-flutter-regression-red.log`。

原生初始截图中中文无法正常显示；示例现由宿主显式注入与 Swift example 同源的完整 Noto Sans SC/OFL 字体，SDK 默认字体不变。最终 App 暗色截图已视觉检查，OCR 从修复前的 0 个中文字符识别到 99 个，含完整输入文字。字体字重由实际栅格像素验证，没有仅依据 family 名称判断。该 iOS runtime 的系统键盘中文工具栏仍有方框，示例字体无法修复系统键盘；因此不将这次结果表述为系统字体环境或所有中文输入法已修复。

本轮原生证据（均为临时路径）：

- `/tmp/sxxw-flutter-native-integration-final/native-report.json` 与 `/tmp/sxxw-flutter-native-integration-final.log`。日志 `+3` 包含 tearDown；实际业务测试为 2 项，文本通过 framework editing value 注入。
- `/tmp/sxxw-flutter-native-input-current/summary.json`、`xcodebuild.log`、`NativeInput.xcresult`；此独立测试使用 iOS 键盘通道，没有 framework 文本注入。
- `/tmp/sxxw-flutter-native-input-current/native-preview-light.png`、`native-preview-dark.png` 与原生键盘截图附件；OCR 为同目录 `root-native-dark-ocr.json`。
- 被忽略的 App 构建产物：`flutter/examples/catalog/build/ios/iphonesimulator/Runner.app`。旧的仅编译/Android 预检记录 `/tmp/sxxw-theme-flutter-native-validation.json` 保留为历史，不替代本轮运行证据。

复现命令、原生测试工程和截图导出方式见 [Flutter catalog](../flutter/examples/catalog/README.md)。

## HarmonyOS 检查

| 检查 | 状态 | 证据与范围 |
| --- | --- | --- |
| 纯逻辑测试 | 通过 | `node tests/run-core-tests.mjs`：16/16，直接转译纯 `.ets` 逻辑；涵盖颜色、数值、不可变覆盖、模式、存储竞态和释放；不等于 ArkTS 编译 |
| 工程配置与 HAR | 通过 | JSON/JSON5 可解析；`build-native.mjs har` 以实际 Hvigor/ArkTS 编译并生成 HAR，不再仅做预检 |
| catalog HAP 构建、安装与运行 | 通过 | `build-native.mjs catalog` 生成 HAP，经 HDC 安装并启动 `site.sxxw.themecatalog`；使用专用 `SxxwThemeQA20261201` 模拟器 |
| 原生中文、三模式和输入保留 | 通过 | HDC/uitest 实际输入“中文主题保留123”；light/dark/system 保留文本、焦点、输入节点身份及开关状态；原生截图背景/文字 RGB 符合同源 token，中文由截图/OCR 核对 |
| 真实系统外观变化 | 通过 | 在系统 Settings 中切换暗色/亮色，回到 system 模式 App 后外观跟随，中文内容、焦点和输入节点身份保留；实际截图与像素核对通过 |
| Hypium LocalTest / Instrument Test | 未运行 | 更新了设备测试源码，但本轮原生交互由 HDC/uitest、布局树和截图执行；不把这些结果等同于 Hypium 运行通过 |
| 最低版本、实机、读屏与完整字号矩阵 | 未运行 | 本轮运行目标为 API 26 模拟器，不能据此声称 API 12 或所有设备通过 |

真实 ArkTS 编译先暴露抛错类型约束、`enabled` 状态名与原生属性冲突、`@Entry` 根容器要求；修复后完成 HAR/HAP 构建。安装运行又发现两个 builder 问题：直接传父级方法导致嵌套 controller 的 `this` 丢失并崩溃；按值传 theme 令 UI 停留在初始外观。现通过导出的 `SxxwThemeContent` 单对象响应上下文和词法闭包原样转发修复，保持同一输入节点，没有通过重建页面保留假象。接入方式与公开 API 变更已同步 [HarmonyOS 说明](../harmony/README.md) 和 [CHANGELOG](../harmony/packages/theme/CHANGELOG.md)。

构建仍提示未配置 signingConfig；本轮在接受 unsigned HAP 的模拟器中安装运行，没有进行真机签名或分发验证。

本轮原生证据均在 `/tmp/sxxw-harmony-native-qa-20261201/`：`har-build-final.log`、`hap-build-root-final.log`、`device-versions.json`、`native-mode-results.json`、`system-os-mode-results.json`、`native-pixel-results.json` 和 `native-{light,dark,system}.png`。五个状态的像素核对为亮色页面 `(244,245,248)` / 主文字 `(22,24,30)`、暗色页面 `(8,8,11)` / 主文字 `(236,236,243)`；不是只依赖辅助功能文本判定颜色或字形。真实系统暗色的无键盘图 `preview-dark.png` 已独立查看，OCR 识别 77 个中文，含五个按钮及完整输入；亮色为 `preview-light.png`。

干净预览在主动隐藏键盘后采集，不能用它证明焦点保持。另在不收键盘的 Settings dark→light 流程复测，`system-os-focus-results.json` 两步均为 `focused=true`、同一输入节点 `52:23`，相应证据为 `system-os-focus-ledger.json` 和 `native-system-os-{dark,light}-focused.png`。最终模拟器停在 system/light，主动收键盘后的展示图为 `preview-light-final.png`。复现构建、安装和交互步骤见 [catalog](../harmony/examples/catalog/README.md)。

## 可复现入口

仓库根：

```sh
python3 tools/tokens/generate.py --check
python3 tools/tokens/audit_reference.py --reference /path/to/a_packages/a_theme --flutter /absolute/path/to/flutter --offline
xcodebuild -scheme SXXWTheme-Package -destination 'platform=iOS Simulator,id=<device-id>' -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test
```

Swift catalog 另执行其 Xcode scheme 的 UI 测试；Flutter 包及 catalog 分别运行 analyze/test，catalog 另运行 Web release 构建。完整命令见 [Swift](../swift/README.md)、[Flutter](../flutter/packages/sxxw_theme/README.md) 和 [HarmonyOS](../harmony/README.md)。参考审计需要外部源码，运行包本身没有该依赖。

生成检查、编译、行为测试、截图与设备验收分别记录。本轮补齐 Flutter iOS 与鸿蒙模拟器的原生运行；最低版本运行、Android、实机、其他语言/字体/输入法环境、读屏和完整字号矩阵仍未覆盖，不宣称所有平台和设备已完成验收。
