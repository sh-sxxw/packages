import UIKit
import SwiftUI
import SXXWElementsSwiftUI

/// Example chrome composes SwiftUI; every demonstrated element is the existing UIKit object.
struct ElementsSwiftUISample: View {
    @ObservedObject var theme: SXXWUIKitTheme
    @Environment(\.colorScheme) private var colorScheme
    let section: CatalogSection
    @State private var text = ""
    @State private var search = ""
    @State private var password = ""
    @State private var visible = false
    @State private var checked = false
    @State private var switched = false
    @State private var selected: SampleChoice? = .first
    @State private var loading = false
    @State private var skeletonLoading = true
    @State private var counter = 0
    @State private var feedback = "尚无操作"
    @State private var dialogPresented = false
    @State private var sheetPresented = false
    @State private var choicesPresented = false
    @State private var reverseOptions = false
    @State private var tabDivider = true
    @State private var stateKind = SXXWStateKind.empty
    private var options: [SXXWElementOption<SampleChoice>] { reverseOptions ? sampleOptions().reversed() : sampleOptions() }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                nativeText(section.title, style: .title)
                nativeText(section.detail, style: .caption)
                HStack(spacing: 8) {
                    SXXWButtonView("系统", variant: .text, theme: theme) { try? theme.controller.setMode(.system) }
                    SXXWButtonView("亮色", variant: .text, theme: theme) { try? theme.controller.setMode(.light) }
                    SXXWButtonView("暗色", variant: .text, theme: theme) { try? theme.controller.setMode(.dark) }
                }.frame(minHeight: 44)
                nativeText("点击次数：\(counter) · \(feedback)", style: .caption)
                examples
            }
            .frame(maxWidth: 820, alignment: .leading)
            .padding(.horizontal, 20).padding(.vertical, 24)
        }
        .background(Color(theme.dynamicColor(.backgroundPage)).edgesIgnoringSafeArea(.bottom))

        .background(dialogHost.frame(width: 0, height: 0))
        .background(sheetHost.frame(width: 0, height: 0))
        .background(choiceHost.frame(width: 0, height: 0))
    }
    private func nativeText(_ value: String, style: CatalogLabel.Style = .body) -> some View {
        SXXWUIKitElement(theme: theme, make: { CatalogLabel(value, theme: $0, style: style) }, update: { $0.text = value })
            .fixedSize(horizontal: false, vertical: true)
    }
    private func record(_ value: String) { counter += 1; feedback = value }
    private var examples: AnyView {
        switch section {
        case .radio,.mixedCheckbox,.slider,.datePicker,.dateRangePicker,.monthGrid,.popup,.tooltip,.valueProgress,.countBadge,.numberInput,.inputPair:
            return AnyView(P1SwiftUISample(theme: theme,section: section))
        case .button:
            return AnyView(VStack(spacing: 24) {
                preview("基础样式 · 点击可用按钮查看反馈") {
                    VStack(alignment: .leading, spacing: 12) {
                        SXXWButtonView("品牌按钮", theme: theme) { record("品牌按钮") }.fixedSize(horizontal: true, vertical: true)
                        SXXWButtonView("中性按钮", variant: .tonal, theme: theme) { record("中性按钮") }.fixedSize(horizontal: true, vertical: true)
                        SXXWButtonView("描边按钮", variant: .outlined, theme: theme) { record("描边按钮") }.fixedSize(horizontal: true, vertical: true)
                        SXXWButtonView("文字按钮", variant: .text, theme: theme) { record("文字按钮") }.fixedSize(horizontal: true, vertical: true)
                    }
                }
                preview("五档视觉，至少44pt独立触控区") {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(SXXWElementSize.allCases, id: \.rawValue) { size in
                            SXXWButtonView("\(Int(size.rawValue)) pt", size: size, theme: theme) { record("尺寸\(Int(size.rawValue))") }.fixedSize(horizontal: true, vertical: true)
                        }
                    }
                }
                preview("禁用与加载 · 加载不会更换按钮实例") {
                    VStack(alignment: .leading, spacing: 8) {
                        SXXWButtonView("禁用按钮", theme: theme) { record("不应触发") }.disabled(true).fixedSize(horizontal: true, vertical: true)
                        SXXWButtonView("加载按钮", isLoading: loading, theme: theme) { loading = true }.fixedSize(horizontal: true, vertical: true)
                        SXXWButtonView("结束加载", variant: .text, theme: theme) { loading = false }.fixedSize(horizontal: true, vertical: true)
                    }
                }
            })
        case .iconButton:
            return AnyView(preview("可访问名称与提示由宿主提供") {
                SXXWIconButtonView(image: UIImage(systemName: "heart")!, accessibleName: "收藏", theme: theme) { record("收藏") }.frame(width: 64, height: 48)
            })
        case .input:
            return AnyView(VStack(spacing: 24) {
                preview("标准输入 · 清除仅发送一次文本变化") { SXXWInputView(text: $text, label: "标准输入", placeholder: "输入中文后切换外观", hint: "宿主持有文本与校验状态", clearAccessibleName: "清除输入", theme: theme).frame(minHeight: 90) }
                preview("错误与只读") { VStack(alignment: .leading, spacing: 12) {
                    SXXWInputView(text: $text, label: "外部错误", error: "请检查输入内容", theme: theme).frame(minHeight: 90)
                    SXXWInputView(text: $text, label: "只读内容", isReadOnly: true, theme: theme).frame(minHeight: 66)
                } }
            })
        case .searchInput:
            return AnyView(preview("搜索不自动去空格、防抖或请求") { SXXWSearchInputView(text: $search, placeholder: "搜索内容", accessibleName: "搜索", theme: theme) { record("搜索：\($0)") }.frame(minHeight: 44) })
        case .secureInput:
            return AnyView(preview("切换显隐不改变文本、焦点与选择") { SXXWSecureInputView(text: $password, isVisible: $visible, label: "安全输入", visibilityAccessibleName: "切换显示", theme: theme).frame(minHeight: 66) })
        case .checkbox:
            return AnyView(preview("受控二态 · 标签与方框共享一次事件") { VStack(alignment: .leading, spacing: 12) {
                SXXWCheckboxView("交互选项", value: $checked, theme: theme)
                SXXWCheckboxView("已选禁用", value: .constant(true), theme: theme).disabled(true)
                SXXWCheckboxView("未选禁用", value: .constant(false), theme: theme).disabled(true)
            } })
        case .toggle:
            return AnyView(VStack(spacing: 24) {
                preview("两种尺寸共用同一个受控值") { HStack(spacing: 24) {
                    SXXWSwitchView(value: $switched, accessibleName: "中号开关", theme: theme).frame(width: 48, height: 44)
                    SXXWSwitchView(value: $switched, accessibleName: "小号开关", size: .small, theme: theme).frame(width: 48, height: 44)
                    SXXWSwitchView(value: .constant(true), accessibleName: "禁用开关", theme: theme).disabled(true).frame(width: 48, height: 44)
                } }
                SXXWButtonView("程序更新", variant: .tonal, theme: theme) { switched.toggle() }
            })
        case .segmented:
            return AnyView(VStack(spacing: 24) {
                preview("品牌 / 中性 / 透明 × 两种尺寸") { VStack(alignment: .leading, spacing: 12) {
                    ForEach(0..<6, id: \.self) { index in
                        SXXWSegmentedView(options: options, value: $selected, variant: index % 3 == 0 ? .brand : index % 3 == 1 ? .neutral : .ghost, size: index < 3 ? .small : .medium, theme: theme) { record("分段重选：\($0.rawValue)") }.frame(minHeight: 44)
                    }
                } }
                SXXWButtonView("重排选项", variant: .tonal, theme: theme) { reverseOptions.toggle() }
                SXXWButtonView("失配值与恢复", variant: .text, theme: theme) { selected = selected == .missing ? .first : .missing }
            })
        case .card:
            return AnyView(preview("内容卡片默认不承担操作语义") {
                SXXWCardView(theme: theme, makeContent: { CatalogLabel("内容由宿主提供", theme: theme) }, updateContent: { $0.text = "当前点击次数：\(counter)" }).frame(minHeight: 76)
            })
        case .badge:
            return AnyView(preview("状态标签使用文字补足颜色含义") { VStack(alignment: .leading, spacing: 12) {
                SXXWBadgeView("信息", theme: theme).fixedSize(); SXXWBadgeView("成功", kind: .success, theme: theme).fixedSize()
                SXXWBadgeView("警告", kind: .warning, theme: theme).fixedSize(); SXXWBadgeView("错误", kind: .error, theme: theme).fixedSize()
            } })
        case .divider:
            return AnyView(preview("横向 / 纵向装饰分隔，不制造读屏节点") { VStack(spacing: 20) {
                SXXWDividerView(theme: theme).frame(height: 1)
                SXXWDividerView(inset: 16, theme: theme).frame(height: 1)
                SXXWDividerView(axis: .vertical, theme: theme).frame(width: 1, height: 60)
            } })
        case .state:
            return AnyView(VStack(spacing: 24) {
                preview("空态、错误、加载只消费宿主状态") { SXXWStateElementView(kind: stateKind, title: stateKind == .empty ? "暂无内容" : stateKind == .error ? "加载失败" : "正在加载", message: "标题、说明和动作由宿主提供。", actionTitle: "重试", theme: theme) { record("重试请求") }.frame(minHeight: 180) }
                SXXWButtonView("切换状态", variant: .tonal, theme: theme) { stateKind = stateKind == .empty ? .error : stateKind == .error ? .loading : .empty }
            })
        case .skeleton:
            return AnyView(VStack(spacing: 24) {
                preview("保留同一内容实例，加载时隔离交互与语义") {
                    SXXWSkeletonContentView(isLoading: skeletonLoading, theme: theme, makePlaceholder: { SXXWSkeleton(height: 24, theme: theme) }, makeContent: { CatalogLabel("保留的内容", theme: theme) }, updateContent: { $0.text = "当前次数：\(counter)" }).frame(minHeight: 48)
                }
                SXXWButtonView("切换骨架", variant: .tonal, theme: theme) { skeletonLoading.toggle() }
            })
        case .progress:
            return AnyView(preview("不定进度不推断请求完成，也不显示虚构百分比") { SXXWProgressView(accessibleName: "加载中", theme: theme).frame(width: 32, height: 32) })
        case .dialog:
            return AnyView(preview("确认 / 取消分别交付，关闭结果最多一次") { SXXWButtonView("打开对话框", theme: theme) { dialogPresented = true } })
        case .sheet:
            return AnyView(preview("底部内容与类型化选项共用UIKit呈现") { VStack(alignment: .leading, spacing: 12) {
                SXXWButtonView("打开底部面板", theme: theme) { sheetPresented = true }
                SXXWButtonView("打开选项面板", variant: .tonal, theme: theme) { choicesPresented = true }
            } })
        case .menu:
            return AnyView(preview("取消不提交，禁用项不回调") { SXXWMenuView("打开菜单", options: sampleOptions(), theme: theme) { record("菜单：\($0.rawValue)") }.frame(minHeight: 48) })
        case .appBar:
            return AnyView(preview("顶部栏只报告返回请求，不创建导航栈") { SXXWAppBarView(title: "宿主标题", leadingTitle: "返回请求", theme: theme, onLeading: { record("返回请求") }).frame(minHeight: 56) })
        case .tabBar:
            return AnyView(VStack(spacing: 24) {
                preview("内容宽度滚动 · 整项下划线与文字/图标同色过渡") {
                    SXXWTabBarView(options: [SXXWElementOption(.first,title: "第一个较长标签",image: UIImage(systemName: "square.grid.2x2")),SXXWElementOption(.second,title: "第二个较长标签",image: UIImage(systemName: "square.on.square")),SXXWElementOption(.disabled,title: "不可选择",isEnabled: false)],value: $selected,showDivider: tabDivider,theme: theme) { record("标签重选：\($0.rawValue)") }.frame(minHeight: 48)
                }
                preview("等宽标签 · 受控选择与重选分开，缺失值不选首项") { SXXWTabBarView(options: sampleOptions(),value: $selected,isScrollable: false,showDivider: tabDivider,theme: theme) { record("标签重选：\($0.rawValue)") }.frame(minHeight: 48) }
                SXXWButtonView("程序设置第二项",variant: .tonal,theme: theme) { selected = .second }
                SXXWButtonView("设置未匹配值",variant: .tonal,theme: theme) { selected = .missing }
                SXXWButtonView("切换底部分隔线",variant: .tonal,theme: theme) { tabDivider.toggle() }
            })
        case .liquidGlassTabBar:
            return AnyView(EmptyView()) // The catalog opens a dedicated tab container.
        case .overlay:
            return AnyView(VStack(spacing: 24) {
                preview("蒙层只报告点击，不自动关闭") { SXXWOverlayView(theme: theme) { record("蒙层点击请求") }.frame(height: 72) }
                preview("层级仅作用于当前容器") { SXXWLayerStackView(theme: theme, makeLayers: { layers in
                    layers.add(CatalogLabel("基础层内容", theme: theme), at: .base)
                    let overlay = SXXWOverlay(theme: theme); overlay.opacity = 0.15; layers.add(overlay, at: .overlay)
                }).frame(height: 72) }
            })
        }
    }
    private func preview<Content: View>(_ caption: String, @ViewBuilder content: () -> Content) -> some View {
        NativePreviewCard(caption: caption, theme: theme, content: content().frame(maxWidth: .infinity, alignment: .leading))
    }
    private var dialogHost: some View {
        SXXWModalHost<String>(isPresented: $dialogPresented, theme: theme, make: { theme, completion in
            let dialog = SXXWDialogController<String>(title: "示例对话框", content: CatalogLabel("正文由宿主构建，异步操作不会自动关闭。", theme: theme), theme: theme, onResult: completion)
            _ = dialog.addAction("确认") { [weak dialog] in dialog?.finish(.value("确认")) }
            _ = dialog.addAction("取消", variant: .text) { [weak dialog] in dialog?.cancel(.cancelButton) }
            return dialog
        }, onResult: { result in switch result { case .value: record("已确认"); case .cancelled: record("已取消") } })
    }
    private var sheetHost: some View {
        SXXWModalHost<String>(isPresented: $sheetPresented, theme: theme, make: { theme, completion in
            let sheet = SXXWSheetController<String>(title: "底部内容面板", content: CatalogLabel("这里可放置可滚动正文。", theme: theme), theme: theme, onResult: completion)
            _ = sheet.addAction("关闭面板", variant: .text) { [weak sheet] in sheet?.cancel(.cancelButton) }; return sheet
        }, onResult: { _ in record("底部面板关闭") })
    }
    private var choiceHost: some View {
        SXXWModalHost<SampleChoice>(isPresented: $choicesPresented, theme: theme, make: { theme, completion in
            try! SXXWChoiceSheetController(title: "选择一项", options: sampleOptions(), selected: selected, cancelTitle: "取消选择", theme: theme, onResult: completion)
        }, onResult: { result in switch result { case .value(let value): selected = value; record("选择：\(value.rawValue)"); case .cancelled: record("取消选择") } })
    }
}

private struct NativePreviewCard<Content: View>: UIViewControllerRepresentable {
    let caption: String
    @ObservedObject var theme: SXXWUIKitTheme
    let content: Content
    func makeUIViewController(context: Context) -> PreviewHost<Content> { PreviewHost(caption: caption, theme: theme, content: content) }
    func updateUIViewController(_ controller: PreviewHost<Content>, context: Context) { controller.setTheme(theme); controller.host.rootView = content }
    @available(iOS 16.0, *)
    func sizeThatFits(_ proposal: ProposedViewSize, uiViewController: PreviewHost<Content>, context: Context) -> CGSize? {
        let width = proposal.width ?? 340
        return uiViewController.fittingSize(width: width)
    }
}

@MainActor
private final class PreviewHost<Content: View>: SXXWThemeViewController {
    let host: UIHostingController<Content>
    private let caption: String
    init(caption: String, theme: SXXWUIKitTheme, content: Content) { self.caption = caption; host = UIHostingController(rootView: content); super.init(theme: theme) }
    required init?(coder: NSCoder) { fatalError("Use init") }
    override func viewDidLoad() {
        super.viewDidLoad(); addChild(host); host.view.backgroundColor = .clear
        if #available(iOS 16.0, *) { host.sizingOptions = [.intrinsicContentSize] }
        let card = CatalogPreviewCard(title: caption, content: host.view, theme: theme)
        card.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(card)
        NSLayoutConstraint.activate([card.topAnchor.constraint(equalTo: view.topAnchor), card.bottomAnchor.constraint(equalTo: view.bottomAnchor), card.leadingAnchor.constraint(equalTo: view.leadingAnchor), card.trailingAnchor.constraint(equalTo: view.trailingAnchor)])
        host.didMove(toParent: self)
    }
    func fittingSize(width: CGFloat) -> CGSize {
        loadViewIfNeeded()
        let content = host.sizeThatFits(in: CGSize(width: max(1, width - 40), height: 10000))
        let text = theme.resolve(for: traitCollection).font(.bodySmall)
        let height = (caption as NSString).boundingRect(with: CGSize(width: max(1, width - 32), height: 10000), options: [.usesLineFragmentOrigin], attributes: [.font: text], context: nil).height
        return CGSize(width: width, height: ceil(content.height + 48 + height + 21))
    }
    override func applyTheme(_ resolved: SXXWResolvedTheme) { view.backgroundColor = .clear }
}

@MainActor
final class ElementsSwiftUIHostController: UIHostingController<ElementsSwiftUISample> {
    private let theme: SXXWUIKitTheme
    private var observation: SXXWThemeObservation?
    private var themeButton: SXXWIconButton?
    private let headerTitle = UILabel()
    init(theme: SXXWUIKitTheme, section: CatalogSection) {
        self.theme = theme
        super.init(rootView: ElementsSwiftUISample(theme: theme, section: section))
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init") }
    override func viewDidLoad() {
        super.viewDidLoad()
        let button = try! SXXWIconButton(image: UIImage(systemName: "moon")!, accessibleName: "切换暗色预览", theme: theme)
        button.accessibilityIdentifier = "elements-theme-toggle"
        button.onPress = { [weak self] in
            guard let self else { return }
            let appearance = self.theme.resolve(for: self.traitCollection).appearance
            try? self.theme.controller.setMode(appearance == .dark ? .light : .dark)
        }
        themeButton = button; navigationItem.rightBarButtonItem = UIBarButtonItem(customView: button)
        headerTitle.text = title; navigationItem.titleView = headerTitle
        observation = try? theme.controller.observe(deliverCurrent: false) { [weak self] _ in self?.refreshHeader() }
        refreshHeader()
    }
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) { super.traitCollectionDidChange(previousTraitCollection); refreshHeader() }
    private func refreshHeader() {
        let resolved = theme.resolve(for: traitCollection)
        headerTitle.text = title; headerTitle.font = resolved.font(.titleMedium); headerTitle.textColor = resolved.color(.contentPrimary)
        headerTitle.sizeToFit()
        let dark = resolved.appearance == .dark
        themeButton?.image = UIImage(systemName: dark ? "sun.max" : "moon")
        themeButton?.accessibilityLabel = dark ? "切换亮色预览" : "切换暗色预览"
    }
}
