# packages 技能接入 SPEC

技能索引核实日期：2026-12-01；阶段更新：2026-12-03。P0、导航外观与[P1通用控件](docs/elements-p1.md)已有实现，复用现有theme，按SwiftUI封装、鸿蒙UI、Flutter顺序验证。P1最终源与历史分批证据见[验证记录](docs/elements-p1-validation.md)。交易组件、Toast/a_toast和route暂不实现。读取本文件本身不启动设备或发布任务。

## 使用方式

根据[项目指引](AGENTS.md)和实际任务，从当前可用技能中按名称选择。缺少可选技能时依项目规范、工具链和测试继续，无需安装替代品。

技能用于实现参考，需求、实际源码、依赖、SDK 与业务契约决定兼容性；技能中的新 API、框架或版本不是升级要求。当前没有本库专属 `.agents/skills`，不建立指向其他项目正文的运行依赖。

Swift 已确认采用 UIKit 单一实现、SwiftUI 封装适配。涉及 Swift 控件和封装时优先使用 UIKit/桥接技能；SwiftUI 技能仅补充接入、状态、环境和宿主生命周期。技能中原生 SwiftUI 实现的偏好不能覆盖用户这一选择，不为同一控件再维护第二份样式、交互或布局。

## 按任务选择

| 任务 | 可选技能 | 使用边界 |
| --- | --- | --- |
| Swift 控件的 UIKit 实现、布局及 SwiftUI 封装 | `axiom-uikit` | Swift UI 主技能；按需读 skills/uikit-bridging.md，明确单一 UIKit 实现、Coordinator、尺寸、更新与清理；不能代替三端路由契约 |
| SwiftUI 封装 API、Binding、环境与宿主适配 | `swiftui-expert-skill` | 补充 SwiftUI 接入，复用 UIKit 实现与导航执行，不新建原生控件或平行导航栈；核对最低系统，不强制最新状态 API |
| Swift 任务、actor、Sendable 与取消问题 | `swift-concurrency` | 实际修改并发逻辑时使用，不因技能批量迁移语言版本 |
| Swift 行为测试 | `swift-testing-expert` | 沿用适合的测试基础设施，不整批迁移 XCTest/UI 测试 |
| Flutter 组件测试 | `flutter-add-widget-test` | 验证渲染、事件与状态，不代替原生平台集成验收 |
| Flutter 约束、溢出等布局故障 | `flutter-fix-layout-issues` | 发生对应问题时使用，不作为通用架构技能 |
| ArkUI API、主题、导航、HAR 与 DevEco 查询 | `harmony-next` | 主用鸿蒙技能；离线资料须与目标 SDK 声明及官方文档核对 |
| ArkTS 语法、类型限制和编译诊断 | `arkts-syntax-assistant` | 补充语言约束；示例 assembleApp 不能充当 HAR 验证 |
| 鸿蒙运行中示例的视觉交互验收 | `harmonyos-device-automation` | 实现后且设备、HDC、视觉模型可用时，按当前任务验收范围使用；读取技能本身不启动设备 |
| 主题、控件交互、响应式与无障碍 | `ui-ux-pro-max` | 辅助检查本库既定设计，不重新生成另一套视觉方向；网页规则不直接套到原生 UI |
| 新技能查询与核实 | `find-skills` | 核对真实正文、来源与适配范围，不仅依据索引或热度推荐 |
| 需要跨轮交接的长期任务 | `planning-with-files` | 需要落盘时复用本仓对应的 `.planning/` 记录，只读取本任务资料 |

## Flutter 封装与路由的已知缺口

- 表中两项 Flutter 技能分别负责组件测试和布局排错，不覆盖完整的包设计、token 或三端路由架构。这些以本库规范及 [Flutter 包开发文档](https://docs.flutter.dev/packages-and-plugins/developing-packages)、[主题扩展](https://api.flutter.dev/flutter/material/ThemeExtension-class.html)、[导航文档](https://docs.flutter.dev/ui/navigation) 为依据。
- 参考库的 `flutter-package-dev` 已在调研中读取，位于参考仓 `.agents/skills/flutter-package-dev/SKILL.md`；它只提供包维护约束的参考，不成为本库依赖，不复制其私有发布规则、业务要求或正文。
- Flutter 官方 [flutter-setup-declarative-routing](https://github.com/flutter/agent-plugins/blob/main/skills/flutter-setup-declarative-routing/SKILL.md) 正文已核实，当前未安装；仅在确定使用 go_router 后考虑。不因该技能强制选择引擎或创建应用。
- 搜索索引中的 `flutter-theming-apps`、`flutter-implementing-navigation-and-routing` 同名上游正文在核实时返回 404，未纳入已安装/可用技能清单。

## 来源和时效

SwiftUI 与 Swift Testing 技能来源分别核实为 [AvdLee/SwiftUI-Agent-Skill](https://github.com/AvdLee/SwiftUI-Agent-Skill)、[AvdLee/Swift-Testing-Agent-Skill](https://github.com/AvdLee/Swift-Testing-Agent-Skill)；UIKit 来源为 [CharlesWiltgen/Axiom](https://github.com/CharlesWiltgen/Axiom)，本地存在适配。鸿蒙技能来源为社区仓库 [linhay/harmony-next.skills](https://github.com/linhay/harmony-next.skills)、[SummerKaze/skill-arkts-syntax-assistant](https://github.com/SummerKaze/skill-arkts-syntax-assistant)，不是华为官方技能。

Swift 技能可能包含较新 SDK/API 内容，鸿蒙离线资料是版本快照；不把可读性、上游可访问性或安装热度当作目标工程可用性证明。实际实现前按 [兼容性要求](docs/compatibility.md) 核对。
