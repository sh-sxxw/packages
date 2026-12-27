#if canImport(UIKit)
import UIKit

/// Empty UIStackView has no intrinsic width, so hugging alone cannot keep it
/// from swallowing the editor's free space. Hide empty affix slots entirely.
@MainActor
private final class SXXWAffixStack: UIStackView {
    init() { super.init(frame: .zero); isHidden = true }
    required init(coder: NSCoder) { super.init(coder: coder) }
    override func addArrangedSubview(_ view: UIView) { super.addArrangedSubview(view); isHidden = false }
    override func removeArrangedSubview(_ view: UIView) { super.removeArrangedSubview(view); isHidden = arrangedSubviews.isEmpty }
}

/// A native editing object remains stable across theme, validation and wrapper updates.
@MainActor
open class SXXWInput: SXXWElementView, UITextFieldDelegate {
    public let textField = UITextField()
    public let labelView = UILabel()
    public let messageView = UILabel()
    public let leadingView: UIStackView = SXXWAffixStack()
    public let trailingView: UIStackView = SXXWAffixStack()
    private let column = UIStackView()
    private let fieldRow = UIStackView()
    private let fieldContainer = UIView()
    public var inputContainer: UIView { fieldContainer }
    public var configureStyle: ((SXXWInput, SXXWResolvedTheme) -> Void)? { didSet { refreshTheme() } }
    private var outlineTarget: [UIColor] = []
    public let clearButton: SXXWButton
    public var label: String? { didSet { labelView.text = label; labelView.isHidden = label?.isEmpty != false; textField.accessibilityLabel = label } }
    public var hint: String? { didSet { refreshTheme() } }
    public var error: String? { didSet { refreshTheme() } }
    public var placeholder: String? { didSet { refreshTheme() } }
    public var isEnabled = true { didSet { updateInteraction(); refreshTheme() } }
    public var isReadOnly = false { didSet { updateInteraction() } }
    public var clearAccessibleName: String = "Clear" { didSet { clearButton.accessibilityLabel = clearAccessibleName } }
    public var showsClearButton = false { didSet { updateInteraction() } }
    public var onTextChanged: ((String) -> Void)?
    public var onSubmit: ((String) -> Void)?
    public var onClear: (() -> Void)?
    public var text: String { textField.text ?? "" }
    // Preserve the designated initializer overridden by existing subclasses.
    public init(text: String = "", label: String? = nil, placeholder: String? = nil, theme: SXXWUIKitTheme) {
        self.label = label; self.placeholder = placeholder
        clearButton = SXXWButton("", image: UIImage(systemName: "xmark"), variant: .text, size: .small)
        super.init(theme: theme)
        configureInput(text: text)
    }

    public init(text: String = "", label: String? = nil, placeholder: String? = nil, theme: SXXWUIKitTheme? = nil) {
        self.label = label; self.placeholder = placeholder
        clearButton = SXXWButton("", image: UIImage(systemName: "xmark"), variant: .text, size: .small)
        super.init(theme: theme)
        configureInput(text: text)
    }

    private func configureInput(text: String) {
        column.axis = .vertical; column.spacing = 8
        fieldRow.axis = .horizontal; fieldRow.spacing = 8; fieldRow.alignment = .center
        leadingView.axis = .horizontal; trailingView.axis = .horizontal
        leadingView.setContentHuggingPriority(.required, for: .horizontal)
        trailingView.setContentHuggingPriority(.required, for: .horizontal)
        textField.textAlignment = .natural
        labelView.numberOfLines = 0; labelView.text = label; labelView.isHidden = label?.isEmpty != false
        messageView.numberOfLines = 0
        textField.text = text; textField.borderStyle = .none; textField.delegate = self
        textField.accessibilityLabel = label
        textField.addTarget(self, action: #selector(editingChanged), for: .editingChanged)
        fieldRow.addArrangedSubview(leadingView); fieldRow.addArrangedSubview(textField)
        fieldRow.addArrangedSubview(trailingView)
        textField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        pin(fieldRow, in: fieldContainer, insets: .init(top: 0, leading: 12, bottom: 0, trailing: 12))
        fieldContainer.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        column.addArrangedSubview(labelView); column.addArrangedSubview(fieldContainer); column.addArrangedSubview(messageView)
        pin(column, in: self)
        clearButton.accessibilityLabel = clearAccessibleName
        clearButton.styleTransitionDuration = 0.12; clearButton.styleTransitionCurve = .standard
        clearButton.titleLabel.isHidden = true
        clearButton.setContentHuggingPriority(.required, for: .horizontal)
        clearButton.recipe = { t, button in button.setContentForeground(button.isEnabled ? t.componentColor(button.isHovered ? .inputClearHover : .inputClear) : t.color(.contentDisabled)) }
        fieldRow.addArrangedSubview(clearButton)
        clearButton.onPress = { [weak self] in self?.clear() }
        updateInteraction(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    /// Returns false while composition is active. Retry the latest host value after composition.
    @discardableResult public func setText(_ value: String) -> Bool {
        guard text != value else { return true }
        guard textField.markedTextRange == nil else { return false }
        let selection = selectedOffsets
        textField.text = value
        restoreSelection(selection); updateInteraction()
        return true
    }
    public var selectedOffsets: NSRange? {
        guard let selection = textField.selectedTextRange else { return nil }
        let start = textField.offset(from: textField.beginningOfDocument, to: selection.start)
        return NSRange(location: start, length: textField.offset(from: selection.start, to: selection.end))
    }
    private func restoreSelection(_ selection: NSRange?) {
        guard let selection else { return }
        let count = (textField.text ?? "").utf16.count
        let start = min(selection.location, count), end = min(selection.location + selection.length, count)
        if let from = textField.position(from: textField.beginningOfDocument, offset: start),
           let to = textField.position(from: textField.beginningOfDocument, offset: end) {
            textField.selectedTextRange = textField.textRange(from: from, to: to)
        }
    }
    /// Visibility changes are not editing events. Native marked text is never replaced.
    @discardableResult public func setSecure(_ secure: Bool) -> Bool {
        guard textField.isSecureTextEntry != secure else { return true }
        guard textField.markedTextRange == nil else { return false }
        let selection = selectedOffsets
        let wasFirstResponder = textField.isFirstResponder
        let currentText = text
        textField.isSecureTextEntry = secure
        // UIKit may reset selection when switching its secure rendering path.
        if textField.text != currentText { textField.text = currentText }
        if wasFirstResponder { textField.becomeFirstResponder() }
        restoreSelection(selection)
        return true
    }
    public func clear() {
        guard isEnabled && !isReadOnly && !text.isEmpty && textField.markedTextRange == nil else { return }
        textField.text = ""; updateInteraction(); onTextChanged?(""); onClear?()
    }
    @objc private func editingChanged() { updateInteraction(); if isEnabled && !isReadOnly { onTextChanged?(text) } }
    public func textFieldDidBeginEditing(_ textField: UITextField) { updateInteraction(); refreshTheme() }
    public func textFieldDidEndEditing(_ textField: UITextField) { updateInteraction(); refreshTheme() }
    public func textFieldShouldReturn(_ textField: UITextField) -> Bool { guard isEnabled && !isReadOnly else { return false }; onSubmit?(text); return true }
    public func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool { isEnabled && !isReadOnly }
    internal func updateInteraction() {
        textField.isEnabled = isEnabled
        clearButton.isEnabled = isEnabled && !isReadOnly
        clearButton.isHidden = !showsClearButton || !isEnabled || isReadOnly || !textField.isFirstResponder || text.isEmpty
        accessibilityElementsHidden = false
    }
    open override func applyTheme(_ resolved: SXXWResolvedTheme) {
        elementMotion.sampleNow()
        let prior = [fieldContainer.backgroundColor ?? .clear, fieldContainer.layer.borderColor.map(UIColor.init(cgColor:)) ?? .clear]
        textField.textColor = resolved.componentColor(.inputValue)
        textField.font = resolved.font(.bodySmall); textField.adjustsFontForContentSizeCategory = true
        textField.tintColor = resolved.color(.brandDefault)
        textField.attributedPlaceholder = placeholder.map { NSAttributedString(string: $0, attributes: [.font: resolved.font(.bodySmall), .foregroundColor: resolved.componentColor(.inputHint)]) }
        labelView.font = resolved.font(.bodySmall); labelView.textColor = resolved.componentColor(.inputLabel)
        messageView.font = resolved.font(.bodySmall); messageView.textColor = resolved.color(error == nil ? .contentSecondary : .downNegative)
        messageView.text = error ?? hint; messageView.isHidden = (error ?? hint)?.isEmpty != false
        textField.accessibilityHint = error ?? hint
        fieldContainer.backgroundColor = resolved.componentColor(.inputFill)
        let explicitRadius = resolved.configuration.overrides(for: resolved.appearance).scalars["radius.input"]
        fieldContainer.layer.cornerRadius = explicitRadius.map { CGFloat($0) } ?? ((try? resolved.radius(resolved.appearance == .dark ? "r8" : "input")) ?? 4)
        let focused = textField.isFirstResponder
        let outline: SXXWColorToken = error != nil ? .downNegative : focused ? (resolved.appearance == .dark ? .contentFaint : .contentValue) : .borderPrimary
        fieldContainer.layer.borderWidth = 1
        fieldContainer.layer.borderColor = (error != nil || focused || resolved.appearance == .dark ? resolved.color(outline) : .clear).cgColor
        alpha = isEnabled ? 1 : 0.5
        configureStyle?(self, resolved)
        let target = [fieldContainer.backgroundColor ?? .clear, fieldContainer.layer.borderColor.map(UIColor.init(cgColor:)) ?? .clear]
        if outlineTarget != target {
            let from = outlineTarget.isEmpty ? target : prior; outlineTarget = target
            elementMotion.animate("inputOutline", duration: 0.12) { [weak self] p in
                let colors = zip(from,target).map { sxxwMixColor($0.0,$0.1,SXXWMotionCurve.standard.value(p)) }
                self?.fieldContainer.backgroundColor = colors[0]; self?.fieldContainer.layer.borderColor = colors[1].cgColor
            }
        } else { fieldContainer.backgroundColor = prior[0]; fieldContainer.layer.borderColor = prior[1].cgColor }
        invalidateIntrinsicContentSize()
    }
    open override var intrinsicContentSize: CGSize {
        column.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
    }
}

@MainActor
public final class SXXWSearchInput: SXXWInput {
    private let searchImage = UIImageView(image: UIImage(systemName: "magnifyingglass"))
    private var searchTarget: UIColor?
    public override init(text: String = "", label: String? = nil, placeholder: String? = nil, theme: SXXWUIKitTheme? = nil) {
        super.init(text: text, label: label, placeholder: placeholder, theme: theme)
        searchImage.tintColor = self.theme.resolve(for: traitCollection).color(.iconNeutral)
        searchImage.isAccessibilityElement = false
        leadingView.addArrangedSubview(searchImage)
        textField.returnKeyType = .search; showsClearButton = true
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public override func applyTheme(_ resolved: SXXWResolvedTheme) {
        super.applyTheme(resolved)
        let target = resolved.color(.iconNeutral)
        if searchTarget != target {
            elementMotion.sampleNow(); let from = searchTarget == nil ? target : searchImage.tintColor ?? target; searchTarget = target
            elementMotion.animate("searchIcon",duration: 0.12) { [weak self] p in self?.searchImage.tintColor = sxxwMixColor(from,target,SXXWMotionCurve.standard.value(p)) }
        }
    }
}

@MainActor
public final class SXXWSecureInput: SXXWInput {
    public let visibilityButton: SXXWButton
    public var onVisibilityChanged: ((Bool) -> Void)?
    public init(text: String = "", label: String? = nil, placeholder: String? = nil,
                isVisible: Bool = false, visibilityAccessibleName: String, theme: SXXWUIKitTheme? = nil) {
        visibilityButton = SXXWButton("", image: UIImage(systemName: "eye"), variant: .text, size: .small)
        super.init(text: text, label: label, placeholder: placeholder, theme: theme)
        textField.isSecureTextEntry = !isVisible; textField.textContentType = .password
        visibilityButton.accessibilityLabel = visibilityAccessibleName
        visibilityButton.styleTransitionDuration = 0.12; visibilityButton.styleTransitionCurve = .standard
        visibilityButton.titleLabel.isHidden = true
        visibilityButton.setContentHuggingPriority(.required, for: .horizontal)
        visibilityButton.recipe = { t, button in button.setContentForeground(button.isEnabled ? t.componentColor(.inputStepper) : t.color(.contentDisabled)) }
        trailingView.addArrangedSubview(visibilityButton)
        visibilityButton.onPress = { [weak self] in
            guard let self, self.isEnabled && !self.isReadOnly else { return }
            let nextSecure = !self.textField.isSecureTextEntry
            if self.setSecure(nextSecure) { self.onVisibilityChanged?(!nextSecure) }
        }
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public override func applyTheme(_ resolved: SXXWResolvedTheme) {
        super.applyTheme(resolved); visibilityButton.isEnabled = isEnabled && !isReadOnly
    }
    internal override func updateInteraction() {
        super.updateInteraction(); visibilityButton.isEnabled = isEnabled && !isReadOnly
    }
}
#endif
