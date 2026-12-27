# Swift theme 与 elements SDK

当前提供三个 theme product，以及 P0/P1 `SXXWElementsUIKit`、`SXXWElementsSwiftUI`。UIKit 维护主题解析和唯一控件实现，SwiftUI 复用相同对象；route 未实现。elements 接入和契约见 [elements API](ELEMENTS.md)，原生画廊见 [ElementsCatalog](Examples/ElementsCatalog/README.md)，变更见 [CHANGELOG](ELEMENTS_CHANGELOG.md)。

SPM 清单位于仓库根；通过本地仓库路径或本仓 URL 引用，选择所需 product。清单采用 tools 5.9、Swift 5 language mode、iOS 13 SDK 产品下限。当前实际验证工具链是 Xcode 27.1 / Swift 6.4，不能据此声称已在 Swift 5.9 编译器或 iOS 13 设备运行通过。UIKit/SwiftUI 产品不支持缺少 UIKit 的系统。

## SwiftPM 版本接入

原生主底栏与原生导航栏样式从 `v0.0.1` 起可用。`v0.0.4` 让独立玻璃栏先开始滑动和图标渐变，再交付页面选择。宿主可以通过精确版本接入。

```swift
.package(url: "https://github.com/sh-sxxw/packages.git", exact: "0.0.4")
```

在 Xcode 添加依赖时选 Exact Version `0.0.4`，并为目标选择 `SXXWElementsUIKit` 或 `SXXWElementsSwiftUI`。

## UIKit 系统样式

`SXXWSystemTheme` 的 `Colors` 提供 UIKit 动态语义色，`Typography` 定义字体和字重，`Metrics` 从共享设计数据读取间距与圆角。该预设尚未包含在 `0.0.4` 中，可在 Xcode 锁定包含此接口的提交，或使用本地 `packages` 仓库。

```swift
import SXXWThemeUIKit
import UIKit

// 每个 App 在自己的入口配置一次，以下颜色和字号仅作示例。
let configuration = try SXXWSystemTheme.configuration(
    tint: .systemBlue, onTint: .white,
    style: .init(scalars: ["typography.bodySmall.size": 13, "radius.card": 16])
)
let theme = SXXWUIKitTheme(configuration: configuration)
window.tintColor = theme.dynamicColor(.brandDefault)
```

主色和主色上的前景可传入动态色，分别映射到 `brandDefault`、`brandDefaultInk`，日期选中前景沿用后者。共享样式 `style` 应用于深浅两套配置，单独调整某套时再用 `withOverrides(_:for:)`。已有窗口设置 `overrideUserInterfaceStyle` 时，保持主题模式为 `.system` 即可随窗口切换。

将同一个 `theme` 传给 [UIKit 页面组件](ELEMENTS.md#uikit-页面组件)或 SwiftUI 的 `SXXWThemeScope`。库内不保存 App 的品牌配置。无参 `SXXWSystemTheme.makeTheme()` 每次创建独立系统主题，直接调用 `SXXWUIKitTheme()` 仍使用标准配方。

`SXXWSystemTheme.floatingEffect(fallback:tintColor:prefersGlass:)` 返回 `UIVisualEffect`。使用 Swift 6.2 及以上编译器构建且运行于 iOS 26 及以上时，默认创建 `.regular` Liquid Glass，可选填 `tintColor`。其他环境或传入 `prefersGlass: false` 时使用 `fallback` 指定的模糊材质，默认为 `.systemThinMaterial`。该方法只创建效果。需要自动响应“降低透明度”时使用 [SXXWGlassSurface](ELEMENTS.md#浮动操作)。

## UIKit 接入

```swift
import SXXWThemeUIKit

@MainActor
final class ExampleController: SXXWThemeViewController {
    private let label = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        label.text = "标准主题"
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            label.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
        ])
        refreshTheme()
    }

    override func applyTheme(_ resolved: SXXWResolvedTheme) {
        super.applyTheme(resolved)
        label.font = resolved.font(.bodyLarge)
        label.textColor = resolved.color(.contentPrimary)
    }
}

// 由当前 window/scene 的宿主持有，不使用全局实例。
let theme = SXXWUIKitTheme()
let page = ExampleController(theme: theme)
try theme.controller.setMode(.dark)
```

`SXXWThemeViewController` 在配置和 trait 改变时重调 `applyTheme`，只修改现有控件样式；宿主负责正常布局。`setTheme(_:)` 可重新绑定作用域，不重建控件。`stopObservingTheme()` 仅解绑此 host，不释放共享 controller。直接消费 resolver 时使用当前 view 的 `traitCollection`，并在相应 trait 或配置改变后重新解析。

页面外的状态栏、导航容器和 SwiftUI 安全区由 scene 宿主负责。catalog 观察当前 scene 的同一 controller，将 `preferredUserInterfaceStyle` 应用到对应 window，使外层界面也随主题切换；不会修改其他 window 的设置。

`resolve(for:)` 返回当前设置的不可变快照。system 按传入 trait 选择深浅色。`dynamicColor(_:)` 与 `dynamicComponentColor(_:)` 分别从创建时的配置生成基础色和组件动态色，按控件的 trait 取值。替换配置后需通过观察重新应用。`font(_:)` 用 UIFontMetrics 按当前 trait 放大一次，`scaled: false` 只用于读取原始设计尺寸。SwiftUI 转换字体时不要再次缩放。

显式 `fontFamily` 使用自定义可变字体时，UIKit 解析器检测公开的 `wght` 轴，将同一文字角色字重映射到该轴并保留其他轴；静态字体与系统默认字体仍使用原有 traits 路径。字体文件由宿主注册和提供，SDK 不携带字体资源。

## 不可变覆盖与局部作用域

```swift
let brand = try SXXWColor(hex: "#875cff")
let overrides = try SXXWThemeOverrides.empty
    .withColor(.brandDefault, brand)
    .withScalar("font.size.s14", 16)
    .withScalar("radius.button", 12)
let configuration = SXXWThemeConfiguration(mode: .system, light: overrides)
let theme = SXXWUIKitTheme(configuration: configuration)

// nil 清除单项，恢复继承；原配置保持不变。
let inheritedRadius = try overrides.withScalar("radius.button", nil)
```

颜色使用非预乘 sRGB 浮点通道和 alpha（均为 0…1），`SXXWColor(hex:)` 接受 RRGGBB 或 RRGGBBAA。生成 token 与表达式中 alpha 始终保留 Double，不预先量化到 ARGB。品牌覆盖重算 `brandDefaultOpacity`、`brandRangeOpacity`；显式覆盖这些派生项优先，dim/ink 不自动推导。组件和语义颜色表达式从同一基础覆盖解析。

基础颜色、组件颜色、27 项通用语义色和标量分别覆盖；无交易语义。`SXXWColorToken.cssName` 返回精确来源名称。所有公开编辑拒绝未知 token，反序列化同样验证有限值和范围。字体/排版/control/断点为正数；字重 100…900 映射到最近百档；圆形半径比例为 0…0.5；曲线 x 为 0…1，y 允许有限的负数和 overshoot；其余标量非负。断点要求 mobile < tablet < desktop。

字体档位覆盖作用于同档文字角色，角色显式字号优先；body/heading 字重和 tight 行高覆盖同理。`scalar("typography.…")` 返回派生后的设计值，`fontSize`、`font`、`lineHeight` 复用同一解析；数值不会随 Dynamic Type 放大，原生字体仅在 `font` 中缩放。圆角 circle 是比例；使用 `circularRadius(forSide:)`，不要把 0.5 当作绝对点数。

独立 controller 是完整隔离作用域；同一 controller 的 UIKit/SwiftUI 调用共享设置。`resolve(for:local:)` 将局部覆盖置于配置之上，验证合并后的断点。`setLocalOverrides(_:)` 验证 host 局部覆盖；后续共享设置变化若使组合非法，host 保留上次有效样式并公开 `lastResolutionError`，不静默使用另一套默认值。

## SwiftUI 封装

```swift
import SXXWThemeSwiftUI

struct ExampleRoot: View {
    let theme: SXXWUIKitTheme // 由宿主创建并持有

    var body: some View {
        SXXWThemeScope(theme: theme) {
            SXXWThemedController(theme: theme, make: { theme in
                ExampleController(theme: theme)
            })
        }
    }
}
```

`SXXWThemeScope` 注入同一实例，可通过 `@EnvironmentObject var theme: SXXWUIKitTheme` 观察更新；`@Environment(\.sxxwTheme)` 提供可选引用。无作用域时后者为 nil，不隐式创建全局主题。新建 UIHostingController 等边界时再次显式注入。

`SXXWThemedController` 在稳定 SwiftUI 身份下创建一次原生 controller；后续更新已有实例并可重新绑定 theme，拆卸仅解绑本层观察。可用 update 闭包同步宿主值，避免覆盖 marked text、选区或焦点。它没有第二个主题解析器，也没有 SwiftUI 控件实现或导航后端。

## 可选存储与生命周期

宿主实现 `SXXWThemeStorage` 的 `load() async throws -> Data?` 与 `save(Data) async throws`。save 必须在真正写入结束后返回。默认纯内存，不自动访问磁盘、网络、字体下载或全局应用服务；适配器自行保证其执行上下文安全。catalog 提供独立 scene key 的 UserDefaults 示例。

`SXXWThemeController` 在 MainActor 使用：

- `update` / `setMode` / `reset` 立即改变内存，按 FIFO 保存不可变快照；reset 恢复构造时的 initial。
- `restore` 合并并发读取，等待已排队保存，晚到结果不覆盖新动作；即使新选择与原值相同也优先。
- 偏好 envelope 为 `{version: 1, configuration: ...}`，与参考包没有自动迁移关系。无效 JSON、未知版本和非法覆盖保留当前设置并设置 `lastError`。
- 存储失败不回滚 UI，不毒化后续写入；检查 `state.lastError`，通过 `persist()` 重试，成功后清除错误。参数错误或已释放实例同步抛错。
- `observe` 返回作用域观察 token，宿主持有并显式 `cancel()`；重入更新不会给后续观察者留下旧快照。token 析构也会安排解绑。
- `flush()` 等待调用时已有写入；`dispose()` 幂等，停止通知和恢复应用，已接受写入继续。dispose 后 mutation/restore/observe 抛错。同一 key 多个写入者由宿主协调。

## 运行 catalog 与检查

`Examples/ThemeCatalog/ThemeCatalog.xcodeproj` 可直接打开。使用系统控件演示 66 个颜色、排版、system/light/dark、共享主题及输入保留；SwiftUI 页面包装同一个 UIKit 预览 controller。该主题示例保持仅依赖 theme；通用控件位于独立的 ElementsCatalog，route 未实现。

catalog 独立设 iOS 15 下限，因为本机 Xcode 27.1 不接受 iOS 13 的应用目标；SDK 清单仍为 iOS 13。重生工程可在示例目录运行 `xcodegen generate --spec project.yml`；工程与 Info.plist 已随示例提供，无需先安装生成器才能用 Xcode 打开。

在仓库根检查 SDK（将设备 ID 换为独立测试模拟器）：

```sh
xcodebuild -scheme SXXWTheme-Package \
  -destination 'platform=iOS Simulator,id=<DEVICE_ID>' \
  -derivedDataPath /tmp/sxxw-theme-sdk-build \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test
```

示例 UI 测试使用同一设备与 DerivedData，完整命令见 [ThemeCatalog 启动说明](Examples/ThemeCatalog/README.md)。测试分别覆盖 Core 存储/竞态/校验、UIKit 解析/作用域/文字缩放和原生及 SwiftUI 封装宿主交互；仅构建不能替代这些行为检查。具体本次结果由交付记录报告，不在这里预写通过结论。
