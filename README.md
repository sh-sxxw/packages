# packages

Swift、Flutter、HarmonyOS 统一组件库的需求与架构文档。目标仓库：[sh-sxxw/packages](https://github.com/sh-sxxw/packages)。

**当前阶段：仅文档。** 尚未实现组件、创建包清单或运行示例；文中的 `Package.swift`、平台目录、产品和测试目录均为拟议结构，不代表已有可安装包。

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
| [elements](docs/elements.md) | 通用控件清单、行为、状态、取消和无障碍 |
| [route](docs/route.md) | 导航操作、结果、原生适配与生命周期 |
| [兼容性](docs/compatibility.md) | 支持矩阵、版本与分发决策的待定项 |
| [验收](docs/acceptance.md) | 文档、构建、行为、界面、集成及设备验证边界 |
| [参考审计](docs/reference-audit.md) | 参考快照、实际能力、差异、来源与许可状态 |
| [AGENTS](AGENTS.md) / [技能 SPEC](SKILLS_SPEC.md) | 后续协作约定及按任务选择的技能入口 |

## 模块关系

`elements → theme`；`route` 独立于两者。宿主组合模块，提供业务状态、文案、页面、认证与服务生命周期。统一的是设计和行为契约，各端 API 保持平台习惯。

SwiftUI 封装产品依赖对应 UIKit 产品；控件、主题解析与导航执行复用 UIKit 层。SwiftUI 接入仍需单独验证状态回写、布局、环境传递和生命周期；采用统一实现是维护策略，不代表已有性能提升结果。

包名前缀 `SXXW` / `sxxw_`、最低工具链、目标系统和分发方式仍待定，详见 [兼容性与决策表](docs/compatibility.md)。本仓尚未指定项目许可证；参考代码与资源的权利状态见 [来源记录](docs/reference-audit.md)。
