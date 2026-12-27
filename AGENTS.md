# packages 协作入口

本仓库是 Swift、Flutter、HarmonyOS 的统一组件库，目标仓库为 `sh-sxxw/packages`。默认使用中文。

## 范围与参考文档

维护 theme、elements P0、TabBar、ALiquidGlassTabBar 及 [P1 通用控件](docs/elements-p1.md)。样式与动画对齐 `a_elements`，记录平台差异。跨端验收优先 SwiftUI 封装和鸿蒙 UI，最后验证 Flutter。复用现有 theme/token，按影响验证消费路径。[P0](docs/elements-validation.md) 和 [P1](docs/elements-p1-validation.md) 验证记录供追溯。交易组件、Toast/a_toast 和 route 暂不实现，不因完整规划创建其它未授权产品或启动发布。

按改动查阅[需求](docs/requirements.md)、[架构与拟议目录](docs/architecture.md)及对应的 [theme](docs/theme.md)、[elements](docs/elements.md) 或 [route](docs/route.md) 契约。区分已确认范围、建议与待定事项。

主题和控件开发按[任务规范](SKILLS_SPEC.md)选择本仓技能及对应平台的测试。工具链、系统 API、测试及交付按需查阅[兼容性](docs/compatibility.md)、[验收](docs/acceptance.md)和[参考审计](docs/reference-audit.md)。

## 实现边界

- 三端统一设计 token 和行为语义，各端采用自身适合的 API；不要求跨语言签名一致。
- `elements → theme`；`route` 独立于二者，宿主组合三个模块。禁止反向依赖消费 App、业务包或业务全局实例。
- 新接入、升级或修改页面与控件时，默认按 [App 主题架构与接入指南](docs/app-theme.md)核对。各 App 在入口集中适配自己的主题，所有页面、自有组件和 Elements 沿用该配置。先查注入和更新路径，再决定改 App 适配、公共解析还是控件消费。
- Swift 先核对依赖版本及[主题继承规则](docs/app-theme.md#swift-主题继承)。支持继承时，App 持有一份主题，在各 UIKit 窗口或 SwiftUI 根视图注入。页面和 Elements 默认省略 `theme:`，局部覆盖才显式指定。原生视图和静态样式由宿主刷新。
- Swift 控件的样式、交互、布局、绘制和可访问性行为只在 UIKit 实现层维护；SwiftUI 层封装相同实现，提供 Binding、Environment、尺寸、事件与生命周期适配，不另建原生 SwiftUI 控件实现。主题解析和导航执行同样复用 UIKit 层，纯数据 Core 保持平台无关。
- SwiftUI 封装依赖对应 UIKit 产品，UIKit 产品不反向依赖封装层。导航作用域只有一个 UIKit 栈执行者，SwiftUI 页面通过适配接入，不再维护并行的 NavigationStack/path。桥接检查状态同步、输入法、尺寸协商、原生返回、取消和释放，不能只验证包装可编译。
- 值、文案、错误、loading、业务动作、认证、页面构建和服务生命周期由宿主提供。库不推断钱包、账户、交易方向或数据请求状态。
- 主题与路由按作用域/容器注入；不创建进程唯一的当前主题、当前窗口或当前导航栈。
- 页面级导航和模态生命周期归 route/宿主；组件级浮层独立可用，不使 elements 依赖 route。取消、无结果关闭、失败分别表述，等待结果最多交付一次。
- 不自动迁移参考库、消费 App 或其他本地项目；不继承参考库的私有源、版本号、业务资源和兼容接口。保留实际采用内容的来源与许可。

## 兼容性与变更

theme与elements P0/P1的声明版本、公开名称及实际验证范围见[兼容性](docs/compatibility.md)；route仍为后续方案。不能把声明下限或技能示例当作该版本已运行通过；历史源证据也不能替代当前改动的验证。新增API按实际环境核对可用性，后续变更遵循用户要求和既有公开契约。

保留工作区已有改动。公开 API 或默认行为变化时，同步受影响的模块规范、接入说明、示例、CHANGELOG 和必要行为测试；按影响更新，不建立没有实际职责的抽象或占位工程。

## 验证与交付

文档任务检查相对链接、状态标签、依赖方向和目录方案一致性，运行 `git diff --check`。仅调整文档无需构建应用。

后续实现按 [验收矩阵](docs/acceptance.md) 分别执行构建、行为、布局、集成和设备验证。旧报告、示例截图、编译或浏览器检查不能代替本次原生交互验收。明确区分通过、失败、跳过和未运行，记录剩余限制。

本文件不提供自动上传、发布或通知流程；这些操作按当前会话的明确任务及既有授权执行。
