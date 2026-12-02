#if canImport(UIKit)
import UIKit

/// A local backdrop only. The host decides whether a background activation closes anything.
@MainActor
public final class SXXWOverlay: SXXWElementControl {
    public var onBackgroundPress: (() -> Void)?
    public var usesBlur = false { didSet { updateBlur() } }
    public var opacity: CGFloat? { didSet { if let opacity { precondition(opacity.isFinite && (0...1).contains(opacity)) }; refreshTheme() } }
    private var blur: UIVisualEffectView?
    public override init(theme: SXXWUIKitTheme) { super.init(theme: theme); isAccessibilityElement = false; refreshTheme() }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public override func activate() { guard isEnabled else { return }; onBackgroundPress?() }
    public override func applyTheme(_ t: SXXWResolvedTheme) { backgroundColor = opacity.map { t.color(.backgroundDialog).withAlphaComponent($0) } ?? t.color(.backgroundDialog) }
    private func updateBlur() {
        blur?.removeFromSuperview(); blur = nil
        guard usesBlur else { return }
        let effect = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
        effect.isUserInteractionEnabled = false; pin(effect, in: self); sendSubviewToBack(effect); blur = effect
    }
}

public enum SXXWLayerLevel: String { case base, widgetActive, dropdown, sticky, drawer, overlay, modal, popover, toast, max }
@MainActor
public final class SXXWLayers: SXXWElementView {
    private var entries: [(UIView, SXXWLayerLevel)] = []
    public func add(_ view: UIView, at level: SXXWLayerLevel) {
        remove(view); entries.append((view, level)); pin(view, in: self); reorder()
    }
    public func remove(_ view: UIView) {
        entries.removeAll { $0.0 === view }; view.removeFromSuperview()
    }
    private func reorder() {
        let t = theme.resolve(for: traitCollection)
        for entry in entries.sorted(by: { ((try? t.scalar("layer.\($0.1.rawValue)")) ?? 0) < ((try? t.scalar("layer.\($1.1.rawValue)")) ?? 0) }) { bringSubviewToFront(entry.0) }
    }
    public override func applyTheme(_ resolved: SXXWResolvedTheme) { reorder() }
}

/// Navigation chrome owns no stack: leading and action buttons report host intents.
@MainActor
public final class SXXWAppBar: SXXWElementView {
    public let titleLabel = UILabel()
    public let leadingButton: SXXWButton
    public let actions = UIStackView()
    public let bottom = UIStackView()
    public var onLeadingPress: (() -> Void)? { didSet { leadingButton.onPress = onLeadingPress } }
    public init(title: String, leadingTitle: String? = nil, theme: SXXWUIKitTheme) {
        leadingButton = SXXWButton(leadingTitle ?? "", variant: .text, size: .small, theme: theme)
        super.init(theme: theme)
        let column = UIStackView(); column.axis = .vertical; column.spacing = 8
        let row = UIStackView(); row.axis = .horizontal; row.spacing = 12; row.alignment = .center
        titleLabel.text = title; titleLabel.numberOfLines = 0; titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        leadingButton.isHidden = leadingTitle == nil
        row.addArrangedSubview(leadingButton); row.addArrangedSubview(titleLabel); row.addArrangedSubview(actions)
        column.addArrangedSubview(row); column.addArrangedSubview(bottom); bottom.axis = .vertical
        pin(column, in: self, insets: .init(top: 4, leading: 12, bottom: 4, trailing: 12)); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public override func applyTheme(_ t: SXXWResolvedTheme) {
        backgroundColor = t.color(.backgroundPage); titleLabel.font = t.font(.titleMedium); titleLabel.textColor = t.color(.contentPrimary)
        leadingButton.setTheme(theme)
        for case let button as SXXWButton in actions.arrangedSubviews { button.setTheme(theme) }
    }
}

/// A controlled tab strip. It never creates or selects a content page.
@MainActor
public final class SXXWTabBar<Value: Hashable>: SXXWElementView {
    public private(set) var options: [SXXWElementOption<Value>]
    public var value: Value? { didSet { refreshTheme(); if value != oldValue { needsReveal = true; setNeedsLayout() } } }
    public var isEnabled = true { didSet { refreshTheme() } }
    public var onValueChanged: ((Value) -> Void)?
    public var onReselect: ((Value) -> Void)?
    public var isScrollable = true { didSet { if isScrollable != oldValue { updateLayoutMode() } } }
    public var showDivider = true { didSet { sxxwWithoutLayerActions { divider.isHidden = !showDivider }; setNeedsLayout() } }
    private let divider = CALayer()
    public let scrollView = UIScrollView()
    private let stack = UIStackView()
    private var equalWidthConstraint: NSLayoutConstraint?
    private var buttons: [SXXWButton] = []
    private var needsReveal = true
    public init(options: [SXXWElementOption<Value>], value: Value?, theme: SXXWUIKitTheme) throws {
        guard Set(options.map(\.value)).count == options.count else { throw SXXWElementError.duplicateOption }
        self.options = options; self.value = value
        super.init(theme: theme)
        pin(scrollView, in: self); scrollView.showsHorizontalScrollIndicator = false
        divider.name = "SXXWTabBarDivider"; layer.insertSublayer(divider,at: 0)
        scrollView.panGestureRecognizer.addTarget(self, action: #selector(scrollDragged(_:)))
        stack.axis = .horizontal; stack.spacing = 0; stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor), stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor), stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor), stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor), stack.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor)])
        equalWidthConstraint = stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor)
        try? setOptions(options); updateLayoutMode(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public func setOptions(_ items: [SXXWElementOption<Value>]) throws {
        guard Set(items.map(\.value)).count == items.count else { throw SXXWElementError.duplicateOption }
        if !buttons.isEmpty && options.count == items.count && zip(options, items).allSatisfy({ $0.value == $1.value && $0.title == $1.title && $0.isEnabled == $1.isEnabled && $0.image == $1.image }) { return }
        options = items
        for button in buttons { stack.removeArrangedSubview(button); button.removeFromSuperview() }
        buttons = options.map { option in
            let button = SXXWButton(option.title,image: option.image,variant: .text, theme: theme)
            button.isEnabled = isEnabled && option.isEnabled; button.styleTransitionDuration = 0.12; button.styleTransitionCurve = .easeOut
            button.recipe = { [weak self] t, button in
                let selected = self?.value == option.value
                let enabled = self?.isEnabled == true && option.isEnabled
                button.setContentForeground(t.color(!enabled ? .contentDisabled : selected ? .contentPrimary : .contentSecondary))
                button.titleLabel.font = t.font(.labelLarge)
                button.horizontalPaddingOverride = (try? t.spacing("s16")) ?? 16
                button.verticalPaddingOverride = ((try? t.spacing("s8")) ?? 8) * 2
                button.visualFillsBounds = true; button.visualCornerRadius = 0; button.layer.cornerRadius = 0; button.layer.borderWidth = 0
                button.visualBorderWidth = enabled && button.isFocused ? 2 : 0
                button.visualBorderColor = enabled && button.isFocused ? t.color(.brandDefault) : .clear
                button.showsUnderline = selected
                button.underlineColor = t.color(enabled ? .brandDefault : .contentDisabled)
                button.accessibilityTraits = selected ? [.button, .selected] : .button
            }
            button.onPress = { [weak self] in self?.activate(option.value) }
            stack.addArrangedSubview(button); return button
        }
        isHidden = options.isEmpty; needsReveal = true; invalidateIntrinsicContentSize(); refreshTheme(); setNeedsLayout()
    }
    private func updateLayoutMode() { equalWidthConstraint?.isActive = !isScrollable; stack.distribution = isScrollable ? .fill : .fillEqually; needsReveal = true; setNeedsLayout() }
    @objc private func scrollDragged(_ gesture: UIPanGestureRecognizer) { if gesture.state == .began { elementMotion.cancel("reveal") } }
    public override func layoutSubviews() {
        super.layoutSubviews(); scrollView.layoutIfNeeded(); stack.layoutIfNeeded()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        divider.frame = CGRect(x: 0,y: max(0,bounds.height-1),width: bounds.width,height: 1)
        CATransaction.commit()
        guard needsReveal else { return }; needsReveal = false
        guard isScrollable, let index = options.firstIndex(where: { $0.value == value }), buttons.indices.contains(index) else { return }
        let rect = buttons[index].convert(buttons[index].bounds,to: scrollView), visible = scrollView.bounds
        guard rect.minX < visible.minX || rect.maxX > visible.maxX else { return }
        elementMotion.sampleNow()
        let from = scrollView.contentOffset.x, target = min(max(0,scrollView.contentSize.width-visible.width),max(0,rect.midX-visible.width/2))
        elementMotion.animate("reveal",duration: 0.16) { [weak self] p in
            self?.scrollView.contentOffset.x = SXXWMotionTiming.lerp(from,target,SXXWMotionCurve.easeOut.value(p))
        }
    }
    public func activate(_ selected: Value) {
        guard isEnabled, options.contains(where: { $0.value == selected && $0.isEnabled }) else { return }
        if selected == value { onReselect?(selected) } else { onValueChanged?(selected) }
    }
    public override func applyTheme(_ t: SXXWResolvedTheme) { backgroundColor = .clear; sxxwWithoutLayerActions { divider.backgroundColor = t.color(.borderSecondary).cgColor; divider.isHidden = !showDivider }; zip(options, buttons).forEach { $0.1.isEnabled = isEnabled && $0.0.isEnabled; $0.1.setTheme(theme) } }
    public override var intrinsicContentSize: CGSize { options.isEmpty ? .zero : CGSize(width: UIView.noIntrinsicMetric, height: max(48, stack.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height)) }
}
#endif
