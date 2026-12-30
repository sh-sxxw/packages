import UIKit
import SwiftUI
import SXXWElementsUIKit
import SXXWElementsSwiftUI

enum CatalogSection: String, CaseIterable {
    case button, iconButton, input, searchInput, secureInput, checkbox, toggle, segmented, card, badge, divider, state, skeleton, progress, dialog, sheet, menu, appBar, tabBar, liquidGlassTabBar, overlay, radio, mixedCheckbox, slider, datePicker, dateRangePicker, monthGrid, popup, tooltip, valueProgress, countBadge, numberInput, inputPair
    case table
    static let groups: [(String, [CatalogSection])] = [
        ("页面示例", [.table]),
        ("P1 输入与选择", [.radio,.mixedCheckbox,.slider,.numberInput,.inputPair,.datePicker,.dateRangePicker,.monthGrid]),
        ("P1 展示与弹层", [.valueProgress,.countBadge,.popup,.tooltip]),
        ("操作", [.button, .iconButton]),
        ("输入与选择", [.input, .searchInput, .secureInput, .checkbox, .toggle, .segmented]),
        ("展示", [.card, .badge, .divider]),
        ("反馈", [.state, .skeleton, .progress]),
        ("弹层", [.dialog, .sheet, .menu]),
        ("导航外观与布局", [.appBar, .tabBar, .liquidGlassTabBar, .overlay]),
    ]
    var title: String {
        switch self {
        case .table: return "业务列表"
        case .radio: return "单选组"
        case .mixedCheckbox: return "三态复选框"
        case .slider: return "滑杆"
        case .datePicker: return "日期选择"
        case .dateRangePicker: return "日期区间"
        case .monthGrid: return "月历"
        case .popup: return "弹出层"
        case .tooltip: return "文字提示"
        case .valueProgress: return "确定与线形进度"
        case .countBadge: return "计数与圆点角标"
        case .numberInput: return "数字串输入"
        case .inputPair: return "双输入组合"
        case .button: return "按钮"
        case .iconButton: return "图标按钮"
        case .input: return "输入与校验"
        case .searchInput: return "搜索输入"
        case .secureInput: return "安全输入"
        case .checkbox: return "复选框"
        case .toggle: return "开关"
        case .segmented: return "分段选择"
        case .card: return "卡片"
        case .badge: return "状态标签"
        case .divider: return "分隔线"
        case .state: return "空态与状态"
        case .skeleton: return "骨架屏"
        case .progress: return "加载进度"
        case .dialog: return "对话框"
        case .sheet: return "底部与选项面板"
        case .menu: return "操作菜单"
        case .appBar: return "顶部栏"
        case .tabBar: return "标签栏"
        case .liquidGlassTabBar: return "玻璃主底栏"
        case .overlay: return "蒙层与层级"
        }
    }
    var isP1: Bool {
        switch self { case .radio,.mixedCheckbox,.slider,.datePicker,.dateRangePicker,.monthGrid,.popup,.tooltip,.valueProgress,.countBadge,.numberInput,.inputPair: return true; default: return false }
    }
    var detail: String {
        switch self {
        case .table: return "调整文章排序，打开更新提醒，在分组单选列表中选择提醒频率。"
        case .radio,.mixedCheckbox,.slider: return "P1受控选择、程序同步、拒绝回读和参考动效。"
        case .datePicker,.dateRangePicker: return "严格纯日期、选择草稿、确认取消和禁用边界。"
        case .monthGrid: return "点按日期或左右滑动翻月，宿主决定是否接受。"
        case .popup,.tooltip: return "同一局部锚定底层，触屏可用、限高滚动和关闭清理。"
        case .numberInput,.inputPair: return "稳定原生编辑对象，规范字符串和独立输入组合。"
        case .countBadge,.valueProgress: return "复用theme的新通用展示能力，不内建业务状态。"
        case .button: return "四种样式、五档视觉、禁用与可结束的加载。"
        case .input, .searchInput, .secureInput: return "宿主持有文本；验证输入、清除、只读和错误反馈。"
        case .checkbox, .toggle, .segmented, .tabBar: return "受控值、程序同步与用户变化分开处理。"
        case .dialog, .sheet, .menu: return "明确的提交与取消，呈现结果只交付一次。"
        case .skeleton: return "同组动画，加载时保留内容实例并隔离交互。"
        case .liquidGlassTabBar: return "系统标签栏与默认玻璃外观，宿主控制页面切换。"
        case .overlay: return "局部层级和背景点击请求，不拥有页面路由。"
        default: return "同源设计值、明暗主题和可组合的原生内容。"
        }
    }
}

/// Native push navigation replaces the reference site's sidebar on a phone.
@MainActor
final class CatalogDirectoryController: SXXWThemeViewController, UITableViewDataSource, UITableViewDelegate {
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private let navigationTitleLabel = UILabel()
    private let usesSwiftUI: Bool
    init(usesSwiftUI: Bool) { self.usesSwiftUI = usesSwiftUI; super.init() }
    required init?(coder: NSCoder) { fatalError("Use init") }
    override func viewDidLoad() {
        super.viewDidLoad(); title = usesSwiftUI ? "SwiftUI 组件目录" : "UIKit 组件目录"
        navigationTitleLabel.text = title
        navigationTitleLabel.accessibilityTraits.insert(.header)
        navigationTitleLabel.adjustsFontForContentSizeCategory = true
        navigationItem.titleView = navigationTitleLabel
        navigationItem.backBarButtonItem = UIBarButtonItem(title: "目录", style: .plain, target: nil, action: nil)
        table.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(table)
        NSLayoutConstraint.activate([table.leadingAnchor.constraint(equalTo: view.leadingAnchor), table.trailingAnchor.constraint(equalTo: view.trailingAnchor), table.topAnchor.constraint(equalTo: view.topAnchor), table.bottomAnchor.constraint(equalTo: view.bottomAnchor)])
        table.dataSource = self; table.delegate = self; table.accessibilityIdentifier = "elements-directory"
        table.rowHeight = UITableView.automaticDimension; table.estimatedRowHeight = 80
        refreshTheme()
    }
    func numberOfSections(in tableView: UITableView) -> Int { CatalogSection.groups.count }
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { CatalogSection.groups[section].1.count }
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { CatalogSection.groups[section].0 }
    func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
        guard let header = view as? UITableViewHeaderFooterView else { return }
        let t = theme.resolve(for: traitCollection)
        header.textLabel?.font = t.font(.titleSmall); header.textLabel?.textColor = t.color(.contentSecondary)
    }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let item = CatalogSection.groups[indexPath.section].1[indexPath.row]
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        let t = theme.resolve(for: traitCollection)
        cell.textLabel?.text = item.title; cell.textLabel?.font = t.font(.titleSmall); cell.textLabel?.textColor = t.color(.contentPrimary)
        cell.detailTextLabel?.text = item.detail; cell.detailTextLabel?.font = t.font(.bodySmall); cell.detailTextLabel?.textColor = t.color(.contentSecondary); cell.detailTextLabel?.numberOfLines = 0
        cell.textLabel?.adjustsFontForContentSizeCategory = true
        cell.detailTextLabel?.adjustsFontForContentSizeCategory = true
        cell.accessibilityIdentifier = "catalog-" + item.rawValue; cell.accessoryType = .disclosureIndicator; cell.backgroundColor = t.color(.backgroundWidget)
        return cell
    }
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)
        open(CatalogSection.groups[indexPath.section].1[indexPath.row])
    }
    func open(_ section: CatalogSection, launchTheme: SXXWUIKitTheme? = nil) {
        let theme = launchTheme ?? self.theme
        let controller: UIViewController
        if section.isP1 { controller = P1CatalogController(theme: theme,section: section,usesSwiftUI: usesSwiftUI) }
        else if section == .table { controller = CatalogTableController(theme: theme, usesSwiftUI: usesSwiftUI) }
        else if section == .liquidGlassTabBar { controller = LiquidGlassCatalogController(theme: theme, usesSwiftUI: usesSwiftUI) }
        else if usesSwiftUI { controller = ElementsSwiftUIHostController(theme: theme, section: section) }
        else { controller = ElementsSampleController(section: section) }
        controller.title = section.title; navigationController?.pushViewController(controller, animated: false)
    }
    override func applyTheme(_ t: SXXWResolvedTheme) {
        super.applyTheme(t); table.backgroundColor = t.color(.backgroundPage); table.reloadData()
        navigationTitleLabel.font = t.font(.titleMedium)
        navigationTitleLabel.textColor = t.color(.contentPrimary)
        navigationTitleLabel.invalidateIntrinsicContentSize()
        navigationTitleLabel.sizeToFit()
        let backStyle: [NSAttributedString.Key: Any] = [.font: t.font(.labelLarge), .foregroundColor: t.color(.brandDefault)]
        navigationItem.backBarButtonItem?.setTitleTextAttributes(backStyle, for: .normal)
        navigationItem.backBarButtonItem?.setTitleTextAttributes(backStyle, for: .highlighted)
        navigationController?.navigationBar.titleTextAttributes = [.font: t.font(.titleMedium), .foregroundColor: t.color(.contentPrimary)]
    }
}

/// Example chrome follows preview-above / caption-below, rather than a list of raw widgets.
@MainActor
final class CatalogPreviewCard: SXXWElementView {
    private let caption = UILabel()
    private let captionContainer = UIView()
    private let separator = UIView()
    init(title: String, content: UIView, theme: SXXWUIKitTheme? = nil, captionIdentifier: String? = nil) {
        super.init(theme: theme)
        let column = UIStackView(); column.axis = .vertical; column.translatesAutoresizingMaskIntoConstraints = false; addSubview(column)
        NSLayoutConstraint.activate([column.topAnchor.constraint(equalTo: topAnchor), column.bottomAnchor.constraint(equalTo: bottomAnchor), column.leadingAnchor.constraint(equalTo: leadingAnchor), column.trailingAnchor.constraint(equalTo: trailingAnchor)])
        let preview = UIView(); content.translatesAutoresizingMaskIntoConstraints = false; preview.addSubview(content)
        NSLayoutConstraint.activate([content.topAnchor.constraint(equalTo: preview.topAnchor, constant: 24), content.bottomAnchor.constraint(equalTo: preview.bottomAnchor, constant: -24), content.leadingAnchor.constraint(equalTo: preview.leadingAnchor, constant: 20), content.trailingAnchor.constraint(equalTo: preview.trailingAnchor, constant: -20)])
        caption.numberOfLines = 0; caption.text = title; caption.accessibilityIdentifier = captionIdentifier; caption.translatesAutoresizingMaskIntoConstraints = false; captionContainer.addSubview(caption)
        NSLayoutConstraint.activate([caption.topAnchor.constraint(equalTo: captionContainer.topAnchor, constant: 10), caption.bottomAnchor.constraint(equalTo: captionContainer.bottomAnchor, constant: -10), caption.leadingAnchor.constraint(equalTo: captionContainer.leadingAnchor, constant: 16), caption.trailingAnchor.constraint(equalTo: captionContainer.trailingAnchor, constant: -16)])
        caption.adjustsFontForContentSizeCategory = true
        separator.heightAnchor.constraint(equalToConstant: 1).isActive = true
        column.addArrangedSubview(preview); column.addArrangedSubview(separator); column.addArrangedSubview(captionContainer)
        layer.cornerRadius = 8; clipsToBounds = true; layer.borderWidth = 1; refreshTheme()
    }
    required init?(coder: NSCoder) { fatalError("Use init") }
    override func applyTheme(_ t: SXXWResolvedTheme) {
        backgroundColor = t.color(.backgroundWidget); layer.borderColor = t.color(.borderPrimary).cgColor
        separator.backgroundColor = t.color(.borderPrimary)
        captionContainer.backgroundColor = t.color(.backgroundPage); caption.font = t.font(.bodySmall); caption.textColor = t.color(.contentSecondary)
    }
}

/// One set of choices for a list and its detail page. Each catalog host gets a fresh example.
@MainActor
final class CatalogReadingPreferences: ObservableObject {
    @Published var newestFirst = true
    @Published var reminders = false
    @Published var frequency = "reading.daily"
    @Published var expandedGroups: Set<String> = []

    var frequencyGroups: [SXXWChoiceGroup] {
        [
            .init(id: "frequency", header: "发送方式", items: [
                .init(id: "reading.daily", title: "每日摘要", subtitle: "每天汇总一次新文章"),
                .init(id: "reading.instant", title: "即时提醒", subtitle: "每篇新文章单独提醒")
            ]),
            .init(id: "reading.more", footer: "收起后仍保留选中的频率。", items: [
                .init(id: "reading.weekly", title: "每周摘要", subtitle: "每周五汇总一周的新文章"),
                .init(id: "reading.monthly", title: "每月摘要", subtitle: "暂不可用", isEnabled: false)
            ], disclosureTitle: "更多频率",
               disclosureAccessibilityValue: expandedGroups.contains("reading.more") ? "已展开" : "已收起")
        ]
    }

    var frequencyChoice: SXXWGroupedChoice {
        SXXWGroupedChoice(groups: frequencyGroups, selection: frequency, expandedGroupIDs: expandedGroups)
    }

    func sections(forFrequency: Bool) -> [SXXWTableSection] {
        if forFrequency { return frequencyChoice.sections }
        let frequencyTitle = frequencyGroups.flatMap(\.items).first { $0.id == frequency }?.title
        return [
            SXXWTableSection(id: "sort", header: "文章排序", rows: [
                SXXWTableRow(id: "reading.newest", title: "最新发布", image: UIImage(systemName: "clock"),
                             accessory: newestFirst ? .checkmark : .none),
                SXXWTableRow(id: "reading.popular", title: "最受欢迎", image: UIImage(systemName: "flame"),
                             accessory: newestFirst ? .none : .checkmark)
            ]),
            SXXWTableSection(id: "notifications", header: "订阅提醒",
                             footer: "打开更新提醒后可调整频率。示例不会发送通知。", rows: [
                SXXWTableRow(id: "reading.reminders", title: "更新提醒", image: UIImage(systemName: "bell"),
                             accessory: .toggle(reminders)),
                SXXWTableRow(id: "reading.frequency", title: "提醒频率", value: frequencyTitle,
                             image: UIImage(systemName: "calendar"), accessory: .disclosure, isEnabled: reminders)
            ]),
            SXXWTableSection(id: "reset", rows: [
                SXXWTableRow(id: "reading.reset", title: "恢复默认设置",
                             isEnabled: !newestFirst || reminders || frequency != "reading.daily", isDestructive: true)
            ])
        ]
    }
}

/// Keep navigation in the catalog's existing UIKit stack for both hosts.
@MainActor
private final class CatalogTableController: SXXWThemeViewController {
    private let usesSwiftUI: Bool
    private let preferences: CatalogReadingPreferences
    private let isFrequency: Bool
    private let heading = UILabel()
    private weak var nativeTable: SXXWTableViewController?

    init(theme: SXXWUIKitTheme, usesSwiftUI: Bool, editingFrequencyOf preferences: CatalogReadingPreferences? = nil) {
        self.usesSwiftUI = usesSwiftUI
        self.preferences = preferences ?? CatalogReadingPreferences()
        isFrequency = preferences != nil
        super.init(theme: theme)
        title = isFrequency ? "提醒频率" : CatalogSection.table.title
    }

    required init?(coder: NSCoder) { fatalError("Use init") }

    override func viewDidLoad() {
        super.viewDidLoad()
        heading.text = title
        heading.adjustsFontForContentSizeCategory = true
        heading.accessibilityTraits.insert(.header)
        navigationItem.titleView = heading
        let appearance = UIBarButtonItem(image: UIImage(systemName: "moon"), style: .plain,
                                         target: self, action: #selector(toggleAppearance))
        appearance.accessibilityIdentifier = "elements-theme-toggle"
        navigationItem.rightBarButtonItem = appearance
        let onAction: (SXXWTableAction) -> Void = { [weak self] action in self?.handle(action) }
        let child: UIViewController
        if usesSwiftUI {
            let host = UIHostingController(rootView: SXXWThemeScope(theme: theme) {
                CatalogReadingList(preferences: preferences, isFrequency: isFrequency, onAction: onAction)
            })
            host.view.backgroundColor = .clear
            child = host
        } else {
            let table = SXXWTableViewController(sections: preferences.sections(forFrequency: isFrequency))
            table.onAction = onAction
            nativeTable = table
            child = table
        }
        addChild(child)
        child.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(child.view)
        NSLayoutConstraint.activate([
            child.view.topAnchor.constraint(equalTo: view.topAnchor),
            child.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            child.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            child.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        child.didMove(toParent: self)
        refreshTheme()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        nativeTable?.update(sections: preferences.sections(forFrequency: isFrequency))
    }

    private func handle(_ action: SXXWTableAction) {
        if isFrequency {
            switch preferences.frequencyChoice.action(for: action) {
            case let .select(id):
                preferences.frequency = id
            case let .setExpanded(id, isExpanded):
                if isExpanded { preferences.expandedGroups.insert(id) }
                else { preferences.expandedGroups.remove(id) }
            case nil: return
            }
            nativeTable?.update(sections: preferences.frequencyChoice.sections)
            return
        }
        switch action {
        case .select("reading.newest"): preferences.newestFirst = true
        case .select("reading.popular"): preferences.newestFirst = false
        case .toggle("reading.reminders", let enabled): preferences.reminders = enabled
        case .select("reading.frequency") where preferences.reminders:
            let detail = CatalogTableController(theme: theme, usesSwiftUI: usesSwiftUI, editingFrequencyOf: preferences)
            navigationController?.pushViewController(detail, animated: true)
            return
        case .select("reading.reset"):
            preferences.newestFirst = true
            preferences.reminders = false
            preferences.frequency = "reading.daily"
            preferences.expandedGroups = []
        default: return
        }
        nativeTable?.update(sections: preferences.sections(forFrequency: isFrequency))
    }

    @objc private func toggleAppearance() {
        let dark = theme.resolve(for: traitCollection).appearance == .dark
        try? theme.controller.setMode(dark ? .light : .dark)
    }

    override func applyTheme(_ resolved: SXXWResolvedTheme) {
        super.applyTheme(resolved)
        heading.font = resolved.font(.titleMedium)
        heading.textColor = resolved.color(.contentPrimary)
        heading.sizeToFit()
        let dark = resolved.appearance == .dark
        navigationItem.rightBarButtonItem?.image = UIImage(systemName: dark ? "sun.max" : "moon")
        navigationItem.rightBarButtonItem?.accessibilityLabel = dark ? "切换亮色预览" : "切换暗色预览"
        navigationItem.rightBarButtonItem?.tintColor = resolved.color(.brandDefault)
    }
}
