# packages

Swift、Flutter、HarmonyOS 统一组件库。目标仓库：[sh-sxxw/packages](https://github.com/sh-sxxw/packages)。

**当前提供 theme、elements P0 与 P1 通用控件。** 三端参考 a_packages 的样式和动画，复用同一 theme；Swift 由 UIKit 实现并提供 SwiftUI 封装。P0、TabBar/玻璃主底栏及十组[P1能力](docs/elements-p1.md)分别记录配方和适配差异，按SwiftUI、鸿蒙、Flutter顺序验证。实际结果与限制见[P1验证](docs/elements-p1-validation.md)及[P0验证](docs/elements-validation.md)；交易组件、Toast/a_toast 和 route 暂不做。既有theme见[接入](docs/theme-implementation.md)与[验收](docs/theme-validation.md)。

## 已确认范围

- 三端分别实现 `theme`、`elements`、`route`。
- Swift 组件统一用 UIKit 实现，SwiftUI 提供封装适配，减少重复维护；两种调用入口均需支持。
- elements 首期仅通用控件，交易组件后续考虑。
- theme 和 elements 的实现与样式参考 `a_packages`；route 的详细方案仍为建议基线。

## 阅读入口

| 文档 | 内容 |
| --- | --- |
| [需求](docs/requirements.md) | 已确认范围、建议基线、首期候选及待定决策 |
| [架构与目录](docs/architecture.md) | 模块依赖、UIKit 实现与 SwiftUI 封装、三端包结构与拟议目录 |
| [theme](docs/theme.md) | 设计 token、作用域、覆盖、偏好与更新契约 |
| [theme 实现与接入](docs/theme-implementation.md) | 当前 API、生成规则、覆盖与跨端边界 |
| [theme 验证记录](docs/theme-validation.md) | 实际执行结果、工具链和未验证范围 |
| [elements](docs/elements.md) | P0 通用控件范围、行为、状态、取消和无障碍 |
| [elements 接入](docs/elements-implementation.md) / [验证](docs/elements-validation.md) | 本轮控件契约、各端入口、实际执行结果与剩余限制 |
| [elements P1](docs/elements-p1.md) / [验证](docs/elements-p1-validation.md) | 选择、Slider、日期、Popover/Tooltip、进度/角标及输入扩展；最终与历史证据分层记录 |
| [Swift / 鸿蒙 P1 对比对齐](docs/elements-p1-alignment.md) | 同状态视觉配方、示例结构与新一轮实际验证；Flutter另行验收 |
| [elements 动画迁移](docs/elements-motion.md) | 用户追加的 P0 控件动效、三端适配与验证要求 |
| [标签栏与玻璃主底栏](docs/elements-navigation-alignment.md) | 本轮新增对齐范围、SwiftUI/鸿蒙优先顺序与 Flutter 可选玻璃扩展 |
| [route](docs/route.md) | 导航操作、结果、原生适配与生命周期 |
| [兼容性](docs/compatibility.md) | 支持矩阵、版本与分发决策的待定项 |
| [验收](docs/acceptance.md) | 文档、构建、行为、界面、集成及设备验证边界 |
| [参考审计](docs/reference-audit.md) | 参考快照、实际能力、差异、来源与许可状态 |
| [AGENTS](AGENTS.md) / [技能 SPEC](SKILLS_SPEC.md) | 后续协作约定及按任务选择的技能入口 |

## 模块关系

`elements → theme`；`route` 独立于两者。宿主组合模块，提供业务状态、文案、页面、认证与服务生命周期。统一的是设计和行为契约，各端 API 保持平台习惯。

SwiftUI 封装产品依赖对应 UIKit 产品；控件、主题解析与导航执行复用 UIKit 层。SwiftUI 接入仍需单独验证状态回写、布局、环境传递和生命周期；采用统一实现是维护策略，不代表已有性能提升结果。

当前 theme 采用 `SXXWTheme*` / `sxxw_theme` / `@sxxw/theme`，elements 采用 `SXXWElementsUIKit/SwiftUI` / `sxxw_elements` / `@sxxw/elements`；实际测试覆盖与后续产品范围见 [兼容性与决策表](docs/compatibility.md)。分发方式与项目许可证尚未确定，参考代码与资源的权利状态见 [来源记录](docs/reference-audit.md)。

## 包与设计数据

- [Swift SDK](swift/README.md)：仓根 SPM，ThemeCore、ThemeUIKit、ThemeSwiftUI；本轮新增 ElementsUIKit 与 ElementsSwiftUI。
- [Flutter SDK](flutter/packages/sxxw_theme/README.md)：`sxxw_theme`，ThemeExtension、Material 主题、作用域和可选存储。
- [Flutter elements](flutter/packages/sxxw_elements/README.md)：`sxxw_elements`，P0/P1 通用控件及组件级呈现。
- [Flutter 可选玻璃扩展](flutter/packages/sxxw_elements_glass/README.md)：复用 `ALiquidGlassTabBar` 配方，第三方 iOS plugin 的下限与 core 隔离。
- [HarmonyOS SDK](harmony/README.md)：theme HAR、ArkUI 作用域和示例 HAP；构建支持状态按验证记录列出。
- [统一 token](design/tokens/theme.json)：66 个基础颜色、112 个组件颜色角色、27 个通用语义颜色、133 个标量；组件颜色角色只是主题数据，不代表对应控件已实现。

修改统一 token 后，运行：

```sh
python3 tools/tokens/generate.py
python3 tools/tokens/generate.py --check
```

三端生成数据禁止分别手工修改。参考对齐与生成说明见 [token 工具](tools/tokens/README.md)。

## theme examples

| 平台 | 示例与启动说明 | 展示范围 |
| --- | --- | --- |
| Swift | [ThemeCatalog](swift/Examples/ThemeCatalog/README.md) | UIKit 直接接入、SwiftUI 封装、同源主题切换、颜色与排版、输入保留 |
| Flutter | [catalog](flutter/examples/catalog/README.md) | Android/iOS/Web 工程，原生控件、66 基础色、设计基础和 112 组件角色 |
| HarmonyOS | [catalog](harmony/examples/catalog/README.md) | 依赖 theme HAR 的 ArkUI HAP，模式、品牌覆盖、token 与原生控件展示 |

主题示例及其工程、测试随仓库提供；本轮另增加 elements 的可操作目录，消费同一 theme。实际构建与设备覆盖见 [验证记录](docs/theme-validation.md)。

Swift example 在系统无法映射中文时启用自带的 Noto Sans SC 回退字体；Flutter example 由宿主显式注入相同字体。两端均附带 OFL 许可，SDK 默认字体策略保持不变，示例字体不进入 SDK 产品资源。

## elements examples

三端参考 `a_elements` 的组件目录、分组预览卡片、说明区和状态对照；提供真实点击、编辑、受控更新、加载、确认与取消操作。

| 平台 | 示例与启动说明 | 入口 |
| --- | --- | --- |
| Swift | [ElementsCatalog](swift/Examples/ElementsCatalog/README.md) | 同一 App 分别进入 UIKit / SwiftUI，均消费相同 UIKit 控件，另含玻璃主底栏场景 |
| Flutter | [catalog](flutter/examples/catalog/README.md) | `flutter run -t lib/elements_main.dart` |
| HarmonyOS | [catalog](harmony/examples/catalog/README.md) | 原生 App 内的“Elements 通用控件”目录 |
| HarmonyOS 可选对照 | [原生玻璃预览](harmony/examples/native-glass-preview/README.md) | 独立 API 26 系统 Tabs 材质；默认 catalog/HAR 仍声明 API 12 |

每端包含原P0的20组能力、玻璃主底栏及P1十组通用能力。Swift将数字输入与输入对分为独立页，共11个P1页；Flutter/鸿蒙以10组展示。接入见[平台入口](docs/elements-implementation.md)，实际构建、行为与原生覆盖分别见[P0](docs/elements-validation.md)、[P1验证](docs/elements-p1-validation.md)。
