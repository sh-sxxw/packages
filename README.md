# packages

[sh-sxxw/packages](https://github.com/sh-sxxw/packages) 为 Swift、Flutter 和 HarmonyOS 提供共享主题和通用控件。三端复用设计数据与行为契约，宿主提供业务状态、文案和服务。Swift 由 UIKit 实现控件，SwiftUI 封装同一实现。

现有产品包括 theme 与 elements P0/P1、TabBar 和玻璃主底栏。交易组件、Toast 和 route 保留在后续范围。

## Swift 主题接入

从 `v0.0.5` 起支持[主题继承](docs/app-theme.md#swift-主题继承)。App 持有一份 `SXXWUIKitTheme`，在每个 UIKit 窗口设置 `window.sxxwTheme = theme`，或在 SwiftUI 根视图使用 `SXXWThemeScope(theme: theme) { ... }`。支持主题的页面和 Elements 默认继承，局部覆盖才传 `theme:`。接入前核对消费工程的锁定版本，详见[变更记录](CHANGELOG.md)。

从 `v0.0.6` 起，iPhone 和 iPad 的[业务列表](swift/ELEMENTS.md#uikit-与-swiftui-业务列表)提供 UIKit 和 SwiftUI 两种入口。设置、选项和信息页共用分组布局与交互，沿用各 App 的主题。

## 使用与维护

| 目标 | 文档 |
| --- | --- |
| 新 App 接入、升级共享库、页面与控件联动换肤 | [App 主题架构与接入流程](docs/app-theme.md) · [联动验收](docs/app-theme.md#联动验收) |
| 确认范围、模块依赖与平台支持 | [需求](docs/requirements.md) · [架构](docs/architecture.md) · [兼容性](docs/compatibility.md) |
| 接入主题、修改覆盖和偏好 | [主题契约](docs/theme.md) · [主题接入](docs/theme-implementation.md) |
| 使用或开发通用控件 | [基础控件](docs/elements.md) · [P1 扩展](docs/elements-p1.md) · [控件接入](docs/elements-implementation.md) |
| 统一 iPhone、iPad 的设置、选项和信息列表 | [UIKit 和 SwiftUI 接入](swift/ELEMENTS.md#uikit-与-swiftui-业务列表) · [双宿主示例](swift/Examples/ElementsCatalog/README.md#业务列表) |
| 对齐视觉和交互 | [动效](docs/elements-motion.md) · [导航外观](docs/elements-navigation-alignment.md) · [Swift 与鸿蒙 P1 对照](docs/elements-p1-alignment.md) |
| 选择维护流程与验证命令 | [协作约定](AGENTS.md) · [本仓技能与任务规范](SKILLS_SPEC.md) |

## 包与设计数据

- [Swift SDK](swift/README.md)：仓根 [SPM 清单](Package.swift)声明三个 theme 产品、两个 elements 产品及对应测试。
- [Flutter SDK](flutter/packages/sxxw_theme/README.md)：`sxxw_theme`，ThemeExtension、Material 主题、作用域和可选存储。
- [Flutter elements](flutter/packages/sxxw_elements/README.md)：`sxxw_elements`，P0/P1 通用控件及组件级呈现。
- [Flutter 可选玻璃扩展](flutter/packages/sxxw_elements_glass/README.md)：复用 `ALiquidGlassTabBar` 配方，第三方 iOS plugin 的下限与 core 隔离。
- [HarmonyOS SDK](harmony/README.md)：theme 和 elements HAR、ArkUI 作用域和示例 HAP。
- [统一 token](design/tokens/theme.json)：66 个基础颜色、112 个组件颜色角色、27 个通用语义颜色、133 个标量；组件颜色角色只是主题数据，不代表对应控件已实现。

修改 token 时按[生成工具说明](tools/tokens/README.md)从同一份 JSON 生成并校验三端数据。平台生成表不单独编辑。

## 主题示例

| 平台 | 示例与启动说明 | 展示范围 |
| --- | --- | --- |
| Swift | [ThemeCatalog](swift/Examples/ThemeCatalog/README.md) | UIKit 直接接入、SwiftUI 封装、同源主题切换、颜色与排版、输入保留 |
| Flutter | [catalog](flutter/examples/catalog/README.md) | Android/iOS/Web 工程，原生控件、66 基础色、设计基础和 112 组件角色 |
| HarmonyOS | [catalog](harmony/examples/catalog/README.md) | 依赖 theme HAR 的 ArkUI HAP，模式、品牌覆盖、token 与原生控件展示 |

Swift example 在系统无法映射中文时启用自带的 Noto Sans SC 回退字体；Flutter example 由宿主显式注入相同字体。两端均附带 OFL 许可，SDK 默认字体策略保持不变，示例字体不进入 SDK 产品资源。

## 控件示例

三端参考 `a_elements` 的组件目录、分组预览卡片、说明区和状态对照；提供真实点击、编辑、受控更新、加载、确认与取消操作。

| 平台 | 示例与启动说明 | 入口 |
| --- | --- | --- |
| Swift | [ElementsCatalog](swift/Examples/ElementsCatalog/README.md) | 同一 App 分别进入 UIKit / SwiftUI，均消费相同 UIKit 控件，另含玻璃主底栏场景 |
| Flutter | [catalog](flutter/examples/catalog/README.md) | `flutter run -t lib/elements_main.dart` |
| HarmonyOS | [catalog](harmony/examples/catalog/README.md) | 原生 App 内的“Elements 通用控件”目录 |
| HarmonyOS 可选对照 | [原生玻璃预览](harmony/examples/native-glass-preview/README.md) | 独立 API 26 系统 Tabs 材质；默认 catalog/HAR 仍声明 API 12 |

三端示例涵盖 P0 控件、玻璃主底栏及 P1 扩展。Swift 将数字输入与输入对分成两页，另有受控月历，共 12 个 P1 页面。Flutter 与 HarmonyOS 各按 10 组展示。

## 规划与验证记录

- [route 方案](docs/route.md)记录导航结果、取消和生命周期。Swift 规划由 UIKit 执行，SwiftUI 通过同一容器接入。未定能力、分发方式和项目许可证见[兼容性与决策表](docs/compatibility.md)，参考素材与源码许可见[参考审计](docs/reference-audit.md)。
- [主题验证](docs/theme-validation.md)、[P0 验证](docs/elements-validation.md)和 [P1 验证](docs/elements-p1-validation.md)保存各批次的命令、测试结果与限制。按平台追溯 P1 可查 [Swift](swift/P1_VALIDATION.md)、[HarmonyOS](harmony/P1_VALIDATION.md) 和 [Flutter](flutter/P1_VALIDATION.md)。
- 改动后的检查按[验收矩阵](docs/acceptance.md)执行。声明版本、历史截图和历史通过记录各有适用范围。
