import UIKit
import SwiftUI
import SXXWElementsSwiftUI
import SXXWElementsUIKit

private let p1Month = try! SXXWCivilDate(key: "2026-12-01")
private let p1Weekdays = ["一","二","三","四","五","六","日"]
private func p1Day(_ day: Int) -> SXXWCivilDate { try! .init(year: 2026,month: 12,day: day) }
private func p1Constraints(_ additional: SXXWCivilDate? = nil) -> SXXWDateConstraints {
    var disabled: Set<SXXWCivilDate> = [p1Day(10)]; if let additional { disabled.insert(additional) }
    return try! .init(minimum: try! .init(key: "2026-11-01"),maximum: try! .init(key: "2027-02-28"),disabledDates: disabled)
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
            let host = UIHostingController(rootView: P1SwiftUISample(theme: theme,section: section)); addChild(host); body = host.view; host.didMove(toParent: self)
        } else {
            let scroll = UIScrollView(); scroll.keyboardDismissMode = .interactive
            let sample = P1UIKitSample(theme: theme,section: section); sample.translatesAutoresizingMaskIntoConstraints = false; scroll.addSubview(sample)
            NSLayoutConstraint.activate([sample.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor,constant: 20),sample.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor,constant: -20),sample.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor,constant: 24),sample.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor,constant: -24),sample.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor,constant: -40)])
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
    @State private var number = "1234.50"
    @State private var first = ""
    @State private var second = ""
    @State private var european = false
    @State private var accept = true
    @State private var reduced = false
    @State private var enabled = true
    @State private var count = 1
    @State private var events = 0
    @State private var feedback = "尚无操作"
    @State private var fraction = 0.25
    @State private var indeterminate = false
    @State private var zero = false
    @State private var date: SXXWCivilDate? = p1Day(3)
    @State private var range: SXXWDateRange? = try! .init(start: p1Day(3),end: p1Day(5))
    @State private var disableCurrent = false
    private var sliderBinding: Binding<Double> { Binding(get: { amount },set: { if accept { amount = $0 }; record("滑杆请求 \($0)") }) }
    private var dateBinding: Binding<SXXWCivilDate?> { Binding(get: { date },set: { if accept { date = $0 }; record("日期确认请求") }) }
    private var rangeBinding: Binding<SXXWDateRange?> { Binding(get: { range },set: { if accept { range = $0 }; record("区间确认请求") }) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading,spacing: 24) {
                nativeText(section.title,style: .title); nativeText(section.detail,style: .caption)
                HStack { SXXWButtonView("系统",variant: .text,theme: theme) { try? theme.controller.setMode(.system) }; SXXWButtonView("亮色",variant: .text,theme: theme) { try? theme.controller.setMode(.light) }; SXXWButtonView("暗色",variant: .text,theme: theme) { try? theme.controller.setMode(.dark) } }
                nativeText("事件：\(events) · \(feedback)",style: .caption,identifier: "p1-events")
                SXXWCheckboxView("允许宿主更新",value: $accept,theme: theme)
                SXXWCheckboxView("减弱动画",value: $reduced,theme: theme)
                SXXWCheckboxView("启用控件",value: $enabled,theme: theme)
                examples.disabled(!enabled).environment(\.sxxwReducedMotion,reduced)
            }.frame(maxWidth: 820,alignment: .leading).padding(.horizontal,20).padding(.vertical,24)
        }.background(Color(theme.dynamicColor(.backgroundPage)).edgesIgnoringSafeArea(.bottom))
    }
    private func record(_ message: String) { events += 1; feedback = message }
    private func nativeText(_ text: String,style: CatalogLabel.Style = .body,identifier: String? = nil) -> some View { SXXWUIKitElement<CatalogLabel>(theme: theme,make: { let view = CatalogLabel(text,theme: $0,style: style); view.label.accessibilityIdentifier = identifier; return view },update: { $0.text = text; $0.label.accessibilityIdentifier = identifier }).fixedSize(horizontal: false,vertical: true) }
    private func preview<Content: View>(_ caption: String,@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading,spacing: 0) {
            content().padding(.horizontal,20).padding(.vertical,24).frame(maxWidth: .infinity,alignment: .leading)
            Color(theme.dynamicColor(.borderPrimary)).frame(height: 1)
            nativeText(caption,style: .caption).padding(.horizontal,16).padding(.vertical,10).frame(maxWidth: .infinity,alignment: .leading).background(Color(theme.dynamicColor(.backgroundPage)))
        }
            .background(Color(theme.dynamicColor(.backgroundWidget))).overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(theme.dynamicColor(.borderPrimary)),lineWidth: 1)).clipShape(RoundedRectangle(cornerRadius: 8))
    }
    private var examples: AnyView {
        switch section {
        case .radio:
            return AnyView(VStack(alignment: .leading,spacing: 16) {
                preview("单选与重选独立，程序更新无用户事件") { SXXWRadioGroupView(options: [.init(1,title: "选项一"),.init(2,title: "选项二"),.init(3,title: "禁用项",isEnabled: false)],value: Binding(get: { choice },set: { if accept { choice = $0 }; record("单选请求") }),theme: theme) { _ in record("单选重选") } }
                SXXWButtonView("程序更新单选",variant: .tonal,theme: theme) { choice = choice == 1 ? 2 : 1 }; SXXWButtonView("失配与恢复",variant: .text,theme: theme) { choice = choice == 99 ? 1 : 99 }
            })
        case .mixedCheckbox:
            return AnyView(preview("未选 → 选中 → 混合 → 未选；禁用项不回调") { VStack(alignment: .leading) {
                SXXWMixedCheckboxView("三态选项",value: Binding(get: { mixed },set: { if accept { mixed = $0 }; record("三态 \($0.rawValue)") }),theme: theme)
                nativeText("当前：\(mixed.rawValue)")
                SXXWMixedCheckboxView("禁用混合态",value: .constant(.mixed),theme: theme).disabled(true)
            } })
        case .slider:
            return AnyView(VStack(alignment: .leading,spacing: 16) {
                preview("0/3/6/9/10 网格，拖动预览，拒绝后归回宿主") { SXXWSliderView(value: sliderBinding,configuration: try! .init(minimum: 0,maximum: 10,step: 3),accessibleName: "P1滑杆",labels: ["0","2.5","5","7.5","10"],theme: theme,onStart: { _ in record("开始") },onEnd: { _ in record("结束") },onCancel: { _ in record("取消") }) }
                nativeText("宿主值：\(amount)"); SXXWButtonView("程序更新滑杆",variant: .tonal,theme: theme) { amount = amount == 10 ? 0 : 10 }
            })
        case .numberInput:
            return AnyView(VStack(alignment: .leading,spacing: 16) {
                preview("规范串与展示分离，marked text 原样保留") { SXXWNumberInputView(text: $number,label: "规范数字串",numberFormat: .init(groupSeparator: european ? "." : ",",decimalSeparator: european ? "," : "."),actionTitle: "填入示例",theme: theme,onAction: { number = "9876543.2100" }) }
                nativeText("规范串：\(number)"); SXXWButtonView("切换数字分隔符",variant: .tonal,theme: theme) { european.toggle() }
            })
        case .inputPair:
            return AnyView(preview("240 + 8 + 96，不足宽度整块换行，两个编辑对象独立") { VStack(alignment: .leading,spacing: 12) { SXXWInputPairView(first: $first,second: $second,firstLabel: "第一输入",secondLabel: "第二输入",theme: theme); nativeText("第一：\(first) · 第二：\(second)") } })
        case .datePicker:
            return AnyView(VStack(alignment: .leading,spacing: 16) {
                preview("组件面板160/120，确认前只改草稿") { SXXWDatePickerView(value: dateBinding,initialMonth: p1Month,constraints: p1Constraints(disableCurrent ? date : nil),placeholder: "选择日期",confirmTitle: "确认日期",cancelTitle: "取消日期",weekdayLabels: p1Weekdays,theme: theme) { result in if case .cancelled = result { record("日期取消") } } }
                nativeText("已提交：\(date?.key ?? "空")")
                SXXWButtonView("程序更新日期",variant: .tonal,theme: theme) { date = p1Day(6) }; SXXWButtonView("禁用当前日期",variant: .text,theme: theme) { disableCurrent.toggle() }
                preview("同一 UIKit 日历的 inline 封装；12月10日禁用") { SXXWDateCalendarView(value: dateBinding,initialMonth: p1Month,constraints: p1Constraints(disableCurrent ? date : nil),confirmTitle: "确认日期",cancelTitle: "取消草稿",weekdayLabels: p1Weekdays,theme: theme).frame(maxWidth: 268) }
            })
        case .dateRangePicker:
            return AnyView(VStack(alignment: .leading,spacing: 16) {
                preview("倒序重设anchor，不跨禁用日，取消保留提交值") { SXXWDateRangePickerView(value: rangeBinding,initialMonth: p1Month,constraints: p1Constraints(),placeholder: "选择日期区间",confirmTitle: "确认区间",cancelTitle: "取消区间",weekdayLabels: p1Weekdays,theme: theme) { result in if case .cancelled = result { record("区间取消") } } }
                nativeText("已提交：\(range.map { $0.start.key+" — "+$0.end.key } ?? "空")")
                preview("inline区间复用同一日历与确认语义") { SXXWDateRangeCalendarView(value: rangeBinding,initialMonth: p1Month,constraints: p1Constraints(),confirmTitle: "确认区间",cancelTitle: "取消草稿",weekdayLabels: p1Weekdays,theme: theme).frame(maxWidth: 268) }
            })
        case .popup:
            return AnyView(preview("自然测量、翻转、键盘避让；无额外Menu动画") { SXXWPopupButtonView<String,UIStackView>("打开弹出层",theme: theme,makeContent: {
                let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 12
                stack.addArrangedSubview(CatalogLabel("可交互弹出内容",theme: theme)); stack.addArrangedSubview(SXXWInput(label: "弹层输入",placeholder: "输入保留",theme: theme)); stack.addArrangedSubview(SXXWButton("完成选择",theme: theme)); return stack
            },updateContent: { stack,trigger in (stack.arrangedSubviews.last as? SXXWButton)?.onPress = { [weak trigger] in trigger?.activePopup?.finish(.value("已完成")) } },onResult: { result in switch result { case .value: record("弹层选择"); case .cancelled: record("弹层取消") } }) })
        case .tooltip:
            return AnyView(preview("点击或长按可打开，不依赖hover；Esc/外点关闭") { SXXWTooltipView("查看说明",text: "这是通用文字提示，沿用Popup的同一锚定底层。",accessibleName: "查看控件说明",theme: theme) })
        case .valueProgress:
            return AnyView(VStack(alignment: .leading,spacing: 16) {
                preview("确定值160ms续接，不定状态减少动画仍可见") { VStack(alignment: .leading,spacing: 20) { SXXWValueProgressView(value: indeterminate ? nil : fraction,accessibleName: "线形进度",theme: theme).frame(height: 4); SXXWValueProgressView(value: fraction,shape: .circular,accessibleName: "圆形进度",theme: theme).frame(width: 24,height: 24); nativeText("宿主进度：\(Int(fraction*100))%") } }
                SXXWButtonView("更新进度",variant: .tonal,theme: theme) { fraction = fraction >= 1 ? 0 : min(1,fraction+0.25) }; SXXWButtonView("切换不定模式",variant: .text,theme: theme) { indeterminate.toggle() }
            })
        case .countBadge:
            return AnyView(VStack(alignment: .leading,spacing: 16) {
                preview("计数与dot独立，零值隐藏只影响角标本身") { HStack(spacing: 16) { SXXWCountBadgeView(count: count,showsZero: zero,accessibleName: "\(count)条示例更新",theme: theme).fixedSize(); SXXWCountBadgeView(mode: .dot,accessibleName: "有示例更新",theme: theme).fixedSize(); nativeText("宿主内容继续可操作") } }
                SXXWButtonView("增加角标",variant: .tonal,theme: theme) { count += 1 }; SXXWButtonView("设为0或超过上限",variant: .text,theme: theme) { count = count == 0 ? 120 : 0 }; SXXWCheckboxView("显示零",value: $zero,theme: theme)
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
    init(theme: SXXWUIKitTheme,section: CatalogSection) {
        status = CatalogLabel("事件：0 · 尚无操作",theme: theme,style: .caption); super.init(theme: theme); status.label.accessibilityIdentifier = "p1-events"
        column.axis = .vertical; column.spacing = 24; column.translatesAutoresizingMaskIntoConstraints = false; addSubview(column)
        NSLayoutConstraint.activate([column.leadingAnchor.constraint(equalTo: leadingAnchor),column.trailingAnchor.constraint(equalTo: trailingAnchor),column.topAnchor.constraint(equalTo: topAnchor),column.bottomAnchor.constraint(equalTo: bottomAnchor)])
        column.addArrangedSubview(CatalogLabel(section.title,theme: theme,style: .title)); column.addArrangedSubview(CatalogLabel(section.detail,theme: theme,style: .caption))
        let appearance = UIStackView(); appearance.axis = .horizontal; appearance.spacing = 8
        for (title,mode) in [("系统",SXXWThemeMode.system),("亮色",.light),("暗色",.dark)] { appearance.addArrangedSubview(SXXWButton(title,variant: .text,theme: theme) { try? theme.controller.setMode(mode) }) }; column.addArrangedSubview(appearance); column.addArrangedSubview(status)
        let accepts = SXXWCheckbox(value: true,label: "允许宿主更新",theme: theme); accepts.onValueChanged = { [weak self,weak accepts] value in self?.accept = value; accepts?.value = value }; column.addArrangedSubview(accepts)
        let reduce = SXXWCheckbox(label: "减弱动画",theme: theme); reduce.onValueChanged = { [weak self,weak reduce] value in reduce?.value = value; self?.prefersReducedMotion = value }; column.addArrangedSubview(reduce)
        build(section)
    }
    required init?(coder: NSCoder) { fatalError("Use init") }
    private func record(_ text: String) { events += 1; status.text = "事件：\(events) · \(text)" }
    private func card(_ caption: String,_ views: [UIView]) { let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 12; views.forEach(stack.addArrangedSubview); column.addArrangedSubview(CatalogPreviewCard(title: caption,content: stack,theme: theme)) }
    private func action(_ title: String,_ body: @escaping () -> Void) { column.addArrangedSubview(SXXWButton(title,variant: .tonal,theme: theme,onPress: body)) }
    private func build(_ section: CatalogSection) {
        switch section {
        case .radio:
            let group = try! SXXWRadioGroup(options: [SXXWElementOption(1,title: "选项一"),.init(2,title: "选项二"),.init(3,title: "禁用项",isEnabled: false)],value: 1,theme: theme)
            group.onValueChanged = { [weak self,weak group] value in if self?.accept == true { group?.value = value }; self?.record("单选请求") }; group.onReselect = { [weak self] _ in self?.record("单选重选") }; card("类型化受控单选，跳过禁用项",[group]); action("程序更新单选") { [weak group] in group?.value = group?.value == 1 ? 2 : 1 }
        case .mixedCheckbox:
            let check = SXXWMixedCheckbox(value: .mixed,label: "三态选项",theme: theme); check.mixedAccessibleValue = "混合"; check.checkedAccessibleValue = "已选"; check.uncheckedAccessibleValue = "未选"
            check.onValueChanged = { [weak self,weak check] value in if self?.accept == true { check?.value = value }; self?.record(value.rawValue) }; let disabled = SXXWMixedCheckbox(value: .mixed,label: "禁用混合态",theme: theme); disabled.isEnabled = false; card("未选→选中→混合→未选",[check,disabled])
        case .slider:
            let slider = try! SXXWSlider(value: 3,configuration: .init(minimum: 0,maximum: 10,step: 3),accessibleName: "P1滑杆",theme: theme); slider.labels = ["0","2.5","5","7.5","10"]
            slider.onStart = { [weak self] _ in self?.record("开始") }; slider.onValueChanged = { [weak self,weak slider] value in if self?.accept == true { try? slider?.setValue(value) }; self?.record("滑杆请求 \(value)") }; slider.onEnd = { [weak self] _ in self?.record("结束") }; slider.onCancel = { [weak self] _ in self?.record("取消") }; card("0/3/6/9/10网格，拒绝后回读宿主",[slider]); action("程序更新滑杆") { [weak slider] in try? slider?.setValue(slider?.value == 10 ? 0 : 10) }
        case .numberInput:
            let input = SXXWNumberInput(text: "1234.50",label: "规范数字串",theme: theme); input.actionTitle = "填入示例"; input.onTextChanged = { [weak self] in self?.record("规范串：\($0)") }; input.onAction = { [weak input] in _ = input?.setText("9876543.2100") }; card("仅字符串分组，保持精度与编辑草稿",[input]); action("切换数字分隔符") { [weak input] in guard let input else { return }; input.numberFormat = input.numberFormat.groupSeparator == "," ? .init(groupSeparator: ".",decimalSeparator: ",") : .init() }
        case .inputPair:
            let pair = SXXWInputPair(firstLabel: "第一输入",secondLabel: "第二输入",theme: theme); pair.onFirstChanged = { [weak self] in self?.record("第一：\($0)") }; pair.onSecondChanged = { [weak self] in self?.record("第二：\($0)") }; card("240+8+96，窄屏整块换行",[pair])
        case .datePicker:
            let picker = SXXWDatePicker(value: p1Day(3),initialMonth: p1Month,constraints: p1Constraints(),placeholder: "选择日期",confirmTitle: "确认日期",cancelTitle: "取消日期",theme: theme); picker.weekdayLabels = p1Weekdays
            let calendar = SXXWDateCalendar(date: p1Day(3),initialMonth: p1Month,constraints: p1Constraints(),confirmTitle: "确认日期",cancelTitle: "取消草稿",theme: theme); calendar.weekdayLabels = p1Weekdays
            let commit: (SXXWCivilDate) -> Void = { [weak self,weak picker,weak calendar] date in if self?.accept == true { picker?.value = date; calendar?.setDate(date) }; self?.record("日期确认请求 \(date.key)") }; picker.onValueChanged = commit; calendar.onDateConfirmed = commit
            card("同一日历的组件呈现与inline，确认前只改草稿",[picker,calendar]); action("程序更新日期") { [weak picker,weak calendar] in picker?.value = p1Day(6); calendar?.setDate(p1Day(6)) }
        case .dateRangePicker:
            let range = try! SXXWDateRange(start: p1Day(3),end: p1Day(5)); let picker = SXXWDateRangePicker(value: range,initialMonth: p1Month,constraints: p1Constraints(),placeholder: "选择日期区间",confirmTitle: "确认区间",cancelTitle: "取消区间",theme: theme); picker.weekdayLabels = p1Weekdays
            let calendar = SXXWDateCalendar(range: range,initialMonth: p1Month,constraints: p1Constraints(),confirmTitle: "确认区间",cancelTitle: "取消草稿",theme: theme); calendar.weekdayLabels = p1Weekdays
            let commit: (SXXWDateRange) -> Void = { [weak self,weak picker,weak calendar] value in if self?.accept == true { picker?.value = value; calendar?.setRange(value) }; self?.record("区间确认请求") }; picker.onValueChanged = commit; calendar.onRangeConfirmed = commit; card("倒序重设anchor，不能跨12月10日",[picker,calendar])
        case .popup:
            let content = UIStackView(); content.axis = .vertical; content.spacing = 12; content.addArrangedSubview(CatalogLabel("可交互弹出内容",theme: theme)); content.addArrangedSubview(SXXWInput(label: "弹层输入",placeholder: "输入保留",theme: theme)); let choose = SXXWButton("完成选择",theme: theme); content.addArrangedSubview(choose)
            let popup = SXXWPopupButton<String>(title: "打开弹出层",content: content,theme: theme); choose.onPress = { [weak popup] in popup?.activePopup?.finish(.value("已完成")) }; popup.onResult = { [weak self] result in switch result { case .value: self?.record("弹层选择"); case .cancelled: self?.record("弹层取消") } }; card("同一锚定底层，外点与选择分别结束",[popup])
        case .tooltip: card("点击或长按可打开，不依赖hover",[SXXWTooltip(title: "查看说明",text: "这是通用文字提示，沿用Popup同一锚定底层。",accessibleName: "查看控件说明",theme: theme)])
        case .valueProgress:
            let linear = try! SXXWValueProgress(value: 0.25,accessibleName: "线形进度",theme: theme),circle = try! SXXWValueProgress(value: 0.25,shape: .circular,accessibleName: "圆形进度",theme: theme)
            card("确定值160ms续接，不定减少动画仍可见",[linear,circle]); action("更新进度") { [weak linear,weak circle] in let value = (linear?.value ?? 0)+0.25,next = value > 1 ? 0 : value; try? linear?.setValue(next); try? circle?.setValue(next) }; action("切换不定模式") { [weak linear] in try? linear?.setValue(linear?.value == nil ? 0.25 : nil) }
        case .countBadge:
            let count = SXXWCountBadge(count: 1,accessibleName: "示例更新",theme: theme),dot = SXXWCountBadge(mode: .dot,accessibleName: "有示例更新",theme: theme); let row = UIStackView(arrangedSubviews: [count,dot,UIView()]); row.axis = .horizontal; row.alignment = .center; row.spacing = 16; count.setContentHuggingPriority(.required,for: .horizontal); dot.setContentHuggingPriority(.required,for: .horizontal); card("计数与dot独立，0默认隐藏，99封顶",[row]); action("增加角标") { [weak count] in if let count { count.count += 1 } }; action("设为0或超过上限") { [weak count] in count?.count = count?.count == 0 ? 120 : 0 }
        default: break
        }
    }
}
