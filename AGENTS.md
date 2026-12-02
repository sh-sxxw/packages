# packages 协作入口

本仓库是 Swift、Flutter、HarmonyOS 的统一组件库，目标仓库为 `sh-sxxw/packages`。默认使用中文。

## 当前阶段与阅读顺序

当前提供 theme 与 elements P0 通用控件，已迁移对应动画，并按用户新增要求对齐 TabBar 标签与 ALiquidGlassTabBar 主底栏，范围见 [导航外观对齐](docs/elements-navigation-alignment.md)。本轮按 SwiftUI 封装、鸿蒙 UI、Flutter 顺序定向验收；Flutter 按明确授权复用 a_elements 相关代码。elements 复用现有 theme，实际覆盖及平台差异见 [验证记录](docs/elements-validation.md)。theme 专项检查已经结束，仅执行受影响的组件消费验证。Swift 统一用 UIKit 实现并提供 SwiftUI 封装；其余 P1、交易组件和 route 暂不实现。不得据完整目录方案创建未授权产品或启动发布。

1. 先读 [需求](docs/requirements.md)，区分用户已确认范围、建议基线、待定事项。
2. 读 [架构与拟议目录](docs/architecture.md)，再读实际命中的 [theme](docs/theme.md)、[elements](docs/elements.md) 或 [route](docs/route.md)。
3. 按 [技能 SPEC](SKILLS_SPEC.md) 选择最少的相关技能，直接读取实际可用的 `SKILL.md`。仅列入索引不代表已启用。
4. 涉及工具链、系统 API、测试与交付时，分别读 [兼容性](docs/compatibility.md)、[验收](docs/acceptance.md) 和 [参考审计](docs/reference-audit.md)。

## 实现边界

- 三端统一设计 token 和行为语义，各端采用自身适合的 API；不要求跨语言签名一致。
- `elements → theme`；`route` 独立于二者，宿主组合三个模块。禁止反向依赖消费 App、业务包或业务全局实例。
- Swift 控件的样式、交互、布局、绘制和可访问性行为只在 UIKit 实现层维护；SwiftUI 层封装相同实现，提供 Binding、Environment、尺寸、事件与生命周期适配，不另建原生 SwiftUI 控件实现。主题解析和导航执行同样复用 UIKit 层，纯数据 Core 保持平台无关。
- SwiftUI 封装依赖对应 UIKit 产品，UIKit 产品不反向依赖封装层。导航作用域只有一个 UIKit 栈执行者，SwiftUI 页面通过适配接入，不再维护并行的 NavigationStack/path。桥接检查状态同步、输入法、尺寸协商、原生返回、取消和释放，不能只验证包装可编译。
- 值、文案、错误、loading、业务动作、认证、页面构建和服务生命周期由宿主提供。库不推断钱包、账户、交易方向或数据请求状态。
- 主题与路由按作用域/容器注入；不创建进程唯一的当前主题、当前窗口或当前导航栈。
- 页面级导航和模态生命周期归 route/宿主；组件级浮层独立可用，不使 elements 依赖 route。取消、无结果关闭、失败分别表述，等待结果最多交付一次。
- 不自动迁移参考库、消费 App 或其他本地项目；不继承参考库的私有源、版本号、业务资源和兼容接口。保留实际采用内容的来源与许可。

## 兼容性与变更

theme 与 elements P0 的声明版本、公开名称及实际验证范围见 [兼容性](docs/compatibility.md)；route 与 P1 仍为后续方案。不能把声明下限或技能示例当作该版本已运行通过。新增 API 按实际环境核对可用性；后续版本变化遵循用户要求和既有公开契约。

保留工作区已有改动。公开 API 或默认行为变化时，同步受影响的模块规范、接入说明、示例、CHANGELOG 和必要行为测试；按影响更新，不建立没有实际职责的抽象或占位工程。

## 验证与交付

准备声称完成前使用 `verification-before-completion`。文档任务检查相对链接、技能路径、状态标签、依赖方向和目录方案一致性，并运行 `git diff --check`；不因文档调整启动应用构建。

后续实现按 [验收矩阵](docs/acceptance.md) 分别执行构建、行为、布局、集成和设备验证。旧报告、示例截图、编译或浏览器检查不能代替本次原生交互验收。明确区分通过、失败、跳过和未运行，记录剩余限制。

本文件不提供自动上传、发布或通知流程；这些操作按当前会话的明确任务及既有授权执行。
