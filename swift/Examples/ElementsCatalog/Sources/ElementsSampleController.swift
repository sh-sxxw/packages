import UIKit
import SXXWElementsUIKit

@MainActor
final class CatalogLabel: SXXWElementView {
    enum Style: Equatable { case title, section, body, caption, detail, state, small }
    let label = UILabel()
    private let style: Style
    var text: String {
        get { label.text ?? "" }
        set { label.text = newValue; invalidateIntrinsicContentSize() }
    }
    init(_ text: String, theme: SXXWUIKitTheme, style: Style = .body) {
        self.style = style
        super.init(theme: theme)
        label.text = text; label.numberOfLines = 0
        label.adjustsFontForContentSizeCategory = true
        if style == .title || style == .section { label.accessibilityTraits.insert(.header) }
        label.translatesAutoresizingMaskIntoConstraints = false; addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor),
            label.trailingAnchor.constraint(equalTo: trailingAnchor),
            label.topAnchor.constraint(equalTo: topAnchor),
            label.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        refreshTheme()
    }
    required init?(coder: NSCoder) { fatalError("Use init") }
    override func applyTheme(_ t: SXXWResolvedTheme) {
        switch style {
        case .title: label.font = t.font(.headlineSmall)
        case .section: label.font = t.font(.titleMedium)
        case .body: label.font = t.font(.bodyMedium)
        case .caption, .small: label.font = t.font(.bodySmall)
        case .detail, .state: label.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: t.font(.bodySmall).withSize(13))
        }
        label.textColor = t.color(style == .caption || style == .detail ? .contentSecondary : .contentPrimary)
    }
    override var intrinsicContentSize: CGSize { label.intrinsicContentSize }
}

enum SampleChoice: String, Hashable { case first, second, disabled, missing }
@MainActor
private final class CatalogPassthroughView: UIView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let target = super.hitTest(point, with: event)
        return target === self ? nil : target
    }
}
@MainActor
func sampleOptions() -> [SXXWElementOption<SampleChoice>] {
    [.init(.first, title: "选项一"), .init(.second, title: "选项二"),
     .init(.disabled, title: "禁用项", isEnabled: false)]
}

/// Native catalog content independently follows a_elements' grouped preview pages.
@MainActor
final class ElementsSampleController: SXXWThemeViewController {
    private let stack = UIStackView()
    private let scroll = UIScrollView()
    private var eventLabel: CatalogLabel!
    private let sectionKind: CatalogSection
    private var clickCount = 0
    private var switchControls: [SXXWSwitch] = []
    private var segments: [SXXWSegmented<SampleChoice>] = []
    private var segmentValue = SampleChoice.first
    private var reversed = false
    private var modalTrigger: UIView?
    private var appearanceButton: UIBarButtonItem?
    private let navigationTitleLabel = UILabel()

    init(theme: SXXWUIKitTheme, section: CatalogSection) {
        sectionKind = section
        super.init(theme: theme)
    }
    required init?(coder: NSCoder) { fatalError("Use init") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = sectionKind.title
        navigationTitleLabel.text = sectionKind.title
        navigationTitleLabel.accessibilityTraits.insert(.header)
        navigationTitleLabel.accessibilityIdentifier = "elements-navigation-title"
        navigationTitleLabel.adjustsFontForContentSizeCategory = true
        navigationItem.titleView = navigationTitleLabel
        let appearance = UIBarButtonItem(image: UIImage(systemName: "moon"), style: .plain,
                                         target: self, action: #selector(toggleAppearance))
        appearance.accessibilityIdentifier = "elements-theme-toggle"
        navigationItem.rightBarButtonItem = appearance
        appearanceButton = appearance
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.keyboardDismissMode = .interactive
        scroll.accessibilityIdentifier = "elements-content-scroll"
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            scroll.contentLayoutGuide.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
        ])
        stack.axis = .vertical; stack.spacing = 24
        stack.translatesAutoresizingMaskIntoConstraints = false; scroll.addSubview(stack)
        let desiredWidth = stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -40)
        desiredWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: scroll.contentLayoutGuide.centerXAnchor),
            stack.widthAnchor.constraint(lessThanOrEqualToConstant: 820),
            desiredWidth,
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: scroll.contentLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: scroll.contentLayoutGuide.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -80),
        ])
        stack.addArrangedSubview(CatalogLabel(sectionKind.title, theme: theme, style: .title))
        stack.addArrangedSubview(CatalogLabel(sectionKind.detail, theme: theme, style: .caption))
        let modes = UIStackView(); modes.axis = .horizontal; modes.spacing = 8
        modes.distribution = .fillEqually
        for (name, mode) in [("系统", SXXWThemeMode.system), ("亮色", .light), ("暗色", .dark)] {
            let button = SXXWButton(name, variant: .text, size: .small, theme: theme) { [weak self] in
                try? self?.theme.controller.setMode(mode)
            }
            button.accessibilityIdentifier = "elements-mode-\(mode.rawValue)"
            modes.addArrangedSubview(button)
        }
        stack.addArrangedSubview(modes)
        eventLabel = CatalogLabel("点击次数：0 · 尚未操作", theme: theme, style: .caption)
        eventLabel.label.accessibilityIdentifier = "elements-events"
        stack.addArrangedSubview(eventLabel)
        switch sectionKind {
        case .radio,.mixedCheckbox,.slider,.datePicker,.dateRangePicker,.popup,.tooltip,.valueProgress,.countBadge,.numberInput,.inputPair: stack.addArrangedSubview(P1UIKitSample(theme: theme,section: sectionKind))
        case .button: buttonsPage()
        case .iconButton: iconPage()
        case .input: inputPage()
        case .searchInput: searchPage()
        case .secureInput: securePage()
        case .checkbox: checkboxPage()
        case .toggle: switchPage()
        case .segmented: segmentedPage()
        case .card: cardPage()
        case .badge: badgePage()
        case .divider: dividerPage()
        case .state: statePage()
        case .skeleton: skeletonPage()
        case .progress: progressPage()
        case .dialog: modalPage(sheet: false)
        case .sheet: modalPage(sheet: true)
        case .menu: menuPage()
        case .appBar: appBarPage()
        case .tabBar: tabPage()
        case .liquidGlassTabBar:
            let scene = LiquidGlassUIKitScene(theme: theme)
            scene.heightAnchor.constraint(equalToConstant: 600).isActive = true
            stack.addArrangedSubview(scene)
        case .overlay: overlayPage()
        }
        refreshTheme()
    }

    @objc private func toggleAppearance() {
        let dark = theme.resolve(for: traitCollection).appearance == .dark
        try? theme.controller.setMode(dark ? .light : .dark)
    }

    override func applyTheme(_ t: SXXWResolvedTheme) {
        super.applyTheme(t)
        navigationTitleLabel.font = t.font(.titleMedium)
        navigationTitleLabel.textColor = t.color(.contentPrimary)
        navigationTitleLabel.invalidateIntrinsicContentSize()
        navigationTitleLabel.sizeToFit()
        appearanceButton?.image = UIImage(systemName: t.appearance == .dark ? "sun.max" : "moon")
        appearanceButton?.accessibilityLabel = t.appearance == .dark ? "切换亮色预览" : "切换暗色预览"
        appearanceButton?.tintColor = t.color(.contentSecondary)
    }

    private func column(_ views: [UIView], spacing: CGFloat = 16) -> UIStackView {
        let result = UIStackView(arrangedSubviews: views)
        result.axis = .vertical; result.spacing = spacing
        return result
    }
    private func leading(_ content: UIView) -> UIView {
        let result = UIStackView(arrangedSubviews: [content, UIView()])
        result.axis = .horizontal; result.alignment = .center; result.spacing = 8
        content.setContentHuggingPriority(.required, for: .horizontal)
        return result
    }
    private func note(_ text: String) -> CatalogLabel { CatalogLabel(text, theme: theme, style: .caption) }
    private func card(_ title: String, _ caption: String, _ views: [UIView]) {
        let body = column([CatalogLabel(title, theme: theme, style: .section)] + views)
        stack.addArrangedSubview(CatalogPreviewCard(title: caption, content: body, theme: theme))
    }
    private func action(_ title: String, variant: SXXWButtonVariant = .tonal,
                        id: String? = nil, perform: @escaping () -> Void) -> UIView {
        let button = SXXWButton(title, variant: variant, size: .small, theme: theme, onPress: perform)
        button.accessibilityIdentifier = id
        return leading(button)
    }
    private func record(_ text: String) {
        clickCount += 1
        eventLabel.text = "点击次数：\(clickCount) · \(text)"
        if UIAccessibility.isVoiceOverRunning { UIAccessibility.post(notification: .announcement, argument: text) }
    }
    private func feedback(_ text: String) { eventLabel.text = "点击次数：\(clickCount) · \(text)" }

    private func buttonsPage() {
        let examples: [(String, SXXWButtonVariant)] = [
            ("品牌按钮", .filled), ("中性按钮", .tonal), ("描边按钮", .outlined), ("文字按钮", .text),
        ]
        let styles = examples.map { title, variant -> UIView in
            let button = SXXWButton(title, variant: variant, theme: theme) { [weak self] in self?.record(title) }
            button.accessibilityIdentifier = "elements-button-\(variant)"
            return leading(button)
        }
        card("基础样式", "点击可用按钮查看反馈，四种样式表达不同的操作层级。", styles)
        card("尺寸档位", "视觉高度、间距、字号、圆角和图标随档位改变；触控范围独立保留。",
             SXXWElementSize.allCases.map { size in
                 let button = SXXWButton("\(Int(size.rawValue)) · 按钮示例", size: size, theme: theme) { [weak self] in
                     self?.record("体验 \(Int(size.rawValue)) 档位")
                 }
                 return leading(button)
             })
        let disabled = SXXWButton("禁用按钮", theme: theme) { [weak self] in self?.record("不应触发") }
        disabled.isEnabled = false; disabled.accessibilityIdentifier = "elements-disabled"
        let loading = SXXWButton("开始加载", theme: theme)
        loading.loadingAccessibilityValue = "加载中"
        loading.accessibilityIdentifier = "elements-loading"
        loading.onPress = { [weak self, weak loading] in loading?.isLoading = true; self?.record("开始加载") }
        card("禁用与加载", "加载时保留原文案占位；由宿主明确结束加载，不自动模拟网络请求。",
             [leading(disabled), leading(loading),
              action("结束加载", variant: .text) { [weak self, weak loading] in
                  loading?.isLoading = false; self?.record("结束加载")
              }])
    }

    private func iconPage() {
        let icon = try! SXXWIconButton(image: UIImage(systemName: "heart")!, accessibleName: "收藏",
                                      tooltip: "切换收藏状态", theme: theme)
        var saved = false
        icon.onPress = { [weak self, weak icon] in
            saved.toggle(); icon?.image = UIImage(systemName: saved ? "heart.fill" : "heart")
            self?.record(saved ? "已收藏" : "已取消收藏")
        }
        let disabled = try! SXXWIconButton(image: UIImage(systemName: "trash")!, accessibleName: "删除（禁用）", theme: theme)
        disabled.isEnabled = false
        card("图标操作", "提供可读名称；图形大小与触控区域分开。", [leading(icon), leading(disabled)])
    }

    private func inputPage() {
        let field = SXXWInput(label: "标准输入", placeholder: "输入中文后切换外观", theme: theme)
        field.textField.accessibilityIdentifier = "elements-input"
        field.showsClearButton = true; field.clearAccessibleName = "清除输入"
        field.hint = "输入、清除与外部更新分别处理。"
        field.onTextChanged = { [weak self] _ in self?.feedback("文本已更新") }
        field.onClear = { [weak self] in self?.record("清除输入") }
        let error = SXXWInput(text: "示例内容", label: "错误反馈", theme: theme)
        error.error = "请检查输入内容"
        let readOnly = SXXWInput(text: "只读内容可选取和复制", label: "只读", theme: theme)
        readOnly.isReadOnly = true
        let disabled = SXXWInput(text: "此项暂不可编辑", label: "禁用", theme: theme)
        disabled.isEnabled = false
        card("交互与外部同步", "外部同步不产生用户输入事件，原生编辑行适配为 44pt。",
             [field, action("程序化更新文本", id: "elements-input-programmatic") { [weak self, weak field] in
                 if field?.setText("来自宿主的新内容") == true { self?.record("已由宿主更新") }
             }])
        card("状态对照", "错误由宿主提供；只读与禁用分别表达。", [error, readOnly, disabled])
    }

    private func searchPage() {
        let field = SXXWSearchInput(label: "搜索内容", placeholder: "输入并明确提交", theme: theme)
        field.clearAccessibleName = "清除搜索"; field.textField.accessibilityIdentifier = "elements-search"
        field.onSubmit = { [weak self] in self?.record("搜索：\($0)") }
        field.onClear = { [weak self] in self?.record("清除搜索") }
        card("搜索与清除", "原样交付文本；不自动 trim、发请求或跳转。", [field])
    }

    private func securePage() {
        let field = SXXWSecureInput(label: "安全文本", placeholder: "输入后切换显隐",
                                   visibilityAccessibleName: "切换文本显示", theme: theme)
        field.textField.accessibilityIdentifier = "elements-secure"
        field.onVisibilityChanged = { [weak self] in self?.record($0 ? "已显示文本" : "已隐藏文本") }
        field.onTextChanged = { [weak self] _ in self?.feedback("安全文本已更新") }
        let readOnly = SXXWSecureInput(text: "只读示例", label: "只读安全文本",
                                      visibilityAccessibleName: "不可切换显示", theme: theme)
        readOnly.isReadOnly = true
        card("安全文本与显隐", "显隐不更改文本或触发输入事件，示例反馈不泄露明文。", [field, readOnly])
    }

    private func checkboxPage() {
        let field = SXXWCheckbox(label: "同意示例选项", theme: theme)
        field.accessibilityIdentifier = "elements-checkbox"
        var changes = 0
        let status = note("当前：未选中 · 用户回调：0 次")
        field.onValueChanged = { [weak field] value in
            field?.value = value; changes += 1
            status.text = "当前：\(value ? "已选中" : "未选中") · 用户回调：\(changes) 次"
        }
        let selected = SXXWCheckbox(value: true, label: "固定选中，未提供回调", theme: theme)
        let off = SXXWCheckbox(label: "禁用，未选中", theme: theme); off.isEnabled = false
        let on = SXXWCheckbox(value: true, label: "禁用，已选中", theme: theme); on.isEnabled = false
        card("交互与程序化更新", "点击标签或方框都只发送一次受控变化。",
             [field, status, action("程序化切换选中") { [weak field] in
                 guard let field else { return }; field.value.toggle()
                 status.text = "当前：\(field.value ? "已选中" : "未选中") · 用户回调：\(changes) 次"
             }])
        card("状态对照", "固定值不等于禁用，P0 仅提供二态。", [selected, off, on])
    }

    private func switchPage() {
        let status = note("当前：关闭 · 用户回调：0 次")
        var changes = 0
        let sizes: [(String, SXXWSwitchSize)] = [("md", .medium), ("sm", .small)]
        switchControls = sizes.map { name, size in
            let control = SXXWSwitch(size: size, accessibleName: "\(name) 演示开关", theme: theme)
            control.onAccessibilityValue = "开启"; control.offAccessibilityValue = "关闭"
            control.accessibilityIdentifier = "elements-switch-\(name)"
            control.onValueChanged = { [weak self] value in
                self?.switchControls.forEach { $0.value = value }; changes += 1
                status.text = "当前：\(value ? "开启" : "关闭") · 用户回调：\(changes) 次"
            }
            return control
        }
        card("交互与程序化更新", "md 与 sm 共享同一宿主值，程序更新不增加用户回调。",
             [labeled("md · 40×24", switchControls[0]), labeled("sm · 28×16", switchControls[1]),
              status, action("程序化切换 value") { [weak self] in
                  guard let self else { return }
                  let next = !(self.switchControls.first?.value ?? false)
                  self.switchControls.forEach { $0.value = next }
                  status.text = "当前：\(next ? "开启" : "关闭") · 用户回调：\(changes) 次"
              }])
        for (name, size) in sizes {
            let on = SXXWSwitch(value: true, size: size, accessibleName: "\(name) 固定开启", theme: theme)
            let off = SXXWSwitch(size: size, accessibleName: "\(name) 固定关闭", theme: theme)
            let disabledOn = SXXWSwitch(value: true, size: size, accessibleName: "\(name) 禁用开启", theme: theme)
            let disabledOff = SXXWSwitch(size: size, accessibleName: "\(name) 禁用关闭", theme: theme)
            disabledOn.isEnabled = false; disabledOff.isEnabled = false
            card("\(name) · 状态对照", "视觉轨道与至少 44pt 的有效热区独立。",
                 [labeled("开启", on), labeled("关闭", off),
                  labeled("禁用 · 开启", disabledOn), labeled("禁用 · 关闭", disabledOff)])
        }
    }

    private func labeled(_ title: String, _ control: UIView) -> UIView {
        let row = UIStackView(arrangedSubviews: [CatalogLabel(title, theme: theme), control])
        row.axis = .horizontal; row.spacing = 12; row.alignment = .center
        control.setContentHuggingPriority(.required, for: .horizontal)
        return row
    }

    private func segmentedPage() {
        for (name, variant) in [("brand", SXXWSegmentedVariant.brand), ("neutral", .neutral), ("ghost", .ghost)] {
            var views: [UIView] = []
            for (label, size) in [("sm · 内容宽度", SXXWSegmentedSize.small), ("md · 等宽分配", .medium)] {
                let control = try! SXXWSegmented(options: sampleOptions(), value: segmentValue,
                                               variant: variant, size: size, theme: theme)
                control.onValueChanged = { [weak self] value in self?.setSegment(value, userEvent: true) }
                control.onReselect = { [weak self] _ in self?.record("再次选择当前项") }
                segments.append(control)
                views.append(note(label)); views.append(control)
            }
            card(name, "同一受控值，不可用选项保持禁用。", views)
        }
        card("动态布局与失配值", "外部值缺失时清除选中，不自动跳到第一项。",
             [action("同数量重排") { [weak self] in
                 guard let self else { return }; self.reversed.toggle()
                 let options = self.reversed ? Array(sampleOptions().reversed()) : sampleOptions()
                 self.segments.forEach { try? $0.setOptions(options) }; self.record("已重排选项")
             }, action("设置失配值") { [weak self] in self?.setSegment(.missing, userEvent: false) },
              action("恢复选择") { [weak self] in self?.setSegment(.first, userEvent: false) }])
    }
    private func setSegment(_ value: SampleChoice, userEvent: Bool) {
        segmentValue = value; segments.forEach { $0.value = value }
        if userEvent { record("已选择\(value == .first ? "选项一" : "选项二")") }
        else { feedback(value == .missing ? "外部值不在选项中" : "已恢复外部值") }
    }

    private func cardPage() {
        let content = column([CatalogLabel("内容容器", theme: theme, style: .section),
                              note("卡片不自动成为按钮，内容、动作与裁剪由宿主决定。")])
        let card = SXXWCard(content: content, theme: theme)
        self.card("基础卡片", "通过同一 theme 消费表面、边框与圆角。", [card,
            action("切换内边距") { [weak card] in guard let card else { return }; card.padding = card.padding == 16 ? 24 : 16 },
            action("切换边框") { [weak card] in card?.showsBorder.toggle() }])
    }
    private func badgePage() {
        let tones: [(String, SXXWBadgeKind)] = [("信息", .info), ("成功", .success), ("警告", .warning), ("错误", .error)]
        card("文字状态", "文字补足颜色语义；不是计数角标或消息红点。",
             tones.map { leading(SXXWBadge($0.0, kind: $0.1, theme: theme)) })
    }
    private func dividerPage() {
        let vertical = SXXWDivider(axis: .vertical, theme: theme)
        vertical.heightAnchor.constraint(equalToConstant: 32).isActive = true
        let split = UIStackView(arrangedSubviews: [note("左侧内容"), vertical, note("右侧内容")])
        split.axis = .horizontal; split.spacing = 16; split.alignment = .center
        card("横向与纵向", "装饰性分隔不增加额外读屏节点。",
             [note("上方内容"), SXXWDivider(theme: theme), note("下方内容"), split])
    }
    private func statePage() {
        let empty = SXXWEmpty(title: "暂无内容", message: "标题、说明和操作由宿主提供。",
                             image: UIImage(systemName: "tray"), actionTitle: "添加示例", theme: theme) { [weak self] in
            self?.record("收到添加请求")
        }
        let error = SXXWStateView(kind: .error, title: "暂时无法显示",
                                 message: "重试只报告意图，不自动发起请求。",
                                 actionTitle: "重试", theme: theme) { [weak self] in self?.record("收到重试请求") }
        let loading = SXXWStateView(kind: .loading, title: "正在加载", loadingAccessibleName: "加载中", theme: theme)
        card("空内容", "通用空态，不包含账户或钱包语义。", [empty])
        card("错误与加载", "由宿主明确提供当前状态。", [error, loading])
    }
    private func skeletonPage() {
        let content = SXXWInput(text: "保留的内容", label: "同一输入实例", theme: theme)
        content.textField.accessibilityIdentifier = "elements-skeleton-input"
        let placeholders = column([SXXWSkeleton(height: 20, theme: theme), SXXWSkeleton(height: 12, theme: theme)], spacing: 8)
        let skeleton = SXXWSkeletonView(isLoading: false, skeleton: placeholders, content: content, theme: theme)
        card("内容与骨架", "先编辑内容，再切换 loading；内容实例保留，加载中隔离交互和语义。",
             [skeleton, action("切换加载", id: "elements-skeleton-toggle") { [weak skeleton] in skeleton?.isLoading.toggle() },
              action("切换静态预览") { [weak skeleton] in skeleton?.animates.toggle() }])
    }
    private func progressPage() {
        let progress = SXXWProgress(accessibleName: "正在加载", theme: theme)
        card("圆形不定进度", "不显示虚构比例；暂停动画不表示任务已完成。",
             [leading(progress), action("暂停 / 继续") { [weak progress] in progress?.isAnimating.toggle() }])
    }

    private func modalPage(sheet: Bool) {
        let open = SXXWButton(sheet ? "打开底部面板" : "打开对话框", theme: theme)
        open.accessibilityIdentifier = sheet ? "elements-open-sheet" : "elements-open-dialog"
        open.onPress = { [weak self, weak open] in self?.modalTrigger = open; self?.showDialog(asSheet: sheet) }
        var controls = [leading(open)]
        if sheet {
            controls.append(action("打开选项面板", variant: .outlined, id: "elements-open-choices") { [weak self] in self?.showChoices() })
        }
        card(sheet ? "内容与选项" : "确认与取消", "打开、提交和取消都有明确结果；由宿主决定何时结束异步操作。", controls)
    }
    private func showDialog(asSheet: Bool) {
        let field = SXXWInput(label: "面板内输入", placeholder: "检查键盘避让与输入", theme: theme)
        let body = column([CatalogLabel("请确认示例内容", theme: theme),
                           note("正文可滚动，确认只交付一次；取消不提交输入。"), field])
        let controller: SXXWDialogController<String>
        if asSheet {
            controller = SXXWSheetController(title: "底部内容面板", content: body, theme: theme) { [weak self] in self?.recordResult($0) }
        } else {
            controller = SXXWDialogController(title: "示例对话框", content: body, theme: theme) { [weak self] in self?.recordResult($0) }
        }
        controller.restoresFocusTo = modalTrigger
        controller.dismissesOnBackdrop = true
        _ = controller.addAction("确认") { [weak controller] in controller?.finish(.value("已确认")) }
        _ = controller.addAction("取消", variant: .text) { [weak controller] in controller?.cancel(.cancelButton) }
        present(controller, animated: true)
    }
    private func showChoices() {
        let sheet = try! SXXWChoiceSheetController(title: "选择一项", options: sampleOptions(), selected: .first,
                                                  cancelTitle: "取消选择", theme: theme) { [weak self] in self?.recordResult($0) }
        present(sheet, animated: true)
    }
    private func recordResult<T>(_ result: SXXWPresentationResult<T>) {
        switch result {
        case .value: record("已提交选择")
        case .cancelled: record("已取消，未提交选择")
        }
    }
    private func menuPage() {
        let menu = try! SXXWMenuButton("选择一项", options: sampleOptions(), theme: theme)
        menu.onSelect = { [weak self] choice in self?.record(choice == .first ? "选项一" : "选项二") }
        let disabled = try! SXXWMenuButton<SampleChoice>("全禁用菜单", options: [.init(.disabled, title: "不可选择", isEnabled: false)], theme: theme)
        card("锚定菜单", "空或全禁用时不开；关闭菜单不产生选择。", [leading(menu), leading(disabled)])
    }
    private func appBarPage() {
        let bar = SXXWAppBar(title: "内容标题", leadingTitle: "返回", theme: theme)
        bar.onLeadingPress = { [weak self] in self?.record("收到返回请求") }
        bar.actions.addArrangedSubview(SXXWButton("完成", variant: .text, size: .small, theme: theme) { [weak self] in self?.record("完成操作") })
        card("标题与操作", "返回只报告宿主意图，不管理另一套导航栈。", [bar])
    }
    private func tabPage() {
        let equal = try! SXXWTabBar(options: sampleOptions(), value: .first, theme: theme)
        equal.isScrollable = false
        equal.accessibilityIdentifier = "elements-tabs"
        equal.onValueChanged = { [weak equal, weak self] value in equal?.value = value; self?.record("标签变化") }
        equal.onReselect = { [weak self] _ in self?.record("再次选择当前标签") }
        let scrolling = try! SXXWTabBar(options: sampleOptions(), value: .first, theme: theme)
        scrolling.isScrollable = true
        scrolling.onValueChanged = { [weak scrolling] in scrolling?.value = $0 }
        card("等宽与滚动", "只管理标签选择，不拥有内容页；外部失配不选第一项。",
             [equal, scrolling, action("设置失配值") { [weak equal] in equal?.value = .missing },
              action("恢复选择") { [weak equal] in equal?.value = .first }])
    }
    private func overlayPage() {
        let layers = SXXWLayers(theme: theme)
        layers.heightAnchor.constraint(equalToConstant: 160).isActive = true
        layers.add(CatalogLabel("基础层内容", theme: theme), at: .base)
        let overlay = SXXWOverlay(theme: theme)
        overlay.onBackgroundPress = { [weak self] in self?.record("收到背景点击请求") }
        layers.add(overlay, at: .overlay)
        let foreground = CatalogPassthroughView()
        let button = SXXWButton("前景操作", size: .small, theme: theme) { [weak self] in self?.record("触发前景，未触发背景") }
        button.translatesAutoresizingMaskIntoConstraints = false; foreground.addSubview(button)
        NSLayoutConstraint.activate([button.centerXAnchor.constraint(equalTo: foreground.centerXAnchor),
                                     button.centerYAnchor.constraint(equalTo: foreground.centerYAnchor)])
        layers.add(foreground, at: .modal)
        foreground.isUserInteractionEnabled = true
        card("蒙层与前景", "蒙层只报告背景点击；显示、隐藏和模糊均由宿主决定。",
             [layers, action("显示 / 隐藏蒙层") { [weak overlay] in overlay?.isHidden.toggle() },
              action("切换背景模糊") { [weak overlay] in overlay?.usesBlur.toggle() }])
    }
}
