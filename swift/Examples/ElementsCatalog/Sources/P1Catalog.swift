import UIKit
import SwiftUI
import SXXWElementsSwiftUI
import SXXWElementsUIKit

private let p1Month = try! SXXWCivilDate(key: "2026-12-01")
private let p1Weekdays = ["一","二","三","四","五","六","日"]
private let timeCounts = [1, 0, 0, 0, 1, 0, 7, 14, 24, 8, 4, 6, 15, 9, 3, 10, 14, 24, 17, 6, 7, 3, 1, 0]
private let timeLabels = ["00", "06", "12", "18", "24"]
private func clockLabel(_ value: Int) -> String { String(format: "%02d:%02d", value / 3600, value / 60 % 60) }
private func intervalLabel(_ range: ClosedRange<Int>) -> String {
    clockLabel(range.lowerBound) + " – " + clockLabel(range.upperBound)
}
private func p1Day(_ day: Int) -> SXXWCivilDate { try! .init(year: 2026,month: 12,day: day) }
private func p1Constraints(_ additional: SXXWCivilDate? = nil) -> SXXWDateConstraints {
    var disabled: Set<SXXWCivilDate> = [p1Day(10)]; if let additional { disabled.insert(additional) }
    return try! .init(minimum: try! .init(key: "2026-11-01"),maximum: try! .init(key: "2027-02-28"),disabledDates: disabled)
}

/// Both catalog hosts use the same date bounds and retain the selection across page changes.
struct CatalogMonth {
    static let caption = "实心圆表示已完成，空心圆表示已安排。\n六边形标注重要日期，10 日待定。"
    private(set) var month = p1Month
    private var selection = p1Day(3)
    var title: String { "\(month.year)年\(month.month)月" }
    var current: SXXWMonthGrid.Page { page(month) }
    var previous: SXXWMonthGrid.Page? { neighbor(-1).map(page) }
    var next: SXXWMonthGrid.Page? { neighbor(1).map(page) }

    mutating func move(_ offset: Int) {
        if let target = neighbor(offset) { month = target }
    }

    mutating func select(_ day: Int) {
        if let date = try? SXXWCivilDate(year: month.year, month: month.month, day: day) { selection = date }
    }

    private func neighbor(_ offset: Int) -> SXXWCivilDate? {
        guard let target = month.addingMonths(offset), p1Constraints().allows(target) else { return nil }
        return target
    }

    private func page(_ date: SXXWCivilDate) -> SXXWMonthGrid.Page {
        let count = SXXWCivilDate.days(in: date.month, year: date.year)
        let days = (1...count).map { day -> SXXWMonthGrid.Day in
            let marker: SXXWMonthGrid.Marker
            let value: String?
            switch day {
            case 3, 17: (marker, value) = (.dot, "已完成")
            case 6, 20: (marker, value) = (.ring, "已安排")
            case 10: (marker, value) = (.ellipsis, "待定")
            case 12, 24: (marker, value) = (.hexagon, "重要日期")
            default: (marker, value) = (.none, nil)
            }
            return .init(title: String(day), marker: marker, isEnabled: day != 10,
                         accessibilityLabel: "\(date.year)年\(date.month)月\(day)日", accessibilityValue: value,
                         accessibilityIdentifier: "month-grid-\(date.year)-\(date.month)-\(day)")
        }
        return .init(month: date, firstWeekday: 2, weekdayLabels: p1Weekdays, days: days,
                     selectedDay: selection.firstOfMonth == date ? selection.day : nil)
    }
}

/// One bounded demo continuation; leaving a page cancels it without retaining a control.
@MainActor
private final class P1DemoScheduler: ObservableObject {
    private var pending: DispatchWorkItem?
    private var generation = 0
    weak var datePicker: SXXWDatePicker?
    weak var rangePicker: SXXWDateRangePicker?
    func play(_ mode: Int,flip: @escaping () -> Void,reduce: @escaping (Bool) -> Void) {
        cancel()
        if mode == 2 { reduce(false) }
        flip()
        guard mode != 0 else { return }
        let ticket = generation
        let item = DispatchWorkItem { [weak self] in
            guard let self,self.generation == ticket else { return }
            self.pending = nil
            if mode == 1 { flip() } else { reduce(true) }
        }
        pending = item
        DispatchQueue.main.asyncAfter(deadline: .now()+0.06,execute: item)
    }
    func cancel() { generation += 1; pending?.cancel(); pending = nil }
    func closeTriggers() {
        datePicker?.close(.hostRemoved); rangePicker?.close(.hostRemoved)
    }
}

/// Fits the three demo actions on one row, and keeps full labels at narrow widths.
@MainActor
private final class P1MotionButtons: SXXWElementView {
    private let stack = UIStackView()
    private var buttons: [SXXWButton] = []
    var onPlay: ((Int) -> Void)?
    override init(theme: SXXWUIKitTheme) {
        super.init(theme: theme); stack.spacing = 8; stack.distribution = .fillEqually; stack.translatesAutoresizingMaskIntoConstraints = false; addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: leadingAnchor),stack.trailingAnchor.constraint(equalTo: trailingAnchor),stack.topAnchor.constraint(equalTo: topAnchor),stack.bottomAnchor.constraint(equalTo: bottomAnchor)])
        for (mode,title) in ["播放对应动画","快速反向","中途减弱动画"].enumerated() {
            let button = SXXWButton(title,variant: .tonal,size: .extraSmall,theme: theme) { [weak self] in self?.onPlay?(mode) }; buttons.append(button); stack.addArrangedSubview(button)
        }
    }
    required init?(coder: NSCoder) { fatalError("Use init") }
    private var rowWidth: CGFloat {
        let padding = SXXWButtonDimensions.recipe(.extraSmall).horizontalPadding*2
        let natural = buttons.map { max(44,$0.titleLabel.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude,height: CGFloat.greatestFiniteMagnitude)).width+padding) }.max() ?? 44
        return natural*3+16
    }
    private func chooseAxis(_ width: CGFloat) { let next: NSLayoutConstraint.Axis = width >= rowWidth ? .horizontal : .vertical; if stack.axis != next { stack.axis = next; invalidateIntrinsicContentSize() } }
    override func layoutSubviews() { chooseAxis(bounds.width); super.layoutSubviews() }
    override var intrinsicContentSize: CGSize { fitting(bounds.width > 0 ? bounds.width : rowWidth) }
    private func fitting(_ width: CGFloat) -> CGSize { chooseAxis(width); let size = stack.systemLayoutSizeFitting(CGSize(width: width,height: 0),withHorizontalFittingPriority: .required,verticalFittingPriority: .fittingSizeLevel); return CGSize(width: width,height: max(44,size.height)) }
    override func systemLayoutSizeFitting(_ size: CGSize,withHorizontalFittingPriority h: UILayoutPriority,verticalFittingPriority v: UILayoutPriority) -> CGSize { fitting(size.width > 0 ? size.width : rowWidth) }
    override func applyTheme(_ t: SXXWResolvedTheme) { buttons.forEach { $0.setTheme(theme) }; invalidateIntrinsicContentSize(); setNeedsLayout() }
}

/// Demo-only lifecycle access for programmatic open/close; UIKit owns the calendar.
private struct P1DateDemoBridge<Native: SXXWElementView>: UIViewRepresentable {
    @ObservedObject var theme: SXXWUIKitTheme
    @Environment(\.accessibilityReduceMotion) private var systemMotion
    @Environment(\.sxxwReducedMotion) private var hostMotion
    @Environment(\.layoutDirection) private var direction
    let make: (SXXWUIKitTheme) -> Native
    let update: (Native,Bool) -> Void
    let remove: (Native) -> Void
    init(theme: SXXWUIKitTheme,make: @escaping (SXXWUIKitTheme) -> Native,update: @escaping (Native,Bool) -> Void,remove: @escaping (Native) -> Void) { self.theme = theme; self.make = make; self.update = update; self.remove = remove }
    final class Coordinator {
        var remove: (Native) -> Void
        init(remove: @escaping (Native) -> Void) { self.remove = remove }
    }
    func makeCoordinator() -> Coordinator { Coordinator(remove: remove) }
    func makeUIView(context: Context) -> Native { make(theme) }
    func updateUIView(_ view: Native,context: Context) {
        context.coordinator.remove = remove; view.setTheme(theme); view.prefersReducedMotion = systemMotion || hostMotion
        view.semanticContentAttribute = direction == .rightToLeft ? .forceRightToLeft : .forceLeftToRight; update(view,context.environment.isEnabled)
    }
    @available(iOS 16.0, *) func sizeThatFits(_ proposal: ProposedViewSize,uiView: Native,context: Context) -> CGSize? {
        let fit = uiView.systemLayoutSizeFitting(CGSize(width: proposal.width ?? max(0,uiView.intrinsicContentSize.width),height: 0),withHorizontalFittingPriority: proposal.width == nil ? .fittingSizeLevel : .required,verticalFittingPriority: .fittingSizeLevel)
        return CGSize(width: proposal.width ?? max(0,fit.width),height: max(0,fit.height))
    }
    static func dismantleUIView(_ view: Native,coordinator: Coordinator) { coordinator.remove(view) }
}

@MainActor
final class P1CatalogController: SXXWThemeViewController {
    let section: CatalogSection
    let usesSwiftUI: Bool
    private let heading = UILabel()
    init(theme: SXXWUIKitTheme,section: CatalogSection,usesSwiftUI: Bool) { self.section = section; self.usesSwiftUI = usesSwiftUI; super.init(theme: theme) }
    required init?(coder: NSCoder) { fatalError("Use init") }
    override func viewDidLoad() {
        super.viewDidLoad(); heading.text = section.title; heading.adjustsFontForContentSizeCategory = true; heading.accessibilityTraits = .header; navigationItem.titleView = heading
        let body: UIView
        if usesSwiftUI {
            let host = UIHostingController(rootView: SXXWThemeScope(theme: theme) {
                P1SwiftUISample(theme: theme, section: section)
            })
            addChild(host); body = host.view; host.didMove(toParent: self)
        } else {
            let scroll = UIScrollView(); scroll.keyboardDismissMode = .interactive
            let sample = P1UIKitSample(theme: theme,section: section); sample.translatesAutoresizingMaskIntoConstraints = false; scroll.addSubview(sample)
            let fillWidth = sample.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor,constant: -40); fillWidth.priority = .defaultHigh
            NSLayoutConstraint.activate([scroll.contentLayoutGuide.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),sample.leadingAnchor.constraint(greaterThanOrEqualTo: scroll.contentLayoutGuide.leadingAnchor,constant: 20),sample.trailingAnchor.constraint(lessThanOrEqualTo: scroll.contentLayoutGuide.trailingAnchor,constant: -20),sample.centerXAnchor.constraint(equalTo: scroll.frameLayoutGuide.centerXAnchor),sample.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor,constant: 24),sample.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor,constant: -24),sample.widthAnchor.constraint(lessThanOrEqualToConstant: 820),fillWidth])
            body = scroll
        }
        body.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(body)
        NSLayoutConstraint.activate([body.leadingAnchor.constraint(equalTo: view.leadingAnchor),body.trailingAnchor.constraint(equalTo: view.trailingAnchor),body.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),body.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)])
        refreshTheme()
    }
    override func applyTheme(_ t: SXXWResolvedTheme) { super.applyTheme(t); heading.font = t.font(.titleMedium); heading.textColor = t.color(.contentPrimary); heading.invalidateIntrinsicContentSize(); heading.sizeToFit() }
}

struct P1SwiftUISample: View {
    @ObservedObject var theme: SXXWUIKitTheme
    let section: CatalogSection
    @State private var choice: Int? = 1
    @State private var mixed = SXXWCheckboxState.mixed
    @State private var amount = 3.0
    @State private var times = 30600...63900
    @State private var number = "1234.50"
    @State private var first = ""
    @State private var second = ""
    @State private var european = false
    @State private var accept = true
    @State private var reduced = false
    @State private var enabled = true
    @State private var count = 120
    @State private var events = 0
    @State private var feedback = "尚无操作"
    @State private var fraction = 0.25
    @State private var indeterminate = false
    @State private var zero = false
    @State private var dotVisible = true
    @State private var date: SXXWCivilDate? = p1Day(3)
    @State private var calendar = CatalogMonth()
    @State private var range: SXXWDateRange? = try! .init(start: p1Day(3),end: p1Day(5))
    @State private var disableCurrent = false
    @StateObject private var demo = P1DemoScheduler()
    private var sliderBinding: Binding<Double> { Binding(get: { amount },set: { if accept { amount = $0 }; record("滑杆请求 \($0)") }) }
    private var dateBinding: Binding<SXXWCivilDate?> { Binding(get: { date },set: { if accept { date = $0 }; record("日期确认请求") }) }
    private var rangeBinding: Binding<SXXWDateRange?> { Binding(get: { range },set: { if accept { range = $0 }; record("区间确认请求") }) }
    private var numberBinding: Binding<String> { Binding(get: { number },set: { if accept { number = $0 }; record("规范串请求") }) }
    private var firstBinding: Binding<String> { Binding(get: { first },set: { if accept { first = $0 }; record("第一输入请求") }) }
    private var secondBinding: Binding<String> { Binding(get: { second },set: { if accept { second = $0 }; record("第二输入请求") }) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading,spacing: 24) {
                VStack(alignment: .leading,spacing: 8) { nativeText(section.title,style: .title); nativeText(section.detail,style: .detail) }
                HStack { SXXWButtonView("系统",variant: .text,theme: theme) { try? theme.controller.setMode(.system) }; SXXWButtonView("亮色",variant: .text,theme: theme) { try? theme.controller.setMode(.light) }; SXXWButtonView("暗色",variant: .text,theme: theme) { try? theme.controller.setMode(.dark) } }
                SXXWCheckboxView("允许宿主更新",value: $accept,theme: theme)
                SXXWCheckboxView("减弱动画",value: $reduced,theme: theme)
                SXXWCheckboxView("启用控件",value: $enabled,theme: theme)
                examples.environment(\.sxxwReducedMotion,reduced)
                nativeText("事件：\(events) · \(feedback)",style: .detail,identifier: "p1-events")
            }.frame(maxWidth: 820,alignment: .leading).padding(.horizontal,20).padding(.vertical,24)
        }.background(Color(theme.dynamicColor(.backgroundPage)).edgesIgnoringSafeArea(.bottom))
            .onDisappear { demo.cancel(); demo.closeTriggers() }
    }
    private func record(_ message: String) { events += 1; feedback = message }
    private func motion(_ flip: @escaping () -> Void) -> some View {
        SXXWUIKitElement<P1MotionButtons>(theme: theme,make: { P1MotionButtons(theme: $0) },update: { $0.onPlay = { mode in demo.play(mode,flip: flip,reduce: { reduced = $0 }) } })
    }
    private var dateTrigger: some View {
        P1DateDemoBridge<SXXWDatePicker>(theme: theme,make: { theme in
            SXXWDatePicker(value: date,initialMonth: p1Month,constraints: p1Constraints(),placeholder: "选择日期",confirmTitle: "确认日期",cancelTitle: "取消日期",theme: theme)
        },update: { view,environmentEnabled in
            demo.datePicker = view; view.value = date; view.dateConstraints = p1Constraints(disableCurrent ? date : nil); view.initialMonth = p1Month; view.isEnabled = enabled && environmentEnabled; view.weekdayLabels = p1Weekdays
            view.onValueChanged = { [weak view] next in dateBinding.wrappedValue = next; view?.value = dateBinding.wrappedValue }
            view.onResult = { if case .cancelled = $0 { record("日期取消") } }
        },remove: { view in view.onValueChanged = nil; view.close(.hostRemoved) })
    }
    private var rangeTrigger: some View {
        P1DateDemoBridge<SXXWDateRangePicker>(theme: theme,make: { theme in
            SXXWDateRangePicker(value: range,initialMonth: p1Month,constraints: p1Constraints(),placeholder: "选择日期区间",confirmTitle: "确认区间",cancelTitle: "取消区间",theme: theme)
        },update: { view,environmentEnabled in
            demo.rangePicker = view; view.value = range; view.dateConstraints = p1Constraints(); view.initialMonth = p1Month; view.isEnabled = enabled && environmentEnabled; view.weekdayLabels = p1Weekdays
            view.onValueChanged = { [weak view] next in rangeBinding.wrappedValue = next; view?.value = rangeBinding.wrappedValue }
            view.onResult = { if case .cancelled = $0 { record("区间取消") } }
        },remove: { view in view.onValueChanged = nil; view.close(.hostRemoved) })
    }
    private func nativeText(_ text: String,style: CatalogLabel.Style = .state,identifier: String? = nil) -> some View { SXXWUIKitElement<CatalogLabel>(theme: theme,make: { let view = CatalogLabel(text,theme: $0,style: style); view.label.accessibilityIdentifier = identifier; return view },update: { $0.text = text; $0.label.accessibilityIdentifier = identifier }).fixedSize(horizontal: false,vertical: true) }
    private func preview<Content: View>(_ caption: String,@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading,spacing: 0) {
            content().padding(.horizontal,20).padding(.vertical,24).frame(maxWidth: .infinity,alignment: .leading)
            Color(theme.dynamicColor(.borderPrimary)).frame(height: 1)
            nativeText(caption,style: .caption,identifier: "p1-preview-caption").padding(.horizontal,16).padding(.vertical,10).frame(maxWidth: .infinity,alignment: .leading).background(Color(theme.dynamicColor(.backgroundPage)))
        }
            .background(Color(theme.dynamicColor(.backgroundWidget))).overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(theme.dynamicColor(.borderPrimary)),lineWidth: 1)).clipShape(RoundedRectangle(cornerRadius: 8))
    }
    private var examples: AnyView {
        switch section {
        case .radio:
            return AnyView(VStack(alignment: .leading,spacing: 24) {
                preview("单选与重选独立，程序更新无用户事件") { SXXWRadioGroupView(options: [.init(1,title: "选项一"),.init(2,title: "选项二"),.init(3,title: "禁用项",isEnabled: false)],value: Binding(get: { choice },set: { if accept { choice = $0 }; record("单选请求") }),theme: theme) { _ in record("单选重选") }.disabled(!enabled) }
                SXXWButtonView("程序更新单选",variant: .tonal,theme: theme) { choice = choice == 1 ? 2 : 1 }; SXXWButtonView("失配与恢复",variant: .text,theme: theme) { choice = choice == 99 ? 1 : 99 }
            })
        case .mixedCheckbox:
            return AnyView(VStack(alignment: .leading,spacing: 24) {
              motion { mixed = mixed == .unchecked ? .checked : .unchecked }
              preview("未选 → 选中 → 混合 → 未选；禁用项不回调") { VStack(alignment: .leading,spacing: 12) {
                SXXWMixedCheckboxView("三态选项",value: Binding(get: { mixed },set: { if accept { mixed = $0 }; record("三态 \($0.rawValue)") }),theme: theme).disabled(!enabled)
                SXXWMixedCheckboxView("禁用混合态",value: .constant(.mixed),theme: theme).disabled(true)
              } }
              nativeText("当前：\(mixed.rawValue)")
            })
        case .slider:
            return AnyView(VStack(alignment: .leading,spacing: 24) {
                motion { amount = amount == 10 ? 0 : 10 }
                preview("0/3/6/9/10 网格，拖动预览，拒绝后归回宿主") { SXXWSliderView(value: sliderBinding,configuration: try! .init(minimum: 0,maximum: 10,step: 3),accessibleName: "P1滑杆",labels: ["0","2.5","5","7.5","10"],theme: theme,onStart: { _ in record("开始") },onEnd: { _ in record("结束") },onCancel: { _ in record("取消") }).disabled(!enabled) }
                SXXWButtonView("程序更新滑杆",variant: .tonal,theme: theme) { amount = amount == 10 ? 0 : 10 }; nativeText("宿主值：\(amount)")
                preview("拖动两端调整时间，拖动中间平移，轻点查看每小时数量") {
                    SXXWTimeRangeSliderView(
                        duration: 86400, selection: Binding(get: { times }, set: { if accept { times = $0 } }),
                        step: 60, startLabel: "开始时间", endLabel: "结束时间",
                        distribution: timeCounts, labels: timeLabels, valueFormatter: clockLabel,
                        onBarTap: { record("\($0) 时 · \(timeCounts[$0])") }
                    ).disabled(!enabled)
                }
                nativeText(intervalLabel(times))
            })
        case .numberInput:
            return AnyView(VStack(alignment: .leading,spacing: 24) {
                preview("规范串与展示分离，组合输入原样保留") { SXXWNumberInputView(text: numberBinding,label: "规范数字串",numberFormat: .init(groupSeparator: european ? "." : ",",decimalSeparator: european ? "," : "."),actionTitle: "填入示例",actionImage: UIImage(systemName: "ellipsis"),theme: theme,onAction: { number = "9876543.2100" }).disabled(!enabled) }
                SXXWButtonView("切换数字分隔符",variant: .tonal,theme: theme) { european.toggle() }; nativeText("规范串：\(number)")
            })
        case .inputPair:
            return AnyView(VStack(alignment: .leading,spacing: 24) { preview("240 + 8 + 96，不足宽度整块换行，两个编辑对象独立") { SXXWInputPairView(first: firstBinding,second: secondBinding,firstLabel: "第一输入",secondLabel: "第二输入",theme: theme).disabled(!enabled) }; nativeText("第一：\(first) · 第二：\(second)") })
        case .monthGrid:
            return AnyView(SXXWThemeScope(theme: theme) {
                VStack(alignment: .leading, spacing: 24) {
                    preview(CatalogMonth.caption) {
                        VStack(alignment: .leading, spacing: 12) {
                            nativeText(calendar.title, style: .body, identifier: "month-grid-title")
                            SXXWMonthGridView(page: calendar.current, previous: calendar.previous, next: calendar.next,
                                              onSelect: { day in
                                if accept { calendar.select(day) }
                                record("选中请求 \(day) 日")
                            }, onPage: { offset in
                                if accept { calendar.move(offset) }
                                record(offset > 0 ? "下月请求" : "上月请求")
                            }).disabled(!enabled)
                        }
                    }
                    SXXWButtonView("程序选中 6 日", variant: .tonal, theme: theme) { calendar.select(6) }
                }
            })
        case .datePicker:
            return AnyView(VStack(alignment: .leading,spacing: 24) {
                motion { demo.datePicker?.prefersReducedMotion = reduced; if demo.datePicker?.activeController == nil { _ = demo.datePicker?.show() } else { demo.datePicker?.close() } }
                preview("组件面板160/120，确认前只改草稿") { dateTrigger.fixedSize(horizontal: true,vertical: true) }
                SXXWButtonView("程序更新日期",variant: .tonal,theme: theme) { date = p1Day(6) }; SXXWButtonView("禁用当前日期",variant: .text,theme: theme) { disableCurrent.toggle() }
                nativeText("已提交：\(date?.key ?? "空")")
                preview("同一日历的内联展示；12月10日禁用") { SXXWDateCalendarView(value: dateBinding,initialMonth: p1Month,constraints: p1Constraints(disableCurrent ? date : nil),confirmTitle: "确认日期",cancelTitle: "取消草稿",weekdayLabels: p1Weekdays,theme: theme).disabled(!enabled).frame(maxWidth: 268) }
            })
        case .dateRangePicker:
            return AnyView(VStack(alignment: .leading,spacing: 24) {
                motion { demo.rangePicker?.prefersReducedMotion = reduced; if demo.rangePicker?.activeController == nil { _ = demo.rangePicker?.show() } else { demo.rangePicker?.close() } }
                preview("倒序重设起点，不跨禁用日，取消保留提交值") { rangeTrigger.fixedSize(horizontal: true,vertical: true) }
                SXXWButtonView("程序更新区间",variant: .tonal,theme: theme) { range = try! .init(start: p1Day(6),end: p1Day(8)) }
                nativeText("已提交：\(range.map { $0.start.key+" — "+$0.end.key } ?? "空")")
                preview("内联区间复用同一日历与确认语义") { SXXWDateRangeCalendarView(value: rangeBinding,initialMonth: p1Month,constraints: p1Constraints(),confirmTitle: "确认区间",cancelTitle: "取消草稿",weekdayLabels: p1Weekdays,theme: theme).disabled(!enabled).frame(maxWidth: 268) }
            })
        case .popup:
            return AnyView(preview("自然测量、翻转、键盘避让；无额外Menu动画") { SXXWPopupButtonView<String,UIStackView>("打开弹出层",theme: theme,makeContent: {
                let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 12
                stack.addArrangedSubview(CatalogLabel("可交互弹出内容",theme: theme,style: .small)); stack.addArrangedSubview(SXXWInput(label: "弹层输入",placeholder: "输入保留",theme: theme)); stack.addArrangedSubview(SXXWButton("完成选择",theme: theme)); return stack
            },updateContent: { stack,trigger in (stack.arrangedSubviews.last as? SXXWButton)?.onPress = { [weak trigger] in trigger?.activePopup?.finish(.value("已完成")) } },onResult: { result in switch result { case .value: record("弹层选择"); case .cancelled: record("弹层取消") } }).disabled(!enabled) })
        case .tooltip:
            return AnyView(preview("点击可打开，不依赖悬停；Esc/外点关闭") { SXXWTooltipView("查看说明",text: "这是通用文字提示，沿用Popup的同一锚定底层。",accessibleName: "查看控件说明",theme: theme).disabled(!enabled) })
        case .valueProgress:
            return AnyView(VStack(alignment: .leading,spacing: 24) {
                motion { fraction = fraction > 0.5 ? 0.2 : 0.8 }
                preview("确定值160ms续接，不定状态减少动画仍可见") { VStack(alignment: .leading,spacing: 12) { SXXWValueProgressView(value: indeterminate ? nil : fraction,accessibleName: "线形进度",isActive: enabled,theme: theme).frame(height: 4); SXXWValueProgressView(value: indeterminate ? nil : fraction,shape: .circular,accessibleName: "圆形进度",isActive: enabled,theme: theme).frame(width: 24,height: 24); nativeText("宿主进度：\(Int(fraction*100))%",style: .body) } }
                SXXWButtonView("更新进度",variant: .tonal,theme: theme) { fraction = fraction >= 1 ? 0 : min(1,fraction+0.25) }; SXXWButtonView("切换不定模式",variant: .text,theme: theme) { indeterminate.toggle() }
            })
        case .countBadge:
            return AnyView(VStack(alignment: .leading,spacing: 24) {
                preview("计数与dot独立，零值隐藏只影响角标本身") { HStack(spacing: 16) { SXXWCountBadgeView(count: count,showsZero: zero,accessibleName: "\(count)条示例更新",theme: theme).fixedSize(); SXXWCountBadgeView(mode: .dot,accessibleName: "有示例更新",theme: theme).fixedSize().opacity(dotVisible ? 1 : 0).accessibilityHidden(!dotVisible); nativeText("宿主内容继续可操作",style: .body) } }
                SXXWButtonView("增加角标",variant: .tonal,theme: theme) { count += 1 }; SXXWButtonView("设为0或超过上限",variant: .text,theme: theme) { count = count == 0 ? 120 : 0 }; SXXWCheckboxView("显示零",value: $zero,theme: theme); SXXWCheckboxView("显示Dot",value: $dotVisible,theme: theme)
            })
        default: return AnyView(EmptyView())
        }
    }
}

@MainActor
final class P1UIKitSample: SXXWElementView {
    private let column = UIStackView()
    private let status: CatalogLabel
    private var events = 0,accept = true
    private var enabled = true
    private var enableTargets: [(Bool) -> Void] = []
    private weak var reduceControl: SXXWCheckbox?
    private let demo = P1DemoScheduler()
    init(theme: SXXWUIKitTheme,section: CatalogSection) {
        status = CatalogLabel("事件：0 · 尚无操作",theme: theme,style: .detail); super.init(theme: theme); status.label.accessibilityIdentifier = "p1-events"
        column.axis = .vertical; column.spacing = 24; column.translatesAutoresizingMaskIntoConstraints = false; addSubview(column)
        NSLayoutConstraint.activate([column.leadingAnchor.constraint(equalTo: leadingAnchor),column.trailingAnchor.constraint(equalTo: trailingAnchor),column.topAnchor.constraint(equalTo: topAnchor),column.bottomAnchor.constraint(equalTo: bottomAnchor)])
        let heading = UIStackView(arrangedSubviews: [CatalogLabel(section.title,theme: theme,style: .title),CatalogLabel(section.detail,theme: theme,style: .detail)]); heading.axis = .vertical; heading.spacing = 8; column.addArrangedSubview(heading)
        let appearance = UIStackView(); appearance.axis = .horizontal; appearance.spacing = 8
        for (title,mode) in [("系统",SXXWThemeMode.system),("亮色",.light),("暗色",.dark)] { appearance.addArrangedSubview(SXXWButton(title,variant: .text,theme: theme) { try? theme.controller.setMode(mode) }) }; column.addArrangedSubview(appearance)
        let accepts = SXXWCheckbox(value: true,label: "允许宿主更新",theme: theme); accepts.onValueChanged = { [weak self,weak accepts] value in self?.accept = value; accepts?.value = value }; column.addArrangedSubview(accepts)
        let reduce = SXXWCheckbox(label: "减弱动画",theme: theme); reduceControl = reduce; reduce.onValueChanged = { [weak self,weak reduce] value in reduce?.value = value; self?.prefersReducedMotion = value }; column.addArrangedSubview(reduce)
        let enables = SXXWCheckbox(value: true,label: "启用控件",theme: theme); enables.onValueChanged = { [weak self,weak enables] value in enables?.value = value; self?.enabled = value; self?.enableTargets.forEach { $0(value) } }; column.addArrangedSubview(enables)
        build(section)
        column.addArrangedSubview(status)
    }
    required init?(coder: NSCoder) { fatalError("Use init") }
    override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { demo.cancel(); demo.closeTriggers() } }
    private func record(_ text: String) { events += 1; status.text = "事件：\(events) · \(text)" }
    private func card(_ caption: String,_ views: [UIView]) {
        let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 12
        views.forEach(stack.addArrangedSubview)
        if let calendar = views.first as? SXXWDateCalendar,views.count == 1 {
            stack.alignment = .leading
            let width = calendar.widthAnchor.constraint(equalToConstant: 268); width.priority = .defaultHigh
            NSLayoutConstraint.activate([width,calendar.widthAnchor.constraint(lessThanOrEqualTo: stack.widthAnchor)])
        } else if views.count == 1 && (views[0] is SXXWDatePicker || views[0] is SXXWDateRangePicker) {
            stack.alignment = .leading
        }
        column.addArrangedSubview(CatalogPreviewCard(title: caption,content: stack,theme: theme,captionIdentifier: "p1-preview-caption"))
    }
    private func action(_ title: String,variant: SXXWButtonVariant = .tonal,_ body: @escaping () -> Void) { column.addArrangedSubview(SXXWButton(title,variant: variant,theme: theme,onPress: body)) }
    private func motion(_ flip: @escaping () -> Void) {
        let controls = P1MotionButtons(theme: theme)
        controls.onPlay = { [weak self] mode in self?.demo.play(mode,flip: flip,reduce: { [weak self] reduced in self?.reduceControl?.value = reduced; self?.prefersReducedMotion = reduced }) }
        column.addArrangedSubview(controls)
    }
    private func build(_ section: CatalogSection) {
        switch section {
        case .radio:
            let group = try! SXXWRadioGroup(options: [SXXWElementOption(1,title: "选项一"),.init(2,title: "选项二"),.init(3,title: "禁用项",isEnabled: false)],value: 1,theme: theme)
            enableTargets.append { [weak group] in group?.isEnabled = $0 }
            group.onValueChanged = { [weak self,weak group] value in if self?.accept == true { group?.value = value }; self?.record("单选请求") }; group.onReselect = { [weak self] _ in self?.record("单选重选") }; card("单选与重选独立，程序更新无用户事件",[group]); action("程序更新单选") { [weak group] in group?.value = group?.value == 1 ? 2 : 1 }; action("失配与恢复",variant: .text) { [weak group] in group?.value = group?.value == 99 ? 1 : 99 }
        case .mixedCheckbox:
            let check = SXXWMixedCheckbox(value: .mixed,label: "三态选项",theme: theme); check.mixedAccessibleValue = "混合"; check.checkedAccessibleValue = "已选"; check.uncheckedAccessibleValue = "未选"
            enableTargets.append { [weak check] in check?.isEnabled = $0 }
            let current = CatalogLabel("当前：mixed",theme: theme,style: .state)
            check.onValueChanged = { [weak self,weak check,weak current] value in if self?.accept == true { check?.value = value; current?.text = "当前：\(value.rawValue)" }; self?.record("三态 \(value.rawValue)") }; let disabled = SXXWMixedCheckbox(value: .mixed,label: "禁用混合态",theme: theme); disabled.isEnabled = false
            motion { [weak check,weak current] in guard let check else { return }; check.value = check.value == .unchecked ? .checked : .unchecked; current?.text = "当前：\(check.value.rawValue)" }
            card("未选 → 选中 → 混合 → 未选；禁用项不回调",[check,disabled]); column.addArrangedSubview(current)
        case .slider:
            let slider = try! SXXWSlider(value: 3,configuration: .init(minimum: 0,maximum: 10,step: 3),accessibleName: "P1滑杆",theme: theme); slider.labels = ["0","2.5","5","7.5","10"]
            enableTargets.append { [weak slider] in slider?.isEnabled = $0 }
            let host = CatalogLabel("宿主值：3.0",theme: theme,style: .state)
            slider.onStart = { [weak self] _ in self?.record("开始") }; slider.onValueChanged = { [weak self,weak slider,weak host] value in if self?.accept == true { try? slider?.setValue(value); host?.text = "宿主值：\(value)" }; self?.record("滑杆请求 \(value)") }; slider.onEnd = { [weak self] _ in self?.record("结束") }; slider.onCancel = { [weak self] _ in self?.record("取消") }
            let flip = { [weak slider,weak host] in guard let slider else { return }; try? slider.setValue(slider.value == 10 ? 0 : 10); host?.text = "宿主值：\(slider.value)" }; motion(flip)
            card("0/3/6/9/10 网格，拖动预览，拒绝后归回宿主",[slider]); action("程序更新滑杆",flip); column.addArrangedSubview(host)
            let timeline = SXXWTimeRangeSlider(startLabel: "开始时间", endLabel: "结束时间")
            timeline.configure(duration: 86400, selection: 30600...63900, step: 60)
            timeline.distribution = timeCounts
            timeline.labels = timeLabels
            timeline.valueFormatter = clockLabel
            let times = CatalogLabel(intervalLabel(timeline.selection), theme: theme, style: .state)
            timeline.onValueChanged = { [weak self, weak timeline, weak times] value in
                guard self?.accept == true else { return }
                timeline?.setSelection(value)
                times?.text = intervalLabel(value)
            }
            timeline.onBarTap = { [weak self] in self?.record("\($0) 时 · \(timeCounts[$0])") }
            enableTargets.append { [weak timeline] in timeline?.isEnabled = $0 }
            card("拖动两端调整时间，拖动中间平移，轻点查看每小时数量", [timeline])
            column.addArrangedSubview(times)
        case .numberInput:
            let input = SXXWNumberInput(text: "1234.50",label: "规范数字串",theme: theme); input.actionTitle = "填入示例"; input.actionImage = UIImage(systemName: "ellipsis")
            enableTargets.append { [weak input] in input?.isEnabled = $0 }
            var committed = "1234.50"; let host = CatalogLabel("规范串：\(committed)",theme: theme,style: .state)
            input.onTextChanged = { [weak self,weak input,weak host] next in if self?.accept == true { committed = next } else { _ = input?.setText(committed) }; host?.text = "规范串：\(committed)"; self?.record("规范串请求") }
            input.onAction = { [weak input,weak host] in committed = "9876543.2100"; _ = input?.setText(committed); host?.text = "规范串：\(committed)" }; card("规范串与展示分离，组合输入原样保留",[input])
            action("切换数字分隔符") { [weak input] in guard let input else { return }; input.numberFormat = input.numberFormat.groupSeparator == "," ? .init(groupSeparator: ".",decimalSeparator: ",") : .init() }
            column.addArrangedSubview(host)
        case .inputPair:
            let pair = SXXWInputPair(firstLabel: "第一输入",secondLabel: "第二输入",theme: theme); enableTargets.append { [weak pair] in pair?.isEnabled = $0 }
            var first = "",second = ""; let host = CatalogLabel("第一： · 第二：",theme: theme,style: .state)
            pair.onFirstChanged = { [weak self,weak pair,weak host] next in if self?.accept == true { first = next } else { _ = pair?.firstInput.setText(first) }; host?.text = "第一：\(first) · 第二：\(second)"; self?.record("第一输入请求") }
            pair.onSecondChanged = { [weak self,weak pair,weak host] next in if self?.accept == true { second = next } else { _ = pair?.secondInput.setText(second) }; host?.text = "第一：\(first) · 第二：\(second)"; self?.record("第二输入请求") }; card("240 + 8 + 96，不足宽度整块换行，两个编辑对象独立",[pair]); column.addArrangedSubview(host)
        case .monthGrid:
            var calendar = CatalogMonth()
            let grid = SXXWMonthGrid(theme: theme)
            let title = CatalogLabel(calendar.title, theme: theme, style: .body)
            title.label.accessibilityIdentifier = "month-grid-title"
            grid.update(calendar.current, previous: calendar.previous, next: calendar.next)
            enableTargets.append { [weak grid] in grid?.isEnabled = $0 }
            let select: (Int) -> Void = { [weak grid] day in
                calendar.select(day)
                grid?.select(day: day, animated: true)
            }
            grid.onSelect = { [weak self] day in
                if self?.accept == true { select(day) }
                self?.record("选中请求 \(day) 日")
            }
            grid.onPage = { [weak self, weak title, weak grid] offset in
                if self?.accept == true {
                    calendar.move(offset)
                    title?.text = calendar.title
                    grid?.update(calendar.current, previous: calendar.previous, next: calendar.next, animated: true)
                }
                self?.record(offset > 0 ? "下月请求" : "上月请求")
            }
            card(CatalogMonth.caption, [title, grid])
            action("程序选中 6 日") { select(6) }
        case .datePicker:
            let picker = SXXWDatePicker(value: p1Day(3),initialMonth: p1Month,constraints: p1Constraints(),placeholder: "选择日期",confirmTitle: "确认日期",cancelTitle: "取消日期",theme: theme); picker.weekdayLabels = p1Weekdays
            let calendar = SXXWDateCalendar(date: p1Day(3),initialMonth: p1Month,constraints: p1Constraints(),confirmTitle: "确认日期",cancelTitle: "取消草稿",theme: theme); calendar.weekdayLabels = p1Weekdays
            enableTargets.append { [weak picker,weak calendar] in picker?.isEnabled = $0; calendar?.isEnabled = $0 }; demo.datePicker = picker
            let host = CatalogLabel("已提交：2026-12-03",theme: theme,style: .state)
            let commit: (SXXWCivilDate) -> Void = { [weak self,weak picker,weak calendar,weak host] date in if self?.accept == true { picker?.value = date; calendar?.setDate(date); host?.text = "已提交：\(date.key)" } else { calendar?.setDate(picker?.value) }; self?.record("日期确认请求") }; picker.onValueChanged = commit; calendar.onDateConfirmed = commit
            picker.onResult = { [weak self] in if case .cancelled = $0 { self?.record("日期取消") } }
            motion { [weak picker] in if picker?.activeController == nil { _ = picker?.show() } else { picker?.close() } }
            card("组件面板160/120，确认前只改草稿",[picker])
            action("程序更新日期") { [weak picker,weak calendar,weak host] in picker?.value = p1Day(6); calendar?.setDate(p1Day(6)); host?.text = "已提交：2026-12-06" }
            var disablesCurrent = false; action("禁用当前日期",variant: .text) { [weak picker,weak calendar] in disablesCurrent.toggle(); let constraints = p1Constraints(disablesCurrent ? picker?.value : nil); picker?.dateConstraints = constraints; calendar?.setConstraints(constraints) }
            column.addArrangedSubview(host)
            card("同一日历的内联展示；12月10日禁用",[calendar])
        case .dateRangePicker:
            let range = try! SXXWDateRange(start: p1Day(3),end: p1Day(5)); let picker = SXXWDateRangePicker(value: range,initialMonth: p1Month,constraints: p1Constraints(),placeholder: "选择日期区间",confirmTitle: "确认区间",cancelTitle: "取消区间",theme: theme); picker.weekdayLabels = p1Weekdays
            let calendar = SXXWDateCalendar(range: range,initialMonth: p1Month,constraints: p1Constraints(),confirmTitle: "确认区间",cancelTitle: "取消草稿",theme: theme); calendar.weekdayLabels = p1Weekdays
            enableTargets.append { [weak picker,weak calendar] in picker?.isEnabled = $0; calendar?.isEnabled = $0 }; demo.rangePicker = picker
            let host = CatalogLabel("已提交：2026-12-03 — 2026-12-05",theme: theme,style: .state)
            let commit: (SXXWDateRange) -> Void = { [weak self,weak picker,weak calendar,weak host] value in if self?.accept == true { picker?.value = value; calendar?.setRange(value); host?.text = "已提交：\(value.start.key) — \(value.end.key)" } else { calendar?.setRange(picker?.value) }; self?.record("区间确认请求") }; picker.onValueChanged = commit; calendar.onRangeConfirmed = commit
            picker.onResult = { [weak self] in if case .cancelled = $0 { self?.record("区间取消") } }
            motion { [weak picker] in if picker?.activeController == nil { _ = picker?.show() } else { picker?.close() } }
            card("倒序重设起点，不跨禁用日，取消保留提交值",[picker])
            action("程序更新区间") { [weak picker,weak calendar,weak host] in let next = try! SXXWDateRange(start: p1Day(6),end: p1Day(8)); picker?.value = next; calendar?.setRange(next); host?.text = "已提交：2026-12-06 — 2026-12-08" }
            column.addArrangedSubview(host)
            card("内联区间复用同一日历与确认语义",[calendar])
        case .popup:
            let content = UIStackView(); content.axis = .vertical; content.spacing = 12; content.addArrangedSubview(CatalogLabel("可交互弹出内容",theme: theme,style: .small)); content.addArrangedSubview(SXXWInput(label: "弹层输入",placeholder: "输入保留",theme: theme)); let choose = SXXWButton("完成选择",theme: theme); content.addArrangedSubview(choose)
            let popup = SXXWPopupButton<String>(title: "打开弹出层",content: content,theme: theme); enableTargets.append { [weak popup] in popup?.isEnabled = $0 }; choose.onPress = { [weak popup] in popup?.activePopup?.finish(.value("已完成")) }; popup.onResult = { [weak self] result in switch result { case .value: self?.record("弹层选择"); case .cancelled: self?.record("弹层取消") } }; card("自然测量、翻转、键盘避让；无额外Menu动画",[popup])
        case .tooltip:
            let tip = SXXWTooltip(title: "查看说明",text: "这是通用文字提示，沿用Popup的同一锚定底层。",accessibleName: "查看控件说明",theme: theme); enableTargets.append { [weak tip] in tip?.isEnabled = $0 }; card("点击可打开，不依赖悬停；Esc/外点关闭",[tip])
        case .valueProgress:
            let linear = try! SXXWValueProgress(value: 0.25,accessibleName: "线形进度",theme: theme),circle = try! SXXWValueProgress(value: 0.25,shape: .circular,accessibleName: "圆形进度",theme: theme)
            enableTargets.append { [weak linear,weak circle] in linear?.isActive = $0; circle?.isActive = $0 }
            let host = CatalogLabel("宿主进度：25%",theme: theme)
            var fraction = 0.25,indeterminate = false
            let update: (Double) -> Void = { [weak linear,weak circle,weak host] value in fraction = value; try? linear?.setValue(indeterminate ? nil : value); try? circle?.setValue(indeterminate ? nil : value); host?.text = "宿主进度：\(Int(value*100))%" }
            motion { update(fraction > 0.5 ? 0.2 : 0.8) }; card("确定值160ms续接，不定状态减少动画仍可见",[linear,circle,host])
            action("更新进度") { update(fraction >= 1 ? 0 : min(1,fraction+0.25)) }; action("切换不定模式",variant: .text) { [weak linear,weak circle] in indeterminate.toggle(); try? linear?.setValue(indeterminate ? nil : fraction); try? circle?.setValue(indeterminate ? nil : fraction) }
        case .countBadge:
            let count = SXXWCountBadge(count: 120,accessibleName: "120条示例更新",theme: theme),dot = SXXWCountBadge(mode: .dot,accessibleName: "有示例更新",theme: theme); let row = UIStackView(arrangedSubviews: [count,dot,CatalogLabel("宿主内容继续可操作",theme: theme)]); row.axis = .horizontal; row.alignment = .center; row.spacing = 16; count.setContentHuggingPriority(.required,for: .horizontal); dot.setContentHuggingPriority(.required,for: .horizontal); card("计数与dot独立，零值隐藏只影响角标本身",[row]); action("增加角标") { [weak count] in if let count { count.count += 1; count.accessibilityLabel = "\(count.count)条示例更新" } }; action("设为0或超过上限",variant: .text) { [weak count] in guard let count else { return }; count.count = count.count == 0 ? 120 : 0; count.accessibilityLabel = "\(count.count)条示例更新" }
            let zero = SXXWCheckbox(label: "显示零",theme: theme); zero.onValueChanged = { [weak zero,weak count] value in zero?.value = value; count?.showsZero = value }; column.addArrangedSubview(zero)
            let dotVisible = SXXWCheckbox(value: true,label: "显示Dot",theme: theme); dotVisible.onValueChanged = { [weak dotVisible,weak dot] value in dotVisible?.value = value; dot?.isHidden = !value }; column.addArrangedSubview(dotVisible)
        default: break
        }
    }
}
