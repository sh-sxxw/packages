# theme 验证记录

日期：2026-12-01。范围为三端 theme、共享 token、示例和接入文档，包含 Swift/UIKit 与 SwiftUI、Flutter、HarmonyOS 的 example 工程及启动说明。elements/route 未实现；包发布与应用上传不在本次交付范围。提交及推送状态以 Git 历史与远端为准。

## 工具链与范围

- Swift：Xcode 27.1（27A9275）、Swift 6.4；SDK 声明 tools 5.9 / Swift 5 mode / iOS 13，catalog 为 iOS 15。实际专用模拟器为 **iOS 26.2 (23C52)**，不是 iOS 27。
- Flutter：3.47.7 stable、Dart 3.13.5；包下限 Flutter 3.41 / Dart 3.11。最低工具链与 Android/iOS 原生设备尚未覆盖。
- HarmonyOS：工程声明 API 12。本机缺 DevEco SDK、OHPM、Hvigor 与 HDC，未执行 ArkTS 原生编译或设备运行。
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
| 三个 SDK product 与 Core/UIKit 测试 | 通过 | iOS 26.2 Simulator，26 tests / 0 failures（13 Core、13 UIKit）；最终版本无临时诊断测试 |
| 原生 catalog UI 测试 | 通过 | 2 tests / 0 failures；覆盖 UIKit/SwiftUI 封装的切换与输入保留，并留截图附件 |
| iOS 13 声明可用性 | 编译检查通过，运行未验证 | 三模块显式以 `arm64-apple-ios13.0-simulator`、Swift language 5 emit-module；未运行 iOS 13/15 设备或 Swift 5.9 编译器 |
| 外观截图 | 部分通过 | 检查亮色、暗色及 SwiftUI 包装；修复 scene window 暗色状态栏和 SwiftUI 安全区外观。中文视觉未通过，原因见下 |

中文方框同样出现在该模拟器的系统 Settings。诊断显示 `PingFangSC-Regular` 指向 runtime 占位字体，glyphCount=7；系统中文 fallback 缺实际字形。没有改成英文、下载字体或修改系统文件掩盖问题。布局、外观及输入检查不代表中文视觉验收通过；需在字体完整的模拟器或真机补验。

独立复核发现通用 `scalar("typography.…")` 没有继承字体基础覆盖，而字体便捷 API 已继承。新增三项回归先复现 16 个断言失败，再将字号、字重和行高统一到同一解析路径；最终 26 项通过。失败证据为 `/tmp/sxxw-theme-sdk-scalar-red.log`。

本次本机证据（临时路径，非仓库依赖）：

- `/tmp/sxxw-theme-sdk-scalar-final-test.log`；结果包 `Test-SXXWTheme-Package-2026.12.01_17-41-47-+0800.xcresult`。
- `/tmp/sxxw-theme-catalog-scalar-final-test.log`；结果包 `Test-ThemeCatalog-2026.12.01_17-42-05-+0800.xcresult`。
- 结果包位于 `/tmp/sxxw-theme-sdk-build/Logs/Test/`；iOS 13 编译日志为 `/tmp/sxxw-theme-sdk-ios13-typecheck.log`。
- 最终截图位于 `/tmp/sxxw-theme-screenshots-scalar-final/`；系统对照图为 `/tmp/sxxw-theme-system-font-diagnostic.png`，字体诊断为 `/tmp/sxxw-theme-font-diagnostic-test.log`。临时探针未入库。

## Flutter 检查

| 检查 | 状态 | 证据与范围 |
| --- | --- | --- |
| 包静态分析、行为与 widget 测试 | 通过 | `flutter analyze` 无问题，15/15 tests；覆盖 token、覆盖继承、存储恢复、通知重入 FIFO、系统模式、输入/选择/焦点、RTL 和大字 |
| catalog 分析与 widget 测试 | 通过 | `flutter analyze`、1/1 test；补齐 Material/Cupertino 图标字体配置后复验 |
| Web release | 通过 | `flutter build web --release`；实际加载生成产物，字体成功加载 |
| 浏览器布局与交互 | 通过：本次所查范围 | 四页（原生控件/基础色/设计基础/组件角色）、明暗和品牌覆盖、当前输入保留、默认及 360 宽窄屏、原生对话框继承及关闭；console error/warn 为空 |
| iOS 模拟器构建 | 通过：仅编译 | `flutter build ios --simulator --no-codesign --no-pub`，生成 Runner.app；应用下限保持 iOS 15，未安装或运行 |
| Android 构建 | 未运行：工具链缺项 | 工程需 SDK 36、NDK 28.2.13676358、Gradle 9.3.1/AGP 9.1；本机版本不匹配且缓存不全，本次未补装或改版本 |
| 原生设备交互 | 未运行 | Flutter 原生安装、系统输入法及真机验证尚未覆盖；编译或 Web 结果不替代这些检查 |

两条存储竞态额外在隔离副本还原旧缺陷后分别复现失败：通知重入导致保存顺序倒置，恢复未等待已接受写入。相同断言在最终实现定向 2/2 通过；旧副本删除，证据为 `/tmp/sxxw-theme-flutter-regression-red.log`。

iOS 构建、Android 工具链预检和临时 HTTP 服务关闭结果保存在 `/tmp/sxxw-theme-flutter-native-validation.json`；构建产物位于被忽略的 `flutter/examples/catalog/build/ios/iphonesimulator/Runner.app`。

## HarmonyOS 检查

| 检查 | 状态 | 证据与范围 |
| --- | --- | --- |
| 纯逻辑测试 | 通过 | `node tests/run-core-tests.mjs`：16/16，直接转译纯 `.ets` 逻辑；涵盖颜色、数值、不可变覆盖、模式、存储竞态和释放；不等于 ArkTS 编译 |
| 工程配置 | 通过：语法检查 | 18 个 JSON/JSON5 配置可解析；未证明 SDK 构建兼容 |
| HAR、catalog HAP、LocalTest | 受阻，原生编译未运行 | `build-native.mjs har/catalog/local-test` 均 exit 2，明确报告缺 SDK、Hvigor、OHPM；未将预检成功伪装成构建通过 |
| Hypium、安装与设备交互 | 未运行 | 缺原生工具和 HDC；WithTheme、系统主题通知及 fp/vp 实际布局仍需原生环境验收 |

## 可复现入口

仓库根：

```sh
python3 tools/tokens/generate.py --check
python3 tools/tokens/audit_reference.py --reference /path/to/a_packages/a_theme --flutter /absolute/path/to/flutter --offline
xcodebuild -scheme SXXWTheme-Package -destination 'platform=iOS Simulator,id=<device-id>' -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test
```

Swift catalog 另执行其 Xcode scheme 的 UI 测试；Flutter 包及 catalog 分别运行 analyze/test，catalog 另运行 Web release 构建。完整命令见 [Swift](../swift/README.md)、[Flutter](../flutter/packages/sxxw_theme/README.md) 和 [HarmonyOS](../harmony/README.md)。参考审计需要外部源码，运行包本身没有该依赖。

生成检查、编译、行为测试、截图与设备验收分别记录。剩余工作是上述明确未覆盖的最低版本、中文字体完整环境、Flutter 原生平台及鸿蒙原生编译和运行，不宣称三端设备验收全部完成。
