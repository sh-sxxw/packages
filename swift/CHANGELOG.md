# Changelog

## 0.0.5

- UIKit 在窗口或子树设置 `sxxwTheme`。页面默认继承，`setTheme(_:)` 固定实例，`inheritTheme()` 恢复。SwiftUI 宿主默认读取最近的 `SXXWThemeScope`。

- 新增 `SXXWSystemTheme.configuration(tint:onTint:style:)` 和 `dynamicComponentColor(_:)`。App 可以分别配置强调色、前景色、排版和圆角，原生控件与 Elements 可使用同一份配置。

- 新增可选的 UIKit 列表页面样式，支持逐页透明导航、原生分组表、自绘卡片表和多行内容配置。

- 新增 `SXXWSystemTheme.floatingEffect`，按系统版本和宿主偏好选择原生 Liquid Glass 或指定模糊材质。
- 新增可选的 `SXXWSystemTheme`，统一 UIKit 语义色、字体、间距和卡片、标签样式。`makeTheme()` 按作用域创建独立主题，保留原标准配方。

## 0.0.4 及更早版本

- 修复显式自定义可变字体的字重映射，按文字角色设置 `wght` 轴并保留其余轴与单次 Dynamic Type 缩放；catalog 提供中文字体回退和完整控件、导航字体适配。

- 新增三个独立 theme 产品：平台无关的配置与控制器、UIKit 解析与作用域 host、SwiftUI 同实例封装。
- 接入统一生成的颜色、组件角色、通用语义与标量；提供不可变覆盖、精确浮点 alpha、品牌引用派生、字体角色覆盖和局部解析。
- 提供 system/light/dark、可选异步持久化、恢复竞态保护、FIFO 保存、错误重试和观察释放。
- 新增系统控件 catalog、Core/UIKit 行为测试及原生/SwiftUI 封装 UI 测试；不包含 elements 或 route。
- 统一文字角色的 scalar 与原生字体解析，字号、字重、行高基础覆盖在两类 API 中保持一致，显式角色覆盖优先。
