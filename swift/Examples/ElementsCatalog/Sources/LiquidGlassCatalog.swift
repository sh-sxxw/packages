import UIKit
import SwiftUI
import SXXWElementsSwiftUI

private enum GlassCatalogTab: String, CaseIterable {
    case home, discover, activity, profile

    var title: String {
        switch self {
        case .home: return "首页"
        case .discover: return "发现"
        case .activity: return "动态"
        case .profile: return "我的"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house"
        case .discover: return "magnifyingglass"
        case .activity: return "bell"
        case .profile: return "person"
        }
    }

    var contentTitle: String {
        switch self {
        case .home: return "推荐内容"
        case .discover: return "探索主题"
        case .activity: return "最新消息"
        case .profile: return "我的收藏"
        }
    }

    var next: Self {
        switch self {
        case .home: return .discover
        case .discover: return .activity
        case .activity: return .profile
        case .profile: return .home
        }
    }

    @MainActor var tab: SXXWMainTab<Self> {
        SXXWMainTab(id: self, title: title, image: UIImage(systemName: symbol),
                    accessibilityIdentifier: "elements-main-tab-\(rawValue)")
    }
}

private struct GlassCatalogState {
    private(set) var selected: GlassCatalogTab = .home
    private(set) var acceptsChanges = true
    private var events = 0
    private var note = "选择标签；滚动查看内容经过底栏时的效果。"

    var status: String { "\(selected.title) · 选择事件：\(events)\n\(note)" }

    mutating func acceptChanges(_ accepts: Bool) {
        acceptsChanges = accepts
        note = accepts ? "允许切换页面" : "已关闭标签切换"
    }

    @discardableResult
    mutating func requestSelection(_ tab: GlassCatalogTab) -> Bool {
        events += 1
        guard acceptsChanges else {
            note = "本次切换未提交"
            return false
        }
        note = tab == selected ? "再次选择当前页" : "已切换页面"
        selected = tab
        return true
    }

    mutating func selectNext() {
        selected = selected.next
        note = "程序更新不产生选择事件"
    }
}

/// The catalog's UIKit/SwiftUI host selector is hidden while this page is pushed.
@MainActor
final class LiquidGlassCatalogController: SXXWThemeViewController {
    private let usesSwiftUI: Bool
    private let titleLabel = UILabel()
    private var state = GlassCatalogState()
    private var pages: [LiquidGlassPage] = []
    private weak var tabController: SXXWMainTabBarController<GlassCatalogTab>?
    private weak var hiddenCatalogTabs: UITabBarController?

    init(theme: SXXWUIKitTheme, usesSwiftUI: Bool) {
        self.usesSwiftUI = usesSwiftUI
        super.init(theme: theme)
        hidesBottomBarWhenPushed = true
    }

    required init?(coder: NSCoder) { fatalError("Use init") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "玻璃主底栏"
        titleLabel.text = title
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.accessibilityTraits.insert(.header)
        navigationItem.titleView = titleLabel
        let appearance = UIBarButtonItem(image: UIImage(systemName: "moon"), style: .plain,
                                         target: self, action: #selector(toggleAppearance))
        appearance.accessibilityLabel = "切换预览明暗"
        appearance.accessibilityIdentifier = "elements-glass-theme-toggle"
        navigationItem.rightBarButtonItem = appearance

        if usesSwiftUI {
            embed(UIHostingController(rootView: SXXWThemeScope(theme: theme) {
                LiquidGlassSwiftUIExample()
            }))
        } else {
            installUIKitTabs()
        }
        refreshTheme()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // The navigation controller already manages the outer bar on iPhone.
        if #available(iOS 18.0, *), let tabs = tabBarController,
           tabs.traitCollection.userInterfaceIdiom == .pad, !tabs.isTabBarHidden {
            hiddenCatalogTabs = tabs
            tabs.setTabBarHidden(true, animated: false)
        }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if #available(iOS 18.0, *) {
            hiddenCatalogTabs?.setTabBarHidden(false, animated: false)
            hiddenCatalogTabs = nil
        }
    }

    private func installUIKitTabs() {
        let tabs = GlassCatalogTab.allCases.map { tab -> (tab: SXXWMainTab<GlassCatalogTab>, page: UIViewController) in
            let controller = LiquidGlassPageController(tab: tab, theme: theme)
            let content = controller.content
            content.onAcceptChanges = { [weak self] accepts in
                guard let self else { return }
                self.state.acceptChanges(accepts)
                self.updatePages()
            }
            content.onNext = { [weak self] in
                guard let self, self.tabController?.select(self.state.selected.next) == true else { return }
                self.state.selectNext()
                self.updatePages()
            }
            pages.append(content)
            return (tab.tab, controller)
        }
        let controller = try! SXXWMainTabBarController(tabs: tabs, selectedID: state.selected)
        controller.onSelectionRequested = { [weak self] tab in
            guard let self else { return false }
            let accepted = self.state.requestSelection(tab)
            self.updatePages()
            return accepted
        }
        controller.tabBar.accessibilityIdentifier = "elements-glass-bar"
        tabController = controller
        updatePages()
        embed(controller)
    }

    private func updatePages() {
        for page in pages { page.update(from: state) }
    }

    private func embed(_ child: UIViewController) {
        addChild(child)
        let childView = child.view!
        childView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(childView)
        NSLayoutConstraint.activate([
            childView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            childView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            childView.topAnchor.constraint(equalTo: view.topAnchor),
            childView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        child.didMove(toParent: self)
    }

    @objc private func toggleAppearance() {
        let dark = theme.resolve(for: traitCollection).appearance == .dark
        try? theme.controller.setMode(dark ? .light : .dark)
    }

    override func applyTheme(_ resolved: SXXWResolvedTheme) {
        super.applyTheme(resolved)
        titleLabel.font = resolved.font(.titleMedium)
        titleLabel.textColor = resolved.color(.contentPrimary)
        titleLabel.invalidateIntrinsicContentSize()
        titleLabel.sizeToFit()
    }
}

@MainActor
private final class LiquidGlassPageController: UIViewController {
    let content: LiquidGlassPage

    init(tab: GlassCatalogTab, theme: SXXWUIKitTheme) {
        content = LiquidGlassPage(tab: tab, theme: theme)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("Use init") }

    override func loadView() { view = content }

    override func viewDidLoad() {
        super.viewDidLoad()
        setContentScrollView(content.scroll, for: .bottom)
    }
}

@MainActor
private final class LiquidGlassPage: SXXWElementView {
    let scroll = UIScrollView()
    var onAcceptChanges: ((Bool) -> Void)?
    var onNext: (() -> Void)?

    private let status = UILabel()
    private let acceptance: SXXWCheckbox

    init(tab: GlassCatalogTab, theme: SXXWUIKitTheme) {
        acceptance = SXXWCheckbox(value: true, label: "允许切换", theme: theme)
        super.init(theme: theme)

        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.accessibilityIdentifier = "elements-glass-background"
        addSubview(scroll)
        let column = UIStackView()
        column.axis = .vertical
        column.spacing = 16
        column.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(column)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: trailingAnchor),
            scroll.topAnchor.constraint(equalTo: topAnchor),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor),
            column.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 20),
            column.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -20),
            column.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 24),
            column.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -24),
            column.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -40),
        ])

        let heading = CatalogLabel(tab.title, theme: theme, style: .title)
        heading.label.accessibilityIdentifier = "elements-glass-page-\(tab.rawValue)"
        column.addArrangedSubview(heading)
        status.numberOfLines = 0
        status.adjustsFontForContentSizeCategory = true
        status.accessibilityIdentifier = "elements-glass-status"
        status.setContentCompressionResistancePriority(.required, for: .vertical)
        column.addArrangedSubview(status)

        acceptance.onValueChanged = { [weak self] in self?.onAcceptChanges?($0) }
        column.addArrangedSubview(acceptance)
        let next = SXXWButton("程序化切换下一页", variant: .tonal, theme: theme)
        next.accessibilityIdentifier = "elements-glass-programmatic"
        next.onPress = { [weak self] in self?.onNext?() }
        column.addArrangedSubview(next)

        for index in 1...8 {
            let label = CatalogLabel("\(tab.contentTitle) \(index)", theme: theme)
            label.label.accessibilityIdentifier = "elements-glass-card-\(tab.rawValue)-\(index)"
            let card = SXXWCard(content: label, theme: theme)
            card.heightAnchor.constraint(greaterThanOrEqualToConstant: 112).isActive = true
            card.configureStyle = { panel, resolved in
                panel.backgroundColor = resolved.color(.brandDefault).withAlphaComponent(index.isMultiple(of: 2) ? 0.10 : 0.04)
            }
            column.addArrangedSubview(card)
        }
        refreshTheme()
    }

    required init?(coder: NSCoder) { fatalError("Use init") }

    func update(from state: GlassCatalogState) {
        status.text = state.status
        acceptance.value = state.acceptsChanges
    }

    override func applyTheme(_ resolved: SXXWResolvedTheme) {
        backgroundColor = resolved.color(.backgroundPage)
        status.font = resolved.font(.bodyMedium)
        status.textColor = resolved.color(.contentPrimary)
    }
}

@MainActor
private struct LiquidGlassSwiftUIExample: View {
    @State private var state = GlassCatalogState()

    var body: some View {
        SXXWMainTabView(tabs: GlassCatalogTab.allCases.map(\.tab),
                        selection: Binding(get: { state.selected }, set: { state.requestSelection($0) })) { tab in
            LiquidGlassHostedPage(tab: tab, state: state,
                                  onAcceptChanges: { state.acceptChanges($0) }, onNext: { state.selectNext() })
                .ignoresSafeArea(.container, edges: .bottom)
        }
        .ignoresSafeArea(.container, edges: .bottom)
    }
}

private struct LiquidGlassHostedPage: UIViewControllerRepresentable {
    let tab: GlassCatalogTab
    @EnvironmentObject private var theme: SXXWUIKitTheme
    let state: GlassCatalogState
    let onAcceptChanges: (Bool) -> Void
    let onNext: () -> Void

    func makeUIViewController(context: Context) -> LiquidGlassPageController {
        LiquidGlassPageController(tab: tab, theme: theme)
    }

    func updateUIViewController(_ controller: LiquidGlassPageController, context: Context) {
        controller.content.setTheme(theme)
        controller.content.update(from: state)
        controller.content.onAcceptChanges = onAcceptChanges
        controller.content.onNext = onNext
    }
}
