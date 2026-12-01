# packages

Swift、Flutter、HarmonyOS 统一组件库。目标仓库：[sh-sxxw/packages](https://github.com/sh-sxxw/packages)。

**当前仅实现 theme。** 三端消费同一份设计 token，Swift 由 UIKit 实现并提供 SwiftUI 封装。elements、route 尚未实现；架构中的这些产品和目录仍是后续方案。实现和验证范围见 [theme 接入](docs/theme-implementation.md) 与 [本次验证](docs/theme-validation.md)。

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
| [elements](docs/elements.md) | 通用控件清单、行为、状态、取消和无障碍 |
| [route](docs/route.md) | 导航操作、结果、原生适配与生命周期 |
| [兼容性](docs/compatibility.md) | 支持矩阵、版本与分发决策的待定项 |
| [验收](docs/acceptance.md) | 文档、构建、行为、界面、集成及设备验证边界 |
| [参考审计](docs/reference-audit.md) | 参考快照、实际能力、差异、来源与许可状态 |
| [AGENTS](AGENTS.md) / [技能 SPEC](SKILLS_SPEC.md) | 后续协作约定及按任务选择的技能入口 |

## 模块关系

`elements → theme`；`route` 独立于两者。宿主组合模块，提供业务状态、文案、页面、认证与服务生命周期。统一的是设计和行为契约，各端 API 保持平台习惯。

SwiftUI 封装产品依赖对应 UIKit 产品；控件、主题解析与导航执行复用 UIKit 层。SwiftUI 接入仍需单独验证状态回写、布局、环境传递和生命周期；采用统一实现是维护策略，不代表已有性能提升结果。

当前 theme 已采用 `SXXWTheme*` / `sxxw_theme` / `@sxxw/theme` 名称和声明版本；实际测试覆盖与其余产品的待定范围见 [兼容性与决策表](docs/compatibility.md)。分发方式与项目许可证尚未确定，参考代码与资源的权利状态见 [来源记录](docs/reference-audit.md)。

## theme 包与设计数据

- [Swift SDK](swift/README.md)：仓根 SPM，当前只有 ThemeCore、ThemeUIKit、ThemeSwiftUI 三个 product。
- [Flutter SDK](flutter/packages/sxxw_theme/README.md)：`sxxw_theme`，ThemeExtension、Material 主题、作用域和可选存储。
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

示例及其工程、测试随仓库提供，只消费当前 theme。实际构建与设备覆盖见 [验证记录](docs/theme-validation.md)。

Swift example 在系统无法映射中文时启用自带的 Noto Sans SC 回退字体；Flutter example 由宿主显式注入相同字体。两端均附带 OFL 许可，SDK 默认字体策略保持不变，示例字体不进入 SDK 产品资源。
