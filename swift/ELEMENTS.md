# Swift elements · P0 + P1

`SXXWElementsUIKit` 提供通用控件的唯一实现；`SXXWElementsSwiftUI` 只负责这些 UIKit 对象的生命周期、Binding、环境和呈现适配。直接依赖既有 theme，不依赖 route，不包含交易、钱包或网络行为。声明 iOS 13、Swift tools 5.9 / Swift 5 模式；示例宿主为 iOS 15。声明下限与本轮实际运行版本分别记录。

## UIKit 与 SwiftUI 业务列表

从 `v0.0.6` 起，iPhone、iPad 的设置、偏好选择、入口和只读信息页共用 [`SXXWTableViewController`](Sources/SXXWElementsUIKit/TableViewController.swift)。[`SXXWTableView`](Sources/SXXWElementsSwiftUI/TableView.swift) 把这个控制器嵌入 SwiftUI。两种入口共用分组数据、事件和行样式，业务页面只提供本地化文案、图片与状态。

### 共用数据

```swift
import SXXWElementsUIKit

func readingOptions(enabled: Bool) -> [SXXWTableSection] {
    [.init(id: "reading", header: "阅读", rows: [
        .init(id: "reminders", title: "更新提醒", accessory: .toggle(enabled)),
        .init(id: "frequency", title: "提醒频率", value: "每天", accessory: .disclosure, isEnabled: enabled),
        .init(id: "version", title: "版本", value: "1.0", isSelectable: false)
    ])]
}
```

### UIKit 入口

```swift
@MainActor
func makeReadingPage(openFrequency: @escaping () -> Void) -> SXXWTableViewController {
    let page = SXXWTableViewController(sections: readingOptions(enabled: false))
    page.title = "阅读设置"
    page.onAction = { [weak page] action in
        switch action {
        case .toggle("reminders", let enabled):
            page?.update(sections: readingOptions(enabled: enabled))
        case .select("frequency"):
            openFrequency()
        default: break
        }
    }
    return page
}
```

页面可以直接 push，也可以用 UIKit 子控制器嵌入。已有导航栏按钮、导航栈和设置存储交给宿主。控制器管理表格的数据源和代理，事件通过 `onAction` 交付。

### SwiftUI 入口

```swift
import SwiftUI
import SXXWElementsSwiftUI

struct ReadingPage: View {
    @State private var enabled = false
    let openFrequency: () -> Void

    var body: some View {
        SXXWTableView(sections: readingOptions(enabled: enabled)) { action in
            switch action {
            case .toggle("reminders", let next): enabled = next
            case .select("frequency"): openFrequency()
            default: break
            }
        }
    }
}
```

列表自身滚动，给它可用的页面高度。SwiftUI 的 `.disabled(_:)`、布局方向和最近的 `SXXWThemeScope` 会传给 UIKit。独立托管根视图仍需注入 App 的同一主题实例。完整的两级导航、勾选和复位流程可在 [ElementsCatalog](Examples/ElementsCatalog/README.md#业务列表) 操作。

### 行为和外观

| 需求 | 使用方式 |
| --- | --- |
| 分组、长文案 | `SXXWTableSection` 提供 `header`、`footer` 和 `rows`。标题、说明和值均可换行。阿拉伯语等从右到左的界面会镜像排列，辅助功能字号下把值放到标题下方。 |
| 读取分组文案 | `page.sections[index].header` 和 `footer` 保留宿主传入的原值。从 `v0.0.12` 起恢复 UIKit 的 `titleForHeaderInSection` 和 `titleForFooterInSection` 回调。没有行的分组不显示文案，回调返回 `nil`。 |
| 空标题和说明 | 从 `v0.0.13` 起，`header` 或 `footer` 传入 `""` 时，对应回调返回 `nil`，与省略该字段时的间距一致。另一项仍按原值显示。 |
| 没有行的分组 | 从 `v0.0.14` 起，`rows` 为空的分组不增加可见间距。分组仍保留在 `page.sections` 和表格数据源中，后续分组的下标不变。重新传入行后，标题和说明恢复显示。 |
| 普通操作、二级页、外链、单选 | `.none`、`.disclosure`、`.externalLink`、`.checkmark` 触发 `.select(id:)`。宿主决定是否跳转、打开链接或更新勾选。 |
| 开关 | `.toggle(Bool)` 只通过开关发出 `.toggle(id:isOn:)`。宿主接受时更新数据，拒绝时保留原值。程序更新和换肤不产生业务事件。 |
| 只读、禁用、危险操作 | `isSelectable: false` 保留正常对比度并取消行点击。`isEnabled: false` 禁用整行及开关。`isDestructive: true` 仅改变外观，确认和执行由宿主负责。 |
| 长列表、空状态 | 分组 ID 在表内唯一，行 ID 跨分组唯一。使用稳定业务键，不用下标或译文。`initialScrollRowID` 在目标行首次可用时居中一次。无行时显示 `emptyText`，`update(sections:)` 保留原空态文案。 |
| 主题 | UIKit 从最近容器或窗口继承，`setTheme(_:)` 可覆盖，`inheritTheme()` 恢复。SwiftUI 可移除 `theme:` 回到环境主题。换配色保留滚动位置，字体、尺寸或间距变化时重新测量。 |

采用系统 `insetGrouped` 圆角和分隔线布局。App 通过 `backgroundPage`、`backgroundCard`、`borderPrimary`、`brandDefault`、`switchOnTrack`、`contentPrimary`、`contentSecondary`、`contentDisabled` 和 `downNegative` 配置配色。行标题、说明和右侧值依次使用 `bodyLarge`、`bodySmall`、`bodyMedium`。`control.height` 决定最小行高，触控下限 44pt。SF Symbols 和模板图按 `control.iconSize` 布局，原彩图标按原始点数等比缩放并限制上限。

已有自定义数据源、拖动排序、侧滑编辑、复杂输入或地图卡片时，可以继续使用下面的样式工具，保留业务交互。

## 分组单选列表

从 `v0.0.11` 起，[UIKit](Sources/SXXWElementsUIKit/GroupedChoice.swift) 和 [SwiftUI](Sources/SXXWElementsSwiftUI/GroupedChoiceView.swift) 可以在同一张业务列表中展示常用选项和可折叠分组，整页只勾选一项。示例中的标题和辅助功能文案由宿主提供，接入时使用 App 当前语言。

```swift
import SwiftUI
import SXXWElementsUIKit
import SXXWElementsSwiftUI

func frequencies(expanded: Set<String>) -> [SXXWChoiceGroup] {
    [
        .init(id: "common", header: "发送方式", items: [
            .init(id: "daily", title: "每日摘要"),
            .init(id: "instant", title: "即时提醒")
        ]),
        .init(id: "more", items: [
            .init(id: "weekly", title: "每周摘要", subtitle: "每周五汇总"),
            .init(id: "monthly", title: "每月摘要", isEnabled: false)
        ], disclosureTitle: "更多频率",
           disclosureAccessibilityValue: expanded.contains("more") ? "已展开" : "已收起")
    ]
}

@MainActor
struct FrequencyPage: View {
    @State private var selected = "daily"
    @State private var expanded: Set<String> = []

    var body: some View {
        SXXWGroupedChoiceView(groups: frequencies(expanded: expanded), selection: selected,
                              expandedGroupIDs: $expanded) { id in
            selected = id
        }
    }
}
```

UIKit 把 `SXXWGroupedChoice.sections` 交给已有的 `SXXWTableViewController`。用生成当前行的同一个模型解释动作，接受变更后更新原表。下面沿用上面的 `frequencies(expanded:)`。

```swift
@MainActor
func makeFrequencyPage() -> SXXWTableViewController {
    var selected = "daily"
    var expanded = Set<String>()
    func choices() -> SXXWGroupedChoice {
        SXXWGroupedChoice(groups: frequencies(expanded: expanded),
                          selection: selected, expandedGroupIDs: expanded)
    }
    var current = choices()
    let page = SXXWTableViewController(sections: current.sections)
    page.onAction = { [weak page] action in
        switch current.action(for: action) {
        case .select(let id): selected = id
        case .setExpanded(let id, let isExpanded):
            if isExpanded { expanded.insert(id) }
            else { expanded.remove(id) }
        case nil: return
        }
        current = choices()
        page?.update(sections: current.sections)
    }
    return page
}
```

- 组和选项的 ID 在整页内保持唯一，包括收起后的隐藏项。非空分组传入非空的 `disclosureTitle` 才有展开行。展开行沿用组 ID，选项行沿用选项 ID。
- `items` 为空时，分组不显示展开行，也不额外占用间距。有选项的可折叠分组收起后仍显示展开行。
- `selection` 为 `nil`、已隐藏或找不到时，没有可见勾选。展开、收起和换肤都保留选择。点按已选项仍发一次选择请求。禁用或隐藏的选项不能触发回调。
- SwiftUI 只通过 `expandedGroupIDs` 回写展开状态。宿主在 `onSelect` 中决定是否更新选择或关闭页面。默认继承最近的主题作用域，支持 `.disabled(_:)` 和从右向左的布局。
- iOS 18 起使用系统辅助功能展开状态。iOS 13–17 用 `disclosureAccessibilityValue` 朗读当前状态，宿主随展开集合更新文字。实际操作见 [ElementsCatalog 提醒频率](Examples/ElementsCatalog/README.md#分组单选列表)。

## UIKit 列表页面

在独立列表的 `viewDidLoad` 中调用 `SXXWSystemElements.applyListPage(to: self)`。它采用系统分组底色和行内标题，清除当前导航项标准、滚动边缘、紧凑及紧凑滚动边缘的底色与阴影。iOS 26 起沿用系统 Liquid Glass 导航控件和滚动边缘，低版本让内容从栏下方开始。宿主创建 `OptionsPage()`，页面从[窗口](#接入与所有权)继承主题，配置列表后再应用页面角色。标题、按钮、搜索、刷新、选择及数据由宿主管理。

```swift
import UIKit
import SXXWElementsUIKit

final class OptionsPage: SXXWThemeViewController {
    let table = SXXWSystemElements.groupedList(estimatedRowHeight: 56)

    override func viewDidLoad() {
        super.viewDidLoad()
        SXXWSystemElements.applyListPage(to: self)
        table.frame = view.bounds
        table.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(table)
        refreshTheme()
    }

    override func applyTheme(_ resolved: SXXWResolvedTheme) {
        super.applyTheme(resolved)
        table.backgroundColor = resolved.color(.backgroundPage)
        table.separatorColor = resolved.color(.borderPrimary)
    }
}
```

- 已有 `UITableViewController(style: .insetGrouped)` 时，调用 `configureGroupedList(tableView)`。两种接入均使用自动行高、系统分隔线和原生圆角。
- iOS 14 起用 `listContent(for: cell)` 取得支持换行的系统行配置，再设置标题、说明和图标。
- 自绘卡片用 `configureCardList(tableView, estimatedRowHeight: 110)`，保留传入表的分组和标题吸附行为，宿主处理卡片间距。地图内嵌表可单独选用表格配置，页面外观由所在容器控制。

## 接入与所有权

按 [App 主题接入](../docs/app-theme.md)在 App 入口创建并持有一次 `AppAppearance`。每个窗口用 `appearance.install(in: window)` 挂载同一份主题。示例将品牌色集中在入口，页面背景由基类应用，标题与按钮常态背景取同一个品牌角色。不同 App 可选择自己的值。从 `v0.0.5` 起，以下示例可以省略主题参数。

```swift
import UIKit
import SXXWElementsUIKit

@MainActor
final class AppAppearance {
    let theme: SXXWUIKitTheme

    init() throws {
        let style = try SXXWThemeOverrides.empty
            .withColor(.brandDefaultDim, SXXWColor(hex: "#6044A8"))
            .withColor(.contentInverse, SXXWColor(hex: "#FFFFFF"))
            .withScalar("radius.button", 12)
        let configuration = try SXXWSystemTheme.configuration(
            tint: UIColor(SXXWColor(hex: "#7755CC")), onTint: .white, style: style
        )
        theme = SXXWUIKitTheme(configuration: configuration)
    }

    func install(in window: UIWindow) {
        window.sxxwTheme = theme
        window.rootViewController = SettingsPage()
    }

    func select(_ next: SXXWThemeConfiguration) throws {
        try theme.controller.update(next.withMode(theme.controller.configuration.mode))
    }
}

final class SettingsPage: SXXWThemeViewController {
    private let heading = UILabel()
    private let button = SXXWButton("切换明暗")

    override func viewDidLoad() {
        super.viewDidLoad()
        heading.text = "外观"
        button.onPress = { [weak self] in
            guard let self else { return }
            let dark = self.theme.resolve(for: self.traitCollection).appearance == .dark
            do { try self.theme.controller.setMode(dark ? .light : .dark) }
            catch { self.heading.text = error.localizedDescription }
        }
        let stack = UIStackView(arrangedSubviews: [heading, button])
        stack.axis = .vertical
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    override func applyTheme(_ resolved: SXXWResolvedTheme) {
        super.applyTheme(resolved)
        heading.font = resolved.font(.headlineSmall)
        heading.textColor = resolved.color(.brandDefault)
    }
}
```

SwiftUI 的根或新建的 `UIHostingController` 使用 `SXXWThemeScope(theme: appearance.theme) { AppearanceAction(toggle: toggle) }`。其中 `toggle` 为宿主的切换动作。子页面和 Elements 封装默认读取最近的作用域。自有 SwiftUI 页面需要根据主题绘制时，通过 `@EnvironmentObject var theme: SXXWUIKitTheme` 观察。

```swift
import SwiftUI
import SXXWElementsSwiftUI

struct AppearanceAction: View {
    let toggle: () -> Void

    var body: some View {
        SXXWButtonView("切换明暗", action: toggle)
    }
}
```

主题更新使用已有 `theme.controller`，组件监听该控制器并按当前 traits 更新。换肤调用 `appearance.select(next)`，它保留当前明暗偏好。替换容器上的主题实例时，已挂载的继承项会重新绑定。宿主负责文案、值、错误与操作。输入框等编辑对象创建一次，换肤时保留内容、光标和焦点。

```swift
let input = SXXWInput(label: "姓名", placeholder: "请输入")
input.showsClearButton = true
input.clearAccessibleName = "清除姓名"
input.onTextChanged = { value in /* 宿主更新自己的值 */ }
```

### 局部预览与恢复

- UIKit 的普通容器设置 `container.sxxwTheme = preview`，清除用 `container.sxxwTheme = nil`。页面和 Elements 支持显式 `theme:`，也可在运行时调用 `setTheme(preview)` 固定实例，调用 `inheritTheme()` 恢复继承。尚未接入任何作用域时使用独立默认值。离屏测量如需提前使用特定主题，可在测量容器安装同一主题。
- SwiftUI 的 `SXXWButtonView("预览", theme: preview, action: show)` 只覆盖这个按钮。传 `nil` 恢复继承。多控件预览可嵌套 `SXXWThemeScope`。
- 外部内容视图若希望跟随 Card、Dialog、Sheet 或 Popup，创建时省略 `theme:`。显式传入的内容主题会保留。旧接法中与父级传了同一实例的控件继续观察该实例。迁移时删掉多余的 `theme:` 可让它们跟随父级更换实例。

## UIKit 页面组件

以下接口使用 [`v0.0.5` 提供的系统样式](README.md#uikit-系统样式)，按需接入已有页面。宿主保留布局、文案和任务状态。

```swift
import UIKit
import SXXWElementsUIKit

// 加入页面后继承所在作用域。
let empty = SXXWSystemElements.emptyLabel()
empty.text = "暂无内容"
let messageCard = SXXWSystemElements.card(content: empty)
let nativeSwitch = SXXWSystemElements.toggle()

let tag = SXXWPaddedLabel()
tag.text = "已收藏"
// 在 applyTheme(_:) 中用当前 resolved 更新 empty 和 tag 的样式。

let swatch = SXXWColorSwatch()
swatch.backgroundColor = .systemIndigo
swatch.border = .selected()

let loading = SXXWLoadingPill(displayDelay: 0.25)
loading.message = "正在加载"
// 任务结束或取消时设置 loading.message = nil。
```

- `card(content:theme:)` 将内容嵌入带 14 点内边距的 `SXXWCard`，背景和圆角跟随宿主主题。省略主题的卡片和开关优先继承，脱离作用域时保留独立系统样式。
- `toggle(theme:)` 返回原生 `UISwitch`，开启时使用主题的 `switchOnTrack`。更换配色保留开关状态。
- `applyCard(to:backgroundColor:)`、`emptyLabel()` 和 `applyPillStyle` 使用系统预设，不观察 App 配置。宿主在 `applyTheme(_:)` 中重设相关属性，例如 `empty.textColor = resolved.color(.contentSecondary)`、`empty.font = resolved.font(.bodySmall)`、`tag.applyPillStyle(tint: resolved.color(.brandDefault))`。需要图标和重试按钮时可用 `SXXWStateView`。
- `SXXWPaddedLabel` 默认只加内边距。`applyPillStyle()` 设置中性样式，传入 `tint` 可强调标签。允许换行时设置 `numberOfLines = 0`，用 `fittingSize(maxWidth:)` 按含内边距的总宽度测量。
- `SXXWColorSwatch` 通过 `backgroundColor` 接收示例颜色。`border` 支持 `.none`、`.outline()`、`.selected()`，后两种可指定动态颜色。边框随外观刷新，宿主负责尺寸、点击和无障碍说明。
- `SXXWLoadingPill` 初始隐藏，设置 `message` 后默认立即显示，可用 `displayDelay` 指定等待秒数。更新文案不重计延迟，设为 `nil` 会取消等待或收起胶囊。宿主约束位置和最大宽度，文字按可用宽度换行。胶囊复用 `SXXWGlassSurface` 和 `SXXWProgress`，允许触摸下层内容。

### 浮动操作

浮动操作栏使用一层 `SXXWGlassSurface`，独立按钮使用 `glassButton(prominent:)`。分组内容沿用卡片背景，系统导航栏保留原生材质，避免重复叠加玻璃。原生玻璃效果需要 Swift 6.2 及以上编译器和 iOS 26 及以上系统。

```swift
let bar = SXXWGlassSurface(cornerRadius: 16)
let filter = UIButton(type: .system)
filter.setTitle("筛选", for: .normal)
bar.contentView.addSubview(filter) // 由宿主在 contentView 内布局。

// 独立放在操作栏外。
if #available(iOS 15, *) {
    var config = SXXWSystemElements.glassButton(prominent: true)
    config.title = "完成"
    let done = UIButton(configuration: config)
}
```

`SXXWGlassSurface` 继承 `UIVisualEffectView`，默认圆角为 0。`materialMode` 默认 `.automatic`，优先使用 `.regular` Liquid Glass，可用 `glassTint` 着色。原生玻璃不可用或选择 `.compatible` 时使用 `fallback`，默认 `.systemThinMaterial`。开启“降低透明度”或选择 `.opaque` 时使用 `opaqueColor`，默认 `.secondarySystemBackground`。

`glassButton(prominent:)` 从 iOS 15 起返回 `UIButton.Configuration`。默认使用 `.glass()`，传入 `true` 时使用 `.prominentGlass()`。原生玻璃不可用时分别回退到 `.tinted()` 和 `.filled()`。

### 原生 Sheet 背景

从 `v0.0.7` 起，iOS 15 及以上的宿主可在设置 `.pageSheet` 后、调用 `present` 前，将 `UISheetPresentationController` 传给 `SXXWSystemElements.applySheetBackground(to:)`。如果呈现的是导航控制器，整个导航栈共用一层背景。

```swift
import UIKit
import SXXWElementsUIKit

@available(iOS 15.0, *)
@MainActor
func presentOptions(_ page: UITableViewController, from presenter: UIViewController) {
    let navigation = UINavigationController(rootViewController: page)
    navigation.modalPresentationStyle = .pageSheet
    page.tableView.backgroundColor = .clear
    if let sheet = navigation.sheetPresentationController {
        sheet.detents = [.medium(), .large()]
        sheet.prefersGrabberVisible = true
        SXXWSystemElements.applySheetBackground(to: sheet)
    }
    presenter.present(navigation, animated: true)
}
```

容器底层复用一层 `SXXWGlassSurface`。iOS 26 起使用 Liquid Glass，底色随系统深浅模式切换。从 `v0.0.9` 起，底色的不透明度为 50%。旧系统使用 `.systemMaterial` 毛玻璃。开启“降低透明度”时切换为实色分组背景。重复调用不会叠加材质。

导航栈中的每页及其表格都要保持背景透明，刷新主题时也要保留这一设置。分组卡片保留实色，子页面无需再铺玻璃。面板高度、拖动、关闭及页面跳转仍由宿主和 UIKit 管理。

## P1 公开入口

下列 P1 控件均由 UIKit 绘制并处理交互。SwiftUI 保留同一原生对象并适配 Binding 与环境。运行覆盖见 [Swift P1 验收记录](P1_VALIDATION.md)。

| 能力 | UIKit | SwiftUI |
| --- | --- | --- |
| 单选 / 分组 | `SXXWRadio`、`SXXWRadioGroup<Value>` | `SXXWRadioView`、`SXXWRadioGroupView<Value>` |
| 三态选择 | `SXXWMixedCheckbox`、`SXXWCheckboxState` | `SXXWMixedCheckboxView` |
| 单值滑杆 | `SXXWSlider`、`SXXWSliderConfiguration` | `SXXWSliderView` |
| 双端时间滑块 | `SXXWTimeRangeSlider` | `SXXWTimeRangeSliderView` |
| 规范数字串 / 输入对 | `SXXWNumberInput`、`SXXWInputNumberFormat`、`SXXWInputPair` | `SXXWNumberInputView`、`SXXWInputPairView` |
| 日历与日期面板 | `SXXWDateCalendar`、`SXXWDatePicker`、`SXXWDateRangePicker` | `SXXWDateCalendarView`、`SXXWDateRangeCalendarView`、`SXXWDatePickerView`、`SXXWDateRangePickerView` |
| [受控月历](#受控月历) | `SXXWMonthGrid` | `SXXWMonthGridView` |
| 锚定弹层 / 文字提示 | `SXXWPopupController<Value>`、`SXXWPopupButton<Value>`、`SXXWTooltip` | `SXXWPopupButtonView<Value,Content>`、`SXXWTooltipView` |
| 确定或不定进度 / 独立通知角标 | `SXXWValueProgress`、`SXXWCountBadge` | `SXXWValueProgressView`、`SXXWCountBadgeView` |

P0 `SXXWCheckbox` 的 Bool API 与 `SXXWBadge` 的状态标签 API 保留。新三态依次 `unchecked → checked → mixed → unchecked`。Radio 失配不选首项、禁用项不响应，重选单独报告。

```swift
@State private var selected: Int? = 1
@State private var state = SXXWCheckboxState.mixed
@State private var slider = 3.0
@State private var number = "1234.50"
@State private var date: SXXWCivilDate? = try! .init(key: "2026-12-03")

SXXWRadioGroupView(options: [.init(1,title: "选项一"),.init(2,title: "选项二")],
                   value: $selected)
SXXWMixedCheckboxView("三态选项",value: $state)
SXXWSliderView(value: $slider,
              configuration: try! .init(minimum: 0,maximum: 10,step: 3),
              accessibleName: "示例滑杆")
SXXWNumberInputView(text: $number,label: "规范数字串")
SXXWDatePickerView(value: $date,initialMonth: try! .init(key: "2026-12-01"),
                  placeholder: "选择日期",confirmTitle: "确认",cancelTitle: "取消",
                  weekdayLabels: ["一","二","三","四","五","六","日"])
```

数字输入的可选 `actionImage: UIImage? = nil` 只调整原 action 的图标样式；`actionTitle` 保留文字回退及可访问名称，原 `onAction`、编辑器和格式化流程不变。例如：

```swift
SXXWNumberInputView(text: $number,label: "规范数字串",
                    actionTitle: "填入示例",actionImage: UIImage(systemName: "ellipsis"),
                    onAction: { number = "9876543.2100" })
```

日期接入通常使用上面的 `SXXWDatePickerView`（区间用 `SXXWDateRangePickerView`）。示例的程序开关动画通过私有宿主适配同一个 UIKit picker，拆卸时取消呈现；没有另建日历实现或扩展公开呈现 API。

Slider 默认连续，step 可选；非法配置和非有限值抛错，有限值显示时夹取并吸附到 `min+n×step` 与 max，等距选较大值。宿主仍持有原值。指针预览只在当前手势有效：start 用初始宿主规范值，change/end/cancel 用请求值；cancel 不追加 end，配置失效与卸载静默。SwiftUI 写 Binding 后回读宿主，拒绝 setter 不留下假提交。键盘与 VoiceOver 沿相邻网格移动，包含最后一个规则格点和独立的最大端点。

`SXXWCivilDate` 是不带时间与时区的严格 Gregorian 日期，范围 0001…9999；key 为 `yyyy-MM-dd`，公开 ordinal 从 1 开始。`SXXWDateConstraints` 传递 min/max 与禁用日期集合；不能跨禁用日组成区间。日历与面板共用同一 UIKit 主体，点击只改 draft，确认才请求宿主；取消恢复已提交值。`onDraftChanged` 只报告实际草稿变化。倒序第二日与跨禁用日会重设 anchor。相同值换肤保留 draft，宿主新值重置 draft，新约束使 draft 失效时禁用确认。`SXXWDatePicker.dateConstraints` / `SXXWDateRangePicker.dateConstraints` 可在原面板打开时更新。

数字输入保持字符串精度及 `-`、`.`、`-.`、尾小数点和零；不转换金额或浮点数。规范串使用点，分组只影响显示。光标紧邻分组符右侧时，第一次退格把光标移到分组符左侧，下一次退格删除前一位数字。分隔符必须不同、非数字非负号、单个非代理 UTF-16 码元；负号只接受原串去分组后的索引 0。组合输入提交前不重格式化，`setText` 在 marked text 时返回 false，调用方待提交后重试。换分隔符用旧规则映射原选区再套新规则。基础 formatter 提供方向性的 base/extent 映射；UIKit 的可选 selectionAffinity 只在运行时支持时读写。输入对宽度为 240 + 8 + 96，窄屏整项换行，编辑对象不重建。SwiftUI 两个绑定独立回读宿主值，宿主可以拒绝或改写单项编辑。UIKit 的 `sizeThatFits` 与 required-width `systemLayoutSizeFitting` 均按提议宽度返回自然高度。

Popup 使用触发器所属 presenter 和窗口，不查找全局顶层；按内容测量、翻转、滚动、键盘与安全区放置，Esc/外点/卸载带明确原因结束。`show()` 返回能否呈现，`activePopup?.finish(.value(value))` 只在面板实际移除后交付一次值；保留同一 content 实例。Tooltip 与 Popup 共用锚定呈现，提示没有模态 alert 语义。日期面板使用独立 160/120ms 配方，普通 Popup 直接出现/消失。

Progress `nil` 表示不定、有限值夹取 0…1、非有限值拒绝；减少动态效果保留可见静态状态。CountBadge 的 count 必须非负，cap 默认 99 且大于 0；默认隐藏零，dot 使用独立模式与非空可访问名称。

实际验证与限制见 [Swift P1验收记录](P1_VALIDATION.md)。

### 双端时间滑块

`v0.0.10` 起可用。宿主将开始和结束位置换算成相对同一原点的整秒偏移。时间轴从左向右递增，可拖动两端调整时间，拖住中间平移选区。手柄靠近时上下错开，VoiceOver 可分别增减。时区、自然日长度、结束边界是否包含在内均由宿主处理。

```swift
import SXXWElementsUIKit

let slider = SXXWTimeRangeSlider(startLabel: "开始时间", endLabel: "结束时间")
slider.configure(duration: 86400, selection: 30600...63900, step: 60)
slider.labels = ["00", "06", "12", "18", "24"]
slider.distribution = [2, 6, 13, 27, 9, 5, 20, 8]
slider.valueFormatter = { String(format: "%02d:%02d", $0 / 3600, $0 / 60 % 60) }
slider.onValueChanged = { [weak slider] range in slider?.setSelection(range) }
```

- `duration` 是实际时长，上例为 24 小时。每次移动按 `step` 秒增减，切换到秒级时传 1。`minimumSpan` 默认 0，允许两个手柄重合。程序赋值会约束到合法范围，保留原精度且不触发用户事件。
- `onValueChanged` 报告拖动和无障碍请求。宿主接受变更时用 `setSelection(_:)` 回写。释放或取消后显示最近一次回写的值，`onEnd` 和 `onCancel` 互斥。更改刻度、禁用、退到后台或卸载会静默停止手势。
- `labels` 等距排列，`distribution` 为空则隐藏分布柱。数组按相等时间间隔分组，最后一组不足一个间隔时，`lastBinFraction` 传实际时长与间隔的比值，例如 23 小时按 6 小时分组，用四个数并传 `5.0 / 6`。提供 `onBarTap` 后，轻点返回从 0 开始的分组下标并保留选区。

SwiftUI 用 `Binding` 保存选区。完整双宿主示例在 [ElementsCatalog 滑杆页](Examples/ElementsCatalog/Sources/P1Catalog.swift)。

```swift
@State private var times = 30600...63900

var body: some View {
    SXXWTimeRangeSliderView(duration: 86400, selection: $times, step: 60,
                            startLabel: "开始时间", endLabel: "结束时间",
                            distribution: [2, 6, 13, 27, 9, 5, 20, 8],
                            labels: ["00", "06", "12", "18", "24"])
}
```

### 受控月历

需要在同一页面展示每日标记、点选日期或左右滑动翻月时，可以使用 `SXXWMonthGrid`。宿主提供月份标题和图例。月历保留六行日期，五周和六周的月份共用同一高度。UIKit 和 SwiftUI 共用日期按钮、选中动效和跟手翻页。

```swift
let month = try SXXWCivilDate(key: "2026-12-01")
let days = (1...SXXWCivilDate.days(in: month.month, year: month.year)).map { day in
    SXXWMonthGrid.Day(title: String(day), marker: day == 3 ? .dot : .none,
                      isEnabled: day != 10, accessibilityLabel: "2026年12月\(day)日",
                      accessibilityValue: day == 3 ? "已完成" : nil)
}
let page = SXXWMonthGrid.Page(month: month, firstWeekday: 2,
                              weekdayLabels: ["一", "二", "三", "四", "五", "六", "日"],
                              days: days, selectedDay: 3)
let grid = SXXWMonthGrid()
grid.update(page)
grid.onSelect = { [weak grid] day in grid?.select(day: day, animated: true) }
```

- `firstWeekday` 使用 Foundation 编号，周日为 1、周一为 2。`weekdayLabels` 从选定周首开始提供七项。RTL 由控件镜像，调用方保持原顺序。
- `days` 从 1 日排到月末，每日提供一项。宿主选择 `.none`、`.dot`、`.ring`、`.ellipsis` 或 `.hexagon` 并提供对应的无障碍文案。`selectedDay` 从 1 开始，传 `nil` 可取消高亮。
- `onSelect` 只报告可用且尚未选中的日期。`onPage` 传入上月 `-1` 或下月 `+1`。宿主通过 `update(_:previous:next:animated:)` 提交页面，或用 `select(day:animated:)` 仅更新选中日。没有提供相邻页的方向不可翻动。程序更新不会触发这两个回调。

月历从宿主主题读取选中背景 `datePickerEndpoint`、选中前景 `datePickerEndpointForeground` 和未选中六边形底色 `datePickerRange`。星期、普通日期与六边形标记日期分别使用 `bodySmall`、`bodyLarge`、`titleMedium`。当前月与翻页预览共用同一套样式。仅局部需要不同颜色时才传 `tintColor` 或 `selectedTitleColor`，设回 `nil` 即恢复组件主题。

SwiftUI 月历优先使用显式传入的 `theme`，其次继承最近的 `SXXWThemeScope`，两者都没有时保留自己的默认主题。不同容器的主题相互独立。宿主状态变化时传入新的页面，用 `.disabled(_:)` 禁用整个网格。完整的跨年翻页及宿主拒绝更新示例见 [ElementsCatalog](Examples/ElementsCatalog/Sources/P1Catalog.swift)。

```swift
SXXWThemeScope(theme: theme) {
    SXXWMonthGridView(page: calendar.current, previous: calendar.previous, next: calendar.next,
                      onSelect: { calendar.select($0) }, onPage: { calendar.move($0) })
}
```

## P0 公开入口

| 能力 | UIKit | SwiftUI 适配 |
| --- | --- | --- |
| 按钮 / 图标按钮 | `SXXWButton`、`SXXWIconButton` | `SXXWButtonView`、`SXXWIconButtonView` |
| 标准 / 搜索 / 安全输入 | `SXXWInput`、`SXXWSearchInput`、`SXXWSecureInput` | `SXXWInputView`、`SXXWSearchInputView`、`SXXWSecureInputView` |
| 选择 / 开关 / 分段 | `SXXWCheckbox`、`SXXWSwitch`、`SXXWSegmented<Value>` | `SXXWCheckboxView`、`SXXWSwitchView`、`SXXWSegmentedView<Value>` |
| 卡片 / 状态标签 / 分隔 | `SXXWCard`、`SXXWBadge`、`SXXWDivider` | `SXXWCardView`、`SXXWBadgeView`、`SXXWDividerView` |
| 空态 / 错误 / 加载 | `SXXWEmpty`、`SXXWStateView`、`SXXWProgress` | `SXXWStateElementView`、`SXXWProgressView` |
| 骨架 | `SXXWSkeleton`、`SXXWSkeletonView` | `SXXWSkeletonBlockView`、`SXXWSkeletonContentView` |
| 对话框 / 底部与选项面板 | `SXXWDialogController<Value>`、`SXXWSheetController<Value>`、`SXXWChoiceSheetController<Value>` | 同一个 `SXXWModalHost<Value>`，factory 选择 UIKit controller，update 修改同一实例 |
| 菜单 | `SXXWMenu<Value>`、`SXXWMenuButton<Value>` | `SXXWMenuView<Value>` |
| 顶部 / 标签栏 | `SXXWAppBar`、`SXXWTabBar<Value>` | `SXXWAppBarView`、`SXXWTabBarView<Value>` |
| 原生导航栏样式 | `SXXWNavigationBarStyle` | `sxxwNavigationBarStyle(_:)` |
| 原生主底栏 | `SXXWMainTabBarController<ID>`、`SXXWMainTab<ID>` | `SXXWMainTabView<ID, Page>` |
| 独立玻璃栏兼容入口 | `SXXWLiquidGlassTabBar`、`SXXWLiquidGlassTab` | `SXXWLiquidGlassTabBarView` |
| 蒙层 / 局部层级 | `SXXWOverlay`、`SXXWLayers` | `SXXWOverlayView`、`SXXWLayerStackView` |

`SXXWUIKitElement(make: { SXXWBadge("新") })` 和 `SXXWThemedController(make: { SettingsPage() })` 支持无参工厂。`SXXWModalHost` 的工厂可以只接收展示结果回调，例如 `make: { result in SXXWDialogController(title: "编辑", content: SXXWInput(), onResult: result) }`。需要提前测量时也可沿用接收当前主题的工厂。内容 factory 对稳定 SwiftUI 身份只运行一次，update 闭包更新原对象；不要在 update 中替换用户正在编辑的内容。

## 样式与参考适配

Button 提供 filled、tonal、outlined、text；未指定 size 时消费 control.height、labelLarge（标准14/400）、radius.button 和 spacing.base。显式尺寸的视觉高度 28/32/36/40/48，分别对应 padding 8/12/12/16/20、字体 12/12/14/14/16、圆角 4/4/8/8/12、图标 12/12/14/16/20；28…40 使用 body 字重400，48 使用 heading 字重500（均可由 theme 覆盖）。视觉面居中在至少 44pt 的实际触控区域；大字号允许自然增长。字体由既有 theme resolver 与 Dynamic Type 解析，间距读取对应 `spacing.sN`，不另做字体或可变轴解析。

显式 `fillColor`、`foregroundColor`、`font`、`cornerRadius` 在默认 recipe 后应用。Button/Input/Card 的 `configureStyle(view, resolvedTheme)` 是最终样式钩子，在每次换肤后重用；SwiftUI 分别通过 `style` 透传同一钩子。钩子修改原生样式，不能在其中递归修改会触发 refresh 的控件配置。

```swift
button.configureStyle = { control, resolved in
    control.titleLabel.font = resolved.font(.bodyLarge)
}
input.configureStyle = { control, _ in
    control.inputContainer.layer.cornerRadius = 10
}
```

优先级为：显式最终样式钩子 → 显式控件样式属性 → 尺寸 recipe / 最近 theme 配置 → 标准 theme 值。禁用和 loading 阻止激活；outlined/text 在禁用或加载时保持透明底。IconButton 默认前景为 contentPrimary，内容 padding8，触控区仍至少44pt。图标按钮必须有非空可访问名称；iOS 15 起使用系统 tooltip interaction，iOS 13/14 保留可访问提示。

Input 当前明确为单行原生编辑，主体行最小 44pt，参考的 40px 视觉在此采用移动原生触控适配；不要据此声称逐像素相同。Search 不自动 trim、防抖或发请求。`setText` 是无用户事件的外部同步，组合输入期间返回 false，宿主应在组合结束后重试最新值。`setSecure` 同样保护 marked text、原文本、焦点与选区。默认圆角暗色8/亮色4；暗色正常描边、焦点与错误优先级从既有主题角色消费，显式 radius.input 与最终样式钩子可覆盖。label/helper与主体间隔8pt，左右内容留白12pt；clear仅在可编辑、聚焦且非空时出现。只读禁止编辑和清除/显隐动作，仍可选择与复制；disabled 禁止编辑及附属操作。前后缀通过 `leadingView`/`trailingView` 显式组合。

Checkbox 标签采用 bodySmall，标签与方框由一个控件处理点击。Switch 轨道保持 md40×24 / sm28×16、滑块18/12、inset3/2，不整体缩放 `UISwitch`；物理左关右开。两者外部赋值不会触发用户回调。Segmented 为 sm/md × brand/neutral/ghost，默认12/500并保留宿主字体，继续通过既有UIKit resolver消费基础字体覆盖；可用小尺寸视觉位于独立最小触控区内。Switch/Segmented 复现参考的220ms spring、thumb挤压与共享指示块滑动/伸缩；Checkbox、输入、标签栏、按钮、骨架和各类弹层使用各自参考配方，见[动画说明](MOTION.md)。

Card 默认无边框，UIKit 的 `showsBorder` 与 SwiftUI 同名参数可显式开启边框；最终样式钩子继续优先。Segmented 轨道消费 segmentedOutline，未选项 hover 前景分别消费普通/ghost 角色。

所有泛型选项保留 `Hashable` 原值。重复值在正式构建也拒绝；空列表有效并收起；当前值缺失不擅自选择首项。`onValueChanged` 只报告用户新选择，`onReselect` 单独报告重选。AppBar 不拥有导航栈，TabBar 不创建内容页。TabBar 默认 `isScrollable=true`、`showDivider=true`，没有额外项间距；图标与标签使用相同状态色，内容间距16h/8v。可切换等宽布局；禁用时选中线使用禁用角色。

## 原生导航栏样式

`SXXWNavigationBarStyle` 为现有系统导航栏提供 `.inline` 和 `.large` 标题样式。页面继续提供标题、系统工具栏操作与导航路由。背景、玻璃及滚动边缘效果采用系统默认。

UIKit 可以通过 `SXXWNavigationBarStyle.inline.apply(to: navigationItem, in: navigationBar)` 配置单页。SwiftUI 从 iOS 14 起可在现有导航栈的页面上使用 `.sxxwNavigationBarStyle(.inline)`。Memoria 的纪念日首页与事件详情、Harbor 的资源库首页与演示合集使用这一样式。

## 原生主底栏

UIKit 和 SwiftUI 均使用 `SXXWMainTabBarController`，由系统 `UITabBarController` 管理布局、安全区与交互。iOS 26 起采用系统 Liquid Glass，iPhone 的底栏浮于页面上方。早期支持版本沿用各自的原生外观，iPad 栏的位置随平台及尺寸类别适配。通透度、阴影和选中样式由系统控制。

每个宿主提供 1–5 个目的地，包含稳定 ID、本地化标题及页面。普通图标、选中图标和无障碍标识均为可选项。接入参考 Memoria 的枚举与动态显示，以及 Harbor 的有序目的地、稳定标识和每页独立的导航状态。库示例独立编写页面，图标选自 SF Symbols。

```swift
import UIKit
import SXXWElementsUIKit

enum MainSection: CaseIterable {
    case home, profile

    @MainActor var tab: SXXWMainTab<MainSection> {
        switch self {
        case .home:
            return .init(id: self, title: "首页", image: UIImage(systemName: "house"),
                         accessibilityIdentifier: "mainTab.home")
        case .profile:
            return .init(id: self, title: "我的", image: UIImage(systemName: "person"),
                         accessibilityIdentifier: "mainTab.profile")
        }
    }
}

@MainActor
func makeMainTabs(home: UIViewController, profile: UIViewController) throws
    -> SXXWMainTabBarController<MainSection> {
    try .init(tabs: [(tab: MainSection.home.tab, page: home),
                     (tab: MainSection.profile.tab, page: profile)], selectedID: .home)
}
```

UIKit 的 `selectedID` 提供当前值。`select(_:)` 程序化切换，ID 不存在时返回 `false`。`onSelectionRequested` 在用户点击或重选时回调，返回 `false` 保留当前页。`setTabs(_:selectedID:)` 在更新之前校验 ID、标题、控制器与选中项。继续使用同一个页面控制器以保留其状态。

```swift
import SwiftUI
import SXXWElementsSwiftUI

@MainActor
struct MainView: View {
    @State private var selection = MainSection.home

    var body: some View {
        SXXWMainTabView(tabs: MainSection.allCases.map(\.tab), selection: $selection) { section in
            switch section {
            case .home: Text("首页内容")
            case .profile: Text("我的内容")
            }
        }
    }
}
```

SwiftUI 为每个持续可见的 ID 保留页面宿主。点击和重选写入 `Binding`，`onSelected` 报告用户请求，随后回读宿主确认结果。宿主拒绝写入时保留已提交页。程序更新不触发 `onSelected`。若当前 ID 暂时不可见，显示列表首项且保留原 Binding 值，该 ID 恢复显示时可还原选择。需要跨移除保留的页面状态由宿主持有。

主底栏为各页面恢复同一份主题环境和 `EnvironmentObject`，向页面传递 `locale`、`layoutDirection`、`sxxwTheme`、`sxxwReducedMotion` 和启用状态。其他自定义环境对象及 SwiftData 容器应在页面构建闭包中显式注入。

## 独立玻璃栏兼容入口

已有使用 `ALiquidGlassTabBar` 样式的宿主可继续接入 `SXXWLiquidGlassTabBar`。该独立视图呈现标签和自绘指示器，页面由宿主承载。宿主传入图标、标签与选中索引，通过 `onSelected` 接收用户请求和重选。程序更新不报告。校验非空 tabs、有效索引和非空可访问名称，`setTabs(_:selectedIndex:)` 原子校验后更新。

```swift
SXXWLiquidGlassTabBarView(
    tabs: [
        SXXWLiquidGlassTab(icon: UIImage(systemName: "house")!, label: "首页",
                           selectedIcon: UIImage(systemName: "house.fill")),
        SXXWLiquidGlassTab(icon: UIImage(systemName: "person")!, label: "我的",
                           selectedIcon: UIImage(systemName: "person.fill"))
    ],
    selectedIndex: $selectedIndex
)
```

标准栏体高 64pt，左右和顶部留白 20pt，底部留白 4pt，总高 88pt。宿主可读取 `horizontalPadding`、`verticalPadding`（顶部）和 `bottomPadding` 对齐自己的内容。UIKit 和 SwiftUI 共用随 Dynamic Type 变化的实际高度，`extent` 为标准高度。图标为 24pt，标签默认 11pt。可选的 `selectedIcon` 在已选项变更时随指示器同步交叉淡化。省略时沿用 `icon`。

按压时指示器横向扩张 12pt、纵向扩张 8pt，内容最多放大到 1.15 倍，放大程度取决于按压和指示器距离。滑动从当前绘制位置和速度续接，拖动时即时预览。抬手以最终触点判断最近项，系统未提供有效触点时沿用最后一次拖动位置。距最后移动超过 40ms 时按最近项结束，快速释放根据最后两次有效采样判断是否再移动一项。胶囊或图标朝选中项出现可见变化后，SwiftUI 包装在下一次刷新时写入 Binding 并回读宿主确认值。交付前的连续请求以最后一个为准，Binding 拒绝更新时指示器返回已提交项。UIKit 宿主可用 `presentSelection(_:onFirstFrame:)` 采用相同的交付时机，并在回调内通过 `selectedIndex` 提交选择。开启「减少动态效果」时直接绘出目标状态再交付。宿主取消、进入后台或卸载时清除待交付的请求。

`.automatic` 在编译器支持且 iOS 26 起使用 Clear Liquid Glass 底板，底板按明暗模式使用透明度为 0.28 的黑或白色，选中指示器使用半透明填色。开启系统「增强对比度」时使用常规玻璃底板。旧系统和 `.compatible` 采用 `.systemThinMaterial`。`.opaque`、系统「降低透明度」或 `reduceTransparency=true` 使用不透明主题底色。主题提供基础色、文字色和选中色。可用 `isActive=false` 暂停仍挂载但被宿主隐藏的底栏。SwiftUI 复用 UIKit 的材质、交互和减少动态效果处理。

## 呈现、取消与焦点

Dialog/Sheet 的 `finish(.value(value))` 和 `cancel(reason)` 共用一次性交付通道。取消原因有 cancelButton、backdrop、escape、programmatic、hostRemoved；gesture 枚举供平台回调使用，当前自定义 overFullScreen 对话框没有原生下滑关闭手势，不将其称为已支持交互。异步操作由宿主执行，添加 action 不会自动关闭。

`onCloseRequested` 存在时仅报告关闭请求，由宿主显式调用 finish/cancel；库不再次关闭。正文可滚动，iOS 13 兼容的键盘 frame 通知调整可用区域，保留操作区可达。可给 `restoresFocusTo` 传入弱触发视图；完成关闭后只恢复仍挂载、可用的触发点，触发点已卸载时由宿主选择后续焦点。

带标签的 MenuButton 使用 inputFill、border.primary的1pt描边、menu圆角、14pt正文与尾部箭头；空/全禁用列表使其外观和可访问性也处于禁用状态。Menu 必须提供当前 presenter 与同窗口的 anchor，空/全禁用列表不打开。库自身的 UIKit 锚定面板按安全区上下翻转，支持 RTL、长列表滚动、Escape 和辅助功能退出，列表文字、按钮继续消费 theme。300ms 分阶段展开/退出由同一时钟驱动；选择在退出且原生移除后交付，取消不触发选择。重复触发不能覆盖仍在呈现/退出的菜单回调。局部 Overlay 只报告背景点击，不自行关闭；Layers 的层级仅作用于自身容器。

SwiftUI `SXXWModalHost` 通过同一 UIKit presenter 执行，不使用第二套 SwiftUI sheet。初始 true 在宿主进入窗口后呈现；当前 callback 随 update 刷新；拆卸不写回旧 Binding，但仍向此次结果等待者交付一次 hostRemoved。已有弹层跟随作用域更新，方向和 disabled 环境传给底层控件。

## 骨架与减少动画

`SXXWSkeletonView` 明确采用保留内容实例模式：loading 时内容退出布局、结束编辑并隔离点击/可访问性，完成后重新挂载同一实例并恢复进入 loading 前的交互标记。同值赋值不重新捕获或恢复标记，保留宿主在非 loading 阶段设置的交互与可访问性状态。与参考库卸载内容的行为不同。需要保留的文本与业务值仍由宿主拥有，不承诺自动恢复此前键盘焦点。

SkeletonView 内的 block 共用一个 1.4s 横向shimmer时钟，独立块挂载窗口时运行自己的时钟；加载完成用180ms交叉淡入同一内容实例。离开窗口、应用后台、停止加载或系统减少动态效果时停止。Progress 同样在移出窗口/后台/减少动态效果时静态展示，不显示虚构比例，也不推断任务完成。

完整示例、原生运行与剩余边界见 [ElementsCatalog](Examples/ElementsCatalog/README.md)。P1通用控件已实现；交易组件与 route 未实现。
