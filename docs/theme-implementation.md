# theme 当前实现与接入

Swift 的 UIKit 实现与 SwiftUI 封装、Flutter 包、HarmonyOS HAR 共用同一份生成数据。开发 App 时先按[主题架构与接入流程](app-theme.md)配置宿主，再按 [Elements 接入](elements-implementation.md)组合控件。历史构建、行为、示例和设备结果见[验证记录](theme-validation.md)。

## 单一设计数据

[design/tokens/theme.json](../design/tokens/theme.json) 固定参考 `a_packages@3c256f1dc2d470e3b9d7fe788f2d295528708e25` 的标准配方：66 基础色、112 组件角色、27 通用语义色、133 标量。参考亮色 Content-Disabled 采用实际源码的 `#6f7b89`。不导入 10/36 字号、56 间距或 600/840 编辑器断点等旧兼容项。

层级为基础颜色 → 语义/组件引用 → 各端原生类型。透明度保留浮点，CSS 名和稳定 token ID 不变；时长为毫秒，circle 按尺寸比例计算。生成工具和独立参考 API 核对命令见 [token 工具](../tools/tokens/README.md)。

主题示例只使用平台系统控件展示主题。Button、Input、Dialog 等控件由 [elements](elements-implementation.md) 提供。

## 跨端共同规则

| 内容 | 当前采用的行为 |
| --- | --- |
| 模式 | system/light/dark；system 保留偏好，当前作用域接收系统实际外观，不把系统亮度写成用户选择 |
| 基准 | standard 黑/亮配方；没有使用各端 ColorScheme seed 算法重新推导标准色 |
| 品牌 | 显式基础 token 覆盖；brandDefaultOpacity 与 brandRangeOpacity 从最终主色重算，显式派生覆盖优先；dim/ink 需单独显式覆盖 |
| 优先级 | 标准数据 → 宿主配置 → 局部作用域 → 组件显式使用值；清除单项覆盖恢复继承，不重置其他组 |
| 数值 | 所有值有限；字体/排版/control/断点为正，weight 100…900、circle 0…0.5、曲线 x 在 0…1/y 可有限 overshoot，断点严格递增 |
| 排版派生 | 字号档位覆盖传播到同档文字角色，角色显式大小优先；body/heading 字重及 tight 行高同理 |
| 状态 | 宿主持有 controller，配置不可变；同源换肤更新既有内容，不以重新创建主题或界面代替刷新 |
| 存储 | 默认纯内存；可注入宿主 storage，UI 立即更新、保存快照 FIFO，慢恢复不覆盖新动作，失败不回滚 UI 或毒化后续写入 |
| 所有权 | 独立作用域隔离；释放停止通知和应用晚到恢复，已接受保存按约定继续；同一 key 多写入者由宿主协调 |

各端持久化 envelope 目前各自版本化，没有自动旧数据迁移或跨语言 JSON 互读承诺。RGBA 在编码和恢复时保留 alpha；存储错误通过各端明确的异常/错误状态表达，不暗中吞掉或伪造成功。

## Swift

根 [Package.swift](../Package.swift) 提供 `SXXWThemeCore`、`SXXWThemeUIKit`、`SXXWThemeSwiftUI` 三个主题产品，另有两个独立的 elements 产品。

- Core：`SXXWColor`、`SXXWThemeOverrides`、`SXXWThemeConfiguration`、`SXXWThemeController` 和可选 `SXXWThemeStorage`，不依赖 UI 框架。
- UIKit：`SXXWUIKitTheme` 按当前 trait 解析，`SXXWResolvedTheme` 提供颜色、语义/组件颜色、字体与标量，基础颜色枚举提供 CSS 名；`SXXWThemeViewController` 负责作用域更新和重新绑定。
- SwiftUI：`SXXWThemeScope` 和 `SXXWThemedController` 封装同一 UIKit 主题与 controller；Environment 与 Binding 接入不建立第二个解析器。稳定身份复用原生对象，显式传递自定义环境，拆卸不销毁共享状态。

从 `v0.0.5` 起支持[Swift 主题继承](app-theme.md#swift-主题继承)。App 持有一份 `SXXWUIKitTheme`，在每个窗口设置 `window.sxxwTheme = theme`。子树可在 `UIView` 上设置同一属性。SwiftUI 在每个独立根视图注入 `SXXWThemeScope(theme: theme)`。切换配置用 `try theme.controller.update(configuration)`，仅切换外观用 `try theme.controller.setMode(.system)` 等。

可用 [SXXWSystemTheme](../swift/README.md#uikit-系统样式) 的 `configuration(tint:onTint:style:)` 从系统样式派生 App 配置。无参 `makeTheme()` 每次创建独立的系统样式主题，用在子控件的 `theme:` 参数会覆盖继承。`floatingEffect` 负责选择原生玻璃或模糊材质，视图层负责响应“降低透明度”。

SDK 声明 iOS 13、tools 5.9、Swift 5 mode；当前测试环境为 Xcode 27.1/Swift 6.4，不能据此声称已在最低版本运行。catalog 应用目标独立采用 iOS 15，以符合本机 Xcode 对应用目标的要求。准确 API、接入、存储、字体缩放与原生示例见 [Swift README](../swift/README.md)。

显式自定义可变字体的 `wght` 轴由同一 UIKit 解析层处理：按现有最近百档字重规则设置，限定在字体支持范围，保留其他已指定轴，再进行一次 Dynamic Type 缩放。默认系统字体和静态字体沿用原路径。Swift example 只在系统无法映射中文时注入自带的 OFL 中文字体，导航、按钮和输入同样消费 `resolved.font`，不在示例或 SwiftUI 重写字号/字重解析。

## Flutter

[sxxw_theme](../flutter/packages/sxxw_theme/README.md) 提供 `SxxwColors`、`SxxwComponentColors`、`SxxwSemanticColors`、`SxxwFoundations` ThemeExtension，以及 `SxxwTheme`、`SxxwThemeSettings`、`SxxwThemeController`、`SxxwThemeStorage` 和作用域。

标准 Material ThemeData/TextTheme 和系统组件主题消费同一基础色/组件角色；copyWith/lerp 覆盖所有字段。宿主将 lightTheme/darkTheme/mode 接入 MaterialApp，或使用局部作用域；保留系统文字缩放、当前输入和焦点。包下限跟随参考兼容线：Flutter 3.41、Dart 3.11；实际验证版本见记录。

[Flutter catalog](../flutter/examples/catalog/README.md) 使用原生 Material 控件，展示基准色、组件角色、基础档位、换肤和输入保留，没有 a_elements 或私有源依赖。

catalog 的 iOS 原生集成测试在真实 App 窗口检查三模式、中文输入值/选区/焦点和字体像素；独立 XCUITest 再通过系统键盘输入中文并切换真实系统外观。示例显式注入自带 OFL 字体，包本身没有资源或默认字体变更。具体覆盖与系统键盘环境限制见 [验证记录](theme-validation.md)。

## HarmonyOS

[theme HAR](../harmony/README.md) 提供 ArkTS token、精确 RGBA、不可变配置、`SxxwTheme`、`SxxwThemeController`、可选存储和 ArkUI scope。作用域使用当前 UIContext 与系统模式接入 WithTheme；布局为 vp，文本为 fp，不把浮点 alpha 提前压为 uint32。

`SxxwThemeScope.content` 接收 `SxxwThemeContent` 上下文，通过 `$$.theme` 消费当前值。Scope 用对象字面量建立 ArkUI 按引用参数，宿主箭头原样转发 `this.catalog($$)`，既保留父级 `this`，也保留响应代理；在普通箭头中重组对象或保存 theme 快照会使内容冻结。完整用法见 HarmonyOS 接入说明；此机制符合 API12，无需使用更高版本的绑定 API。

根 `SxxwThemeScope` 注入宿主持有的 `controller`。在其内容的 `@Builder` 中，可将最近父作用域的 `$$.theme` 传给子作用域的 `parentTheme`，并用 `localOverrides` 指定局部覆盖。

```ts
SxxwThemeScope({
  parentTheme: $$.theme,
  localOverrides: this.panelOverrides,
  content: ($$: SxxwThemeContent) => { this.panel($$); }
})
```

子作用域跟随根主题的模式和系统外观，通过 `WithTheme` 将合并后的颜色应用到支持换肤的 ArkUI 控件。替换局部覆盖后可即时生效。`withoutColor` 和 `withoutScalar` 等方法可恢复父级同项。`SxxwTheme.withLocalOverrides` 也可用于显式消费同一解析规则。合并会重新校验断点。发生错误时，Scope 保留最近一次有效样式，首次合并失败则使用父级，并通过可选 `onResolutionError` 回调报告。局部覆盖只作用于其子树，宿主 controller 的设置和存储维持各自的生命周期。

API 12 是当前工程声明的兼容基线，与本机是否具备 SDK 是两件事。catalog HAP 使用平台组件并注入实例；HAR 构建、HAP 安装、Hypium/设备检查与纯逻辑 Node 测试分别记录。没有 SDK 时，TS/Node 逻辑测试不能证明 ArkTS 或 ArkUI 已编译，详见 [实际限制](theme-validation.md)。

## 明确不包含

elements/route 产品与实现、交易语义字段、主题设计编辑器、全局单例、数据库/网络/字体下载、发布源配置、上传和自动消费 App 迁移均不在本轮范围。基础 CSS 颜色名称中的涨跌色作为参考设计值保留，不因此提供交易组件或业务方向判断。
