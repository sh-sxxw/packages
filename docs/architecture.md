# 架构与拟议目录

状态：**已确认**Swift统一使用UIKit实现，SwiftUI提供封装适配以减少重复维护。theme、elements P0、[TabBar/玻璃主底栏](elements-navigation-alignment.md)与[P1](elements-p1.md)已有实现。P1扩展现有elements产品，三端依赖同一theme，design/tokens/theme.json与生成工具保持基线；route仍为后续方案。实际入口与覆盖见[elements接入](elements-implementation.md)、[P0验证](elements-validation.md)及[P1验证](elements-p1-validation.md)。

## 依赖和所有权

```mermaid
flowchart LR
    Host[宿主与示例] --> Elements[elements]
    Host --> Theme[theme]
    Host --> Route[route]
    Elements --> Theme
    Theme --> Tokens[统一设计 token]
```

这是每端的逻辑依赖，不是运行时跨语言调用。应用提供业务数据、文案、页面、认证和服务；通用库不反向依赖消费 App。route 独立于 theme/elements，组件级弹层可以使用平台 Overlay/呈现能力，不强制依赖统一 route。页面级模态与组件级弹层的所有权见 [route](route.md) 和 [elements](elements.md)。

## Swift：theme 与 elements P0，route 仍为规划

theme 与 elements 使用 `SXXW` 前缀；route 名称仍为规划。各 product 可独立选择，不增加强制全量引入的 umbrella product，也不为目录对称建立空的 ElementsCore。

**已确认的实现策略**：UIKit 层维护唯一的控件实现、主题解析与导航执行；SwiftUI 层复用这些实现，提供符合 SwiftUI 使用方式的包装、状态与环境接入。SwiftUI 支持入口保留，但不再维护同一控件的第二套原生实现，也不维护第二套导航引擎。

| target/product（theme 已实现，elements 本轮实现，route 规划） | 职责 | 项目内直接依赖 |
| --- | --- | --- |
| SXXWThemeCore | token、配方、主题偏好与共同规则；不保存 view/context | 无 |
| SXXWThemeUIKit | 唯一主题解析与 UIKit 类型映射、作用域、Dynamic Type 和 trait 更新 | SXXWThemeCore |
| SXXWThemeSwiftUI | 将 UIKit 主题实例与解析结果接入 Environment；向包装控件传递环境变化，不重复解析主题 | SXXWThemeUIKit |
| SXXWElementsUIKit | 唯一 UIView/UIControl 控件实现、布局、事件与无障碍 | SXXWThemeUIKit |
| SXXWElementsSwiftUI | UIKit 控件的 Representable 包装、Coordinator、Binding、尺寸及环境适配 | SXXWElementsUIKit、SXXWThemeSwiftUI |
| SXXWRouteCore | 轻量路由描述、操作、结果和共同规则 | 无 |
| SXXWRouteUIKit | 唯一导航执行与状态源；宿主导航控制器、页面栈、presenter、交互返回和结果生命周期 | SXXWRouteCore |
| SXXWRouteSwiftUI | 包装 UIKit 导航容器，以 UIHostingController 注册 SwiftUI 页面；环境、状态投影与页面生命周期适配 | SXXWRouteUIKit |

Core 中只放确实共享的逻辑，不导入 UIKit/SwiftUI。依赖单向从 SwiftUI 适配层指向 UIKit 实现层；UIKit 包不反向依赖 SwiftUI 包，单独使用 UIKit 不要求引入本库 SwiftUI 适配。route 仍不依赖 theme/elements，SwiftUI 页面所需主题和其他自定义环境由宿主页工厂显式注入，不因 UIHostingController 托管而增加跨模块依赖。

### SwiftUI 包装与桥接契约（建议基线）

- 裸 UIView/UIControl 使用 UIViewRepresentable；需要控制器容器、导航或呈现生命周期时使用 UIViewControllerRepresentable。Coordinator 连接 UIKit 事件与 SwiftUI Binding/回调，并在更新时取得当前绑定与配置，避免保留过期的值或闭包。
- make 阶段创建 UIKit 实例，update 阶段只应用必要差异；稳定身份下不为每次 body 更新重建控件。程序同步不伪造用户事件，不循环回写 Binding，不清空输入、选区、焦点、滚动或 loading。
- SwiftUI Environment 中的主题引用交给同一个 UIKit 主题解析与观察链；系统外观、字号、locale、禁用和布局方向按控件能力映射。自定义环境不能假定自动穿越 Representable 或 UIHostingController 边界，宿主与适配器显式传递。
- Layout 适配负责提议尺寸、intrinsicContentSize、自适应高度和布局失效；SwiftUI 管理包装视图的布局属性，包装层不直接改写其 frame/bounds/center/transform。尺寸 API、文字缩放和必要回退按目标 SDK 核实。
- dismantle/释放阶段解除本层建立的 delegate、观察、计时器及其他资源；宿主所有的 controller、主题和业务服务不由适配器销毁。导航暂时遮挡或 SwiftUI body 重算不等同于永久释放。
- UIKit 是页面栈与页面级模态的唯一执行方。RouteSwiftUI 通过 UIViewControllerRepresentable 展示 UIKit 导航容器，将 SwiftUI 页工厂包装为 UIHostingController 后交给 RouteUIKit 注册和导航。push/pop/replace/reset/present/dismiss、guard、取消及返回结果沿用同一请求和页面实例，不另建 NavigationStack/NavigationPath 状态机。
- SwiftUI 可观察的导航状态是 UIKit 路由状态的投影，显式导航操作转发到同一 router；不能让投影成为第二个可独立提交的栈。原生侧滑完成/取消、程序关闭与模态手势关闭均经同一状态源回写；同一流程不嵌套另一套 SwiftUI 导航容器重复接管返回。

混合示例需要验证 UIKit 页面与 UIHostingController 托管页面共用同一导航容器、主题作用域和结果契约，以及自定义环境注入、尺寸、键盘、焦点和返回交互。具体公共接口、观察机制及系统版本仍见 [兼容性](compatibility.md)。

**当前 `Package.swift` 位于仓库根目录**，包含 theme 与本轮 elements 的五个 product/target 及对应测试，源码 path 指向 `swift/Sources/`。示例是实际平台宿主工程，不把 SPM executable 当作 iOS App。清单布局依据 [SPM PackageDescription](https://docs.swift.org/latest/documentation/packagedescription/)。route 产品不创建，远程分发验收状态另见验证记录。

## Swift 维护复用与性能验证

UIKit 统一实现、SwiftUI 封装适配是用户已确认的维护与复用选择。性能仍需根据真实实现、设备与负载验证；该选择本身不构成“全部用 UIKit 必然更快”或已经达到性能目标的证据。

SwiftUI 的更新依赖、计算频率和布局工作都会影响性能；嵌入的 UIKit view 同样可能产生慢更新。实现后在相同设备、系统、Release 配置和数据规模下，用 Instruments 验证实际卡顿、主线程耗时、布局/绘制和内存；对包装层重复配置、无效布局及状态回写造成的额外工作定位并修正。[Apple SwiftUI 性能分析](https://developer.apple.com/documentation/xcode/understanding-and-improving-swiftui-performance)

UIViewRepresentable/UIViewControllerRepresentable 的封装仍需完成状态回写、尺寸协商、更新与释放；包装不自动消除 SwiftUI 更新，也不自动把 UIKit 事件同步到 Binding。比较 UIKitCatalog 与 SwiftUICatalog 中同一 UIKit 实现的直接使用和包装使用，可检查适配开销；MixedDemo 验证混合导航和主题接入，不把示例能运行等同于性能已通过。[Apple UIViewRepresentable](https://developer.apple.com/documentation/swiftui/uiviewrepresentable)、[Apple UIHostingController](https://developer.apple.com/documentation/swiftui/uihostingcontroller)

## Flutter：theme 与 elements P0，route 仍为规划

已有 `sxxw_theme`，本轮实现 `sxxw_elements`；`sxxw_route` 仍为规划。elements 依赖 theme，route 不依赖它们。普通 UI 采用 package；确需平台 API 时再按实际职责决定是否引入 plugin，不预建空原生桥接目录。[Flutter 包开发](https://docs.flutter.dev/packages-and-plugins/developing-packages)

用户新增的玻璃主底栏采用可选 `flutter/packages/sxxw_elements_glass` 扩展包，单独依赖 `liquid_glass_widgets 1.17.2`；core `sxxw_elements` 不依赖该扩展。这样仅消费 P0 的宿主不被玻璃 plugin 强制提升 iOS 目标至 15。现有 catalog 已为 iOS 15，可显式消费扩展并在启动前初始化 shader。此技术拆分仍属于 elements，不引入 route 或新业务 App。

各包标准内容为 `pubspec.yaml`、公开 `lib/<package>.dart`、`lib/src/`、`test/`、README、CHANGELOG、许可记录和 API/接入文档。示例集中在 catalog，同时覆盖每个包的最小独立接入。是否采用 Dart workspace 由工具链确定，目前不创建根 pubspec 或强制引入 monorepo 工具。

Flutter route 的基本 Navigator 适配与复杂 Router/go_router 方案在 [route](route.md) 单独决定。若未来要求基础包没有 go_router 依赖，适配需拆成实际独立扩展包，不能只放在同包的“可选目录”中。

## HarmonyOS：theme 与 elements P0，route 仍为规划

共用 DevEco 工作区，已有 `packages/theme` HAR 和 catalog 示例 HAP，本轮增加 `packages/elements` HAR 及其示例；`packages/route` 仍为后续位置。HAR 可共享组件和资源，本身不能独立安装运行。[华为 HAR 文档](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V14/har-package-V14/)

HAR 拟议骨架包括 `Index.ets`、`oh-package.json5`、`build-profile.json5`、`hvigorfile.ts`、`src/main/module.json5`、`src/main/ets/` 及实际需要的资源。公开入口由包 main 配置；每个包只导出承诺的 API。测试位置见 [验收](acceptance.md)，最终配置按目标 SDK/DevEco 模板生成，不照抄旧模板。

## 当前 elements 实际目录

本轮新增的主要文件如下；每个公开产品都有实际源码与示例，不以完整规划树作为完成依据。

```text
Package.swift                         # 3 个 theme + 2 个 elements product
swift/
├── Sources/SXXWElementsUIKit/         # 控件、样式消费、组件呈现
├── Sources/SXXWElementsSwiftUI/       # UIKit 的包装与尺寸/状态适配
├── Tests/SXXWElementsTests/
├── Examples/ElementsCatalog/          # UIKit / SwiftUI 两种入口
└── ELEMENTS.md
flutter/
├── packages/sxxw_elements/            # lib、test、接入及变更记录
├── packages/sxxw_elements_glass/      # 可选第三方玻璃扩展，core 不依赖它
└── examples/catalog/                 # elements_main.dart 与原生测试
harmony/
├── packages/elements/                # 独立 HAR
├── examples/catalog/                 # 消费 theme + elements 的 HAP
├── examples/native-glass-preview/     # 独立 API 26 系统材质对照，默认仍 API 12
└── tests/                            # 模型测试与原生验收脚本
docs/
├── elements-implementation.md
└── elements-validation.md
```

## 拟议完整目录

这是完整规划树，不是当前文件清单。theme、统一token、生成工具和主题示例已落地，elements P0/P1已在现有模块实现；route、其余未选工具与下列`LICENSE`仍为未来位置，项目许可尚未选定。实际路径见[theme接入](theme-implementation.md)与[elements接入](elements-implementation.md)。

```text
packages/
├── Package.swift
├── README.md
├── LICENSE
├── AGENTS.md
├── SKILLS_SPEC.md
├── docs/
│   ├── requirements.md
│   ├── architecture.md
│   ├── theme.md
│   ├── elements.md
│   ├── route.md
│   ├── compatibility.md
│   ├── acceptance.md
│   └── reference-audit.md
├── design/
│   ├── tokens/
│   │   ├── colors.json
│   │   ├── typography.json
│   │   ├── spacing.json
│   │   ├── radii.json
│   │   └── motion.json
│   └── component-defaults.json
├── swift/
│   ├── Sources/
│   │   ├── SXXWThemeCore/
│   │   ├── SXXWThemeUIKit/
│   │   │   ├── Resolution/
│   │   │   ├── Scopes/
│   │   │   └── Observation/
│   │   ├── SXXWThemeSwiftUI/
│   │   │   ├── Environment/
│   │   │   └── Adapters/
│   │   ├── SXXWElementsUIKit/
│   │   │   └── Components/
│   │   ├── SXXWElementsSwiftUI/
│   │   │   ├── Wrappers/
│   │   │   ├── Coordinators/
│   │   │   └── Layout/
│   │   ├── SXXWRouteCore/
│   │   ├── SXXWRouteUIKit/
│   │   │   ├── Execution/
│   │   │   ├── Containers/
│   │   │   ├── Presentation/
│   │   │   └── Observation/
│   │   └── SXXWRouteSwiftUI/
│   │       ├── Representables/
│   │       ├── Coordinators/
│   │       ├── Hosting/
│   │       └── Environment/
│   ├── Tests/
│   ├── Examples/
│   │   ├── UIKitCatalog/
│   │   ├── SwiftUICatalog/
│   │   └── MixedDemo/
│   └── README.md
├── flutter/
│   ├── packages/
│   │   ├── sxxw_theme/
│   │   ├── sxxw_elements/
│   │   ├── sxxw_elements_glass/
│   │   └── sxxw_route/
│   ├── examples/
│   │   └── catalog/
│   └── README.md
├── harmony/
│   ├── AppScope/
│   ├── build-profile.json5
│   ├── oh-package.json5
│   ├── hvigorfile.ts
│   ├── hvigor/
│   ├── packages/
│   │   ├── theme/
│   │   ├── elements/
│   │   └── route/
│   ├── examples/
│   │   ├── catalog/
│   │   └── native-glass-preview/
│   └── README.md
└── tools/
    ├── tokens/
    └── checks/
```

## 模块内部组织

Swift 的 UIKit `Components/`、Flutter `lib/src/` 与鸿蒙 `src/main/ets/` 可按 Actions、DataEntry、DataDisplay、Feedback、Layout、Navigation 组织真实控件实现。SwiftUI 的 Wrappers、Coordinators 与 Layout 只承担 UIKit 的封装接入，不再并行建立另一份控件实现目录。实际文件夹命名遵循语言/平台惯例；只建立有内容的目录，不预建空分类。

theme 分为 token、配方、平台映射、作用域和偏好；Swift 的主题解析与作用域观察统一在 ThemeUIKit，ThemeSwiftUI 传递配置和环境。route 分为契约、注册、结果、准入及原生适配；Swift 的执行统一在 RouteUIKit，RouteSwiftUI 的 Hosting 将 SwiftUI 页面转换为可注册的 UIKit 页面，不复制栈与模态执行逻辑。资源归实际拥有它的 target/package，不建立隐含的全局资源查找，也不为包装层重复维护一套资源。

## 统一设计数据与发布边界

当前以 `design/tokens/theme.json` 为单一设计基准，使用 Python 3.9+ 的 tools/tokens/generate.py 生成 Swift、Dart、ArkTS 数据；--check 检测漂移。平台类型转换和主题作用域由各端维护。未来是否扩展为独立分组文件可再决定，不额外维护重复 token 源。

独立消费不等于已经决定独立版本发布。版本策略、前缀、命名空间、包源和许可证见 [待定决策](compatibility.md)，不采用参考库私有发布地址。本轮不提交上传或发布流程。
