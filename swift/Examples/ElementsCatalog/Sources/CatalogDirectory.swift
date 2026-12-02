import UIKit
import SwiftUI
import SXXWElementsUIKit

enum CatalogSection: String, CaseIterable {
    case button, iconButton, input, searchInput, secureInput, checkbox, toggle, segmented, card, badge, divider, state, skeleton, progress, dialog, sheet, menu, appBar, tabBar, liquidGlassTabBar, overlay
    static let groups: [(String, [CatalogSection])] = [
        ("操作", [.button, .iconButton]),
        ("输入与选择", [.input, .searchInput, .secureInput, .checkbox, .toggle, .segmented]),
        ("展示", [.card, .badge, .divider]),
        ("反馈", [.state, .skeleton, .progress]),
        ("弹层", [.dialog, .sheet, .menu]),
        ("导航外观与布局", [.appBar, .tabBar, .liquidGlassTabBar, .overlay]),
    ]
    var title: String {
        switch self {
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
    var detail: String {
        switch self {
        case .button: return "四种样式、五档视觉、禁用与可结束的加载。"
        case .input, .searchInput, .secureInput: return "宿主持有文本；验证输入、清除、只读和错误反馈。"
        case .checkbox, .toggle, .segmented, .tabBar: return "受控值、程序同步与用户变化分开处理。"
        case .dialog, .sheet, .menu: return "明确的提交与取消，呈现结果只交付一次。"
        case .skeleton: return "同组动画，加载时保留内容实例并隔离交互。"
        case .liquidGlassTabBar: return "按压、拖动与玻璃材质；页面选择由宿主持有。"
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
    init(theme: SXXWUIKitTheme, usesSwiftUI: Bool) { self.usesSwiftUI = usesSwiftUI; super.init(theme: theme) }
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
    func open(_ section: CatalogSection) {
        let controller: UIViewController
        if section == .liquidGlassTabBar { controller = LiquidGlassCatalogController(theme: theme, usesSwiftUI: usesSwiftUI) }
        else if usesSwiftUI { controller = ElementsSwiftUIHostController(theme: theme, section: section) }
        else { controller = ElementsSampleController(theme: theme, section: section) }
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
    init(title: String, content: UIView, theme: SXXWUIKitTheme) {
        super.init(theme: theme)
        let column = UIStackView(); column.axis = .vertical; column.translatesAutoresizingMaskIntoConstraints = false; addSubview(column)
        NSLayoutConstraint.activate([column.topAnchor.constraint(equalTo: topAnchor), column.bottomAnchor.constraint(equalTo: bottomAnchor), column.leadingAnchor.constraint(equalTo: leadingAnchor), column.trailingAnchor.constraint(equalTo: trailingAnchor)])
        let preview = UIView(); content.translatesAutoresizingMaskIntoConstraints = false; preview.addSubview(content)
        NSLayoutConstraint.activate([content.topAnchor.constraint(equalTo: preview.topAnchor, constant: 24), content.bottomAnchor.constraint(equalTo: preview.bottomAnchor, constant: -24), content.leadingAnchor.constraint(equalTo: preview.leadingAnchor, constant: 20), content.trailingAnchor.constraint(equalTo: preview.trailingAnchor, constant: -20)])
        caption.numberOfLines = 0; caption.text = title; caption.translatesAutoresizingMaskIntoConstraints = false; captionContainer.addSubview(caption)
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
