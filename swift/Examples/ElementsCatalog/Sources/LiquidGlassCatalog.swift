import UIKit
import SwiftUI
import SXXWElementsSwiftUI

@MainActor
private enum GlassCatalogTabs {
    static let labels = ["首页", "发现", "动态", "我的"]
    static var items: [SXXWLiquidGlassTab] {
        zip(["house", "magnifyingglass", "bell", "person"], labels).map {
            SXXWLiquidGlassTab(icon: UIImage(systemName: $0.0)!, label: $0.1)
        }
    }
}

/// A complete bottom-bar scene lets the material sample the scrolling content.
/// The catalog's UIKit/SwiftUI host selector is hidden while this page is pushed.
@MainActor
final class LiquidGlassCatalogController: SXXWThemeViewController {
    private let usesSwiftUI: Bool
    private let titleLabel = UILabel()
    private var contentController: UIViewController?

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
            let child = UIHostingController(rootView: LiquidGlassSwiftUIExample(theme: theme))
            addChild(child)
            view.addSubview(child.view)
            child.view.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                child.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                child.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                child.view.topAnchor.constraint(equalTo: view.topAnchor),
                child.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            ])
            child.didMove(toParent: self)
            contentController = child
        } else {
            let scene = LiquidGlassUIKitScene(theme: theme)
            scene.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(scene)
            NSLayoutConstraint.activate([
                scene.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                scene.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                scene.topAnchor.constraint(equalTo: view.topAnchor),
                scene.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            ])
        }
        refreshTheme()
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
final class LiquidGlassUIKitScene: SXXWElementView {
    private let scroll = UIScrollView()
    private let column = UIStackView()
    private let bar: SXXWLiquidGlassTabBar
    private let status = UILabel()
    private let acceptsChanges: SXXWCheckbox
    private let reducedMotion: SXXWCheckbox
    private let compatibility: SXXWCheckbox
    private var selected = 0
    private var events = 0
    private var accepts = true
    private var note = "点击或拖动底栏，切换页面"

    override init(theme: SXXWUIKitTheme) {
        bar = try! SXXWLiquidGlassTabBar(tabs: GlassCatalogTabs.items, selectedIndex: 0, theme: theme)
        acceptsChanges = SXXWCheckbox(value: true, label: "允许切换", theme: theme)
        reducedMotion = SXXWCheckbox(value: false, label: "减弱动画", theme: theme)
        compatibility = SXXWCheckbox(value: false, label: "兼容材质", theme: theme)
        super.init(theme: theme)
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.accessibilityIdentifier = "elements-glass-background"
        scroll.contentInset.bottom = SXXWLiquidGlassTabBar.extent
        scroll.scrollIndicatorInsets.bottom = SXXWLiquidGlassTabBar.extent
        addSubview(scroll)
        column.axis = .vertical
        column.spacing = 16
        column.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(column)
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.accessibilityIdentifier = "elements-glass-bar"
        addSubview(bar)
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
            bar.leadingAnchor.constraint(equalTo: leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor),
            bar.heightAnchor.constraint(equalToConstant: SXXWLiquidGlassTabBar.extent),
        ])
        column.addArrangedSubview(CatalogLabel("主页面切换", theme: theme, style: .title))
        column.addArrangedSubview(CatalogLabel("按压、拖动和再次选择；滚动背景观察玻璃材质。", theme: theme, style: .caption))
        status.numberOfLines = 0
        status.adjustsFontForContentSizeCategory = true
        status.accessibilityIdentifier = "elements-glass-status"
        status.setContentCompressionResistancePriority(.required, for: .vertical)
        column.addArrangedSubview(status)
        column.addArrangedSubview(acceptsChanges)
        column.addArrangedSubview(reducedMotion)
        column.addArrangedSubview(compatibility)
        let next = SXXWButton("程序化切换下一页", variant: .tonal, theme: theme)
        next.accessibilityIdentifier = "elements-glass-programmatic"
        next.onPress = { [weak self] in
            guard let self else { return }
            self.selected = (self.selected + 1) % GlassCatalogTabs.labels.count
            self.bar.selectedIndex = self.selected
            self.note = "程序更新不产生选择事件"
            self.updateStatus()
        }
        column.addArrangedSubview(next)
        for index in 0..<8 {
            let label = CatalogLabel("内容卡片 \(index + 1)\n滚动查看底栏下方的内容。", theme: theme)
            let card = SXXWCard(content: label, theme: theme)
            card.heightAnchor.constraint(greaterThanOrEqualToConstant: 112).isActive = true
            card.configureStyle = { panel, resolved in
                panel.backgroundColor = resolved.color(.brandDefault).withAlphaComponent(index.isMultiple(of: 2) ? 0.10 : 0.04)
            }
            column.addArrangedSubview(card)
        }
        acceptsChanges.onValueChanged = { [weak self] value in
            guard let self else { return }
            self.accepts = value
            self.acceptsChanges.value = value
            self.note = value ? "允许切换页面" : "宿主拒绝切换，指示器返回当前页"
            self.updateStatus()
        }
        reducedMotion.onValueChanged = { [weak self] value in
            guard let self else { return }
            self.reducedMotion.value = value
            self.bar.prefersReducedMotion = value
        }
        compatibility.onValueChanged = { [weak self] value in
            guard let self else { return }
            self.compatibility.value = value
            self.bar.materialMode = value ? .compatible : .automatic
        }
        bar.onSelected = { [weak self] index in
            guard let self else { return }
            self.events += 1
            if !self.accepts { self.note = "本次切换未提交" }
            else {
                self.note = index == self.selected ? "再次选择当前页" : "已切换页面"
                self.selected = index
                self.bar.selectedIndex = index
            }
            self.updateStatus()
        }
        updateStatus()
        refreshTheme()
    }
    required init?(coder: NSCoder) { fatalError("Use init") }

    private func updateStatus() {
        status.text = "\(GlassCatalogTabs.labels[selected]) · 选择事件：\(events)\n\(note)"
    }

    override func applyTheme(_ resolved: SXXWResolvedTheme) {
        backgroundColor = resolved.color(.backgroundPage)
        status.font = resolved.font(.bodyMedium)
        status.textColor = resolved.color(.contentPrimary)
    }
}

struct LiquidGlassSwiftUIExample: View {
    @ObservedObject var theme: SXXWUIKitTheme
    @State private var selected = 0
    @State private var events = 0
    @State private var acceptsChanges = true
    @State private var reducedMotion = false
    @State private var compatibility = false
    @State private var note = "点击或拖动底栏，切换页面"

    private var selection: Binding<Int> {
        Binding(get: { selected }, set: { if acceptsChanges { selected = $0 } })
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(theme.dynamicColor(.backgroundPage)).edgesIgnoringSafeArea(.bottom)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    label("主页面切换", style: .title)
                    label("按压、拖动和再次选择；滚动背景观察玻璃材质。", style: .caption)
                    label("\(GlassCatalogTabs.labels[selected]) · 选择事件：\(events)\n\(note)", identifier: "elements-glass-status")
                    SXXWCheckboxView("允许切换", value: $acceptsChanges, theme: theme)
                    SXXWCheckboxView("减弱动画", value: $reducedMotion, theme: theme)
                    SXXWCheckboxView("兼容材质", value: $compatibility, theme: theme)
                    SXXWButtonView("程序化切换下一页", variant: .tonal, theme: theme) {
                        selected = (selected + 1) % GlassCatalogTabs.labels.count
                        note = "程序更新不产生选择事件"
                    }
                    .accessibilityIdentifier("elements-glass-programmatic")
                    ForEach(0..<8, id: \.self) { index in
                        label("内容卡片 \(index + 1)\n滚动查看底栏下方的内容。")
                            .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
                            .padding(.horizontal, 16)
                            .background(Color(theme.dynamicColor(.brandDefault)).opacity(index.isMultiple(of: 2) ? 0.10 : 0.04))
                            .cornerRadius(8)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, SXXWLiquidGlassTabBar.extent + 24)
            }
            .accessibilityIdentifier("elements-glass-background")
            SXXWLiquidGlassTabBarView(
                tabs: GlassCatalogTabs.items,
                selectedIndex: selection,
                materialMode: compatibility ? .compatible : .automatic,
                theme: theme,
                onSelected: { _ in
                    events += 1
                    note = acceptsChanges ? "已选择页面，重选同样报告事件" : "本次切换未提交"
                }
            )
            .environment(\.sxxwReducedMotion, reducedMotion)
            .frame(height: SXXWLiquidGlassTabBar.extent)
            .accessibilityIdentifier("elements-glass-bar")
        }
    }

    private func label(_ text: String, style: CatalogLabel.Style = .body, identifier: String? = nil) -> some View {
        SXXWUIKitElement<CatalogLabel>(theme: theme,
                         make: {
                             let value = CatalogLabel(text, theme: $0, style: style)
                             value.label.accessibilityIdentifier = identifier
                             return value
                         },
                         update: { $0.text = text })
            .fixedSize(horizontal: false, vertical: true)
    }
}
