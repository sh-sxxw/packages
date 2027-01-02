---
name: packages-theme
description: 在 packages 中维护三端 theme、设计 token、主题解析与偏好恢复。配置 App 专属主题，排查 UIKit 窗口与子树继承、SwiftUI 环境、跨页换肤和作用域串色。
---

# 从 App 配置追到实际控件

先按[App 主题接入](../../../docs/app-theme.md)找到宿主的主题入口、适配值与更新路径。每个 App 自行配置品牌、明暗、字体和尺寸。所有页面、自有组件和 Elements 都从该配置取值。沿导航、弹层和混合界面追踪同一配置的传递，检查是否在中途创建了默认主题或缓存了旧解析值。

避免过度防御性编程。主题解析层统一处理约定的默认值，不在各消费点叠加回退来掩盖配置错误。

- 只有某个 App 需要不同外观时，改该 App 的主题适配。保留共享默认值和其他 App 的配置。
- 同一宿主中只有某个控件异常时，对比页面和控件使用的角色、显式覆盖及状态，按 [packages-elements](../packages-elements/SKILL.md) 检查实际消费点。
- 公共默认值异常时，从[设计数据](../../../design/tokens/theme.json)比对生成表和平台解析。先排除宿主覆盖，再改公共数据。

## Swift 主题继承

先核对锁定版本是否有[作用域接口](../../../docs/app-theme.md#swift-主题继承)。App 持有一份 `SXXWUIKitTheme`，在每个 UIKit 窗口设置 `window.sxxwTheme = theme`。子树可用 `view.sxxwTheme` 覆盖，设为 `nil` 移除。SwiftUI 在每个独立根视图用 `SXXWThemeScope(theme: theme)` 注入，包括新建的 `UIHostingController`。

- 未显式指定主题的页面和 Elements 跟随最近作用域。排查旧色时，检查是否传了 `theme:` 或调用过 `setTheme(_:)`。UIKit 用 `inheritTheme()` 恢复继承。
- 用原实例的 `controller.update(_:)` 或 `controller.setMode(_:)` 验证换肤。检查挂载前后的默认值、跨窗口移动、局部覆盖移除和旧订阅释放。原生视图在 `applyTheme(_:)` 中更新。

## 统一设计数据

- 按[生成规则](../../../tools/tokens/README.md)修改源 JSON。基础色用非预乘 sRGB，RGB 为 0 到 255 的整数，alpha 为 0 到 1 的浮点数。`token@alpha` 会替换透明度。保持标量单位，动效时长用毫秒，`radius.circle` 是比例。
- 仓根执行 `python3 tools/tokens/generate.py`，再执行 `python3 tools/tokens/generate.py --check`。仅排查漂移时直接用 `--check`。检查 Swift、Dart、ArkTS 三份输出与本次变更一致，避免分别格式化生成表。
- 新增或改名时查找公开访问器、默认覆盖、序列化与测试依赖。引入新的参考快照时更新来源和[许可记录](../../../docs/reference-audit.md)。

## 运行时解析与恢复

对照[主题契约](../../../docs/theme.md)检查 [Swift](../../../swift/Sources/SXXWThemeCore)、[ArkTS](../../../harmony/packages/theme/src/main/ets) 和 [Dart](../../../flutter/packages/sxxw_theme/lib/src) 中受影响的实现。

- 以区别于默认值的 App 配置验证[页面与控件联动](../../../docs/app-theme.md#联动验收)。检查派生透明色及显式覆盖优先级、取消覆盖后的继承、独立宿主隔离。
- 存储变化覆盖连续保存、恢复晚于用户操作、保存失败后继续写入与释放。按[平台入口](../../../SKILLS_SPEC.md)验证对应测试和示例，生成表无漂移只能证明数据同步。
