---
name: packages-elements
description: 维护 packages 的 Swift、HarmonyOS 或 Flutter 通用控件，检查控件能否继承 App 主题，排查受控交互、UIKit 与 SwiftUI 桥接、弹层、动效和主底栏。
---

# 从控件契约到宿主验收

先核对[App 主题接入](../../../docs/app-theme.md)。沿页面、自有组件、Elements 和内部子控件检查主题来源。复用已有主题角色和控件接口，避免另建默认主题、复制 App 色表或写死品牌值。若配置或解析本身就有偏差，按 [packages-theme](../packages-theme/SKILL.md) 查上游。控件库不读取具体 App 的全局对象。

避免过度防御性编程。类型或控件接口已保证的条件，不在封装层和子控件中重复校验。

1. 选择相关的[基础控件](../../../docs/elements.md)、[P1 控件](../../../docs/elements-p1.md)、[动效](../../../docs/elements-motion.md)或[导航外观](../../../docs/elements-navigation-alignment.md)契约。先区分宿主传入的值、编辑草稿和用户事件。复用当前主题角色，记录与参考样式有差异的平台行为。
2. 只改涉及的实现。公开 API 或默认行为改变时，同步相应模块说明、示例、变更记录和回归测试。
   - **Swift**　先按[接入示例](../../../swift/ELEMENTS.md#接入与所有权)核对版本。支持继承时默认省略 `theme:`，只在有意覆盖时显式指定。[UIKit](../../../swift/Sources/SXXWElementsUIKit) 控件跟随最近的视图或窗口作用域，检查移动、复用与 `inheritTheme()`。[SwiftUI 封装](../../../swift/Sources/SXXWElementsSwiftUI)读取最近的 `SXXWThemeScope`，复用 UIKit 实现。原生标签和静态样式由宿主刷新。用[桥接测试](../../../swift/Examples/ElementsCatalog/Tests/SwiftUIBridgeTests.swift)核对 Binding、尺寸、回调、更新与拆卸。
   - **HarmonyOS**　从 [Index.ets](../../../harmony/packages/elements/Index.ets) 找到导出控件，按[接入示例](../../../harmony/packages/elements/README.md#接入)传递当前作用域的 `$$.theme`。分开检查纯模型与 ArkUI 刷新，用 catalog 验证真实手势、弹层、焦点和节点复用。
   - **Flutter**　从 [sxxw_elements](../../../flutter/packages/sxxw_elements/lib/sxxw_elements.dart) 找到实现，按[接入示例](../../../flutter/packages/sxxw_elements/README.md#接入)从当前 context 读取主题扩展。可选玻璃插件保留在[扩展包](../../../flutter/packages/sxxw_elements_glass)，避免抬高核心包的系统下限。
3. 按[验证矩阵](../../../SKILLS_SPEC.md)执行受影响的平台测试。样式变更核对[联动验收](../../../docs/app-theme.md#联动验收)。外部更新不伪造用户事件，按事件契约去重，拖动可多次报告值变化，结束与取消互斥。输入框覆盖中文组字和选区，浮层覆盖确认、取消和卸载，动效检查中间帧、快速反向和减少动画。修改底栏时分别验证选择、重选和程序化更新。

## Apple 业务列表

先核对锁定版本。`v0.0.6` 起支持[统一业务列表](../../../swift/ELEMENTS.md#uikit-与-swiftui-业务列表)，设置、选项和信息页优先使用 `SXXWTableViewController` 或 `SXXWTableView`。两种入口共用 `SXXWTableSection` 和 `SXXWTableRow`，宿主提供稳定 ID、已本地化的内容和当前值，处理 `SXXWTableAction` 后回写。保留复杂表单、自绘卡片和侧滑编辑的既有行为。用[本体测试](../../../swift/Tests/SXXWElementsTests/TableViewControllerTests.swift)及[双宿主示例](../../../swift/Examples/ElementsCatalog/README.md#业务列表)检查复用、开关回读、首次定位、换肤、长文案与返回。
