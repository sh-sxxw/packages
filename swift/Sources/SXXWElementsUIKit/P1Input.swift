#if canImport(UIKit)
import UIKit

public struct SXXWFormattedNumberEdit: Equatable {
    public let canonical: String,display: String
    public let baseOffset: Int,extentOffset: Int
}

/// String-only grouping. It never rounds, parses money, changes precision or
/// converts the canonical '.' separator to a floating-point value.
public struct SXXWInputNumberFormat: Equatable {
    public let groupSeparator: String
    public let decimalSeparator: String
    public init(groupSeparator: String = ",", decimalSeparator: String = ".") {
        precondition(groupSeparator.utf16.count == 1 && decimalSeparator.utf16.count == 1 && groupSeparator != decimalSeparator)
        precondition(!"0123456789-".contains(groupSeparator) && !"0123456789-".contains(decimalSeparator))
        self.groupSeparator = groupSeparator; self.decimalSeparator = decimalSeparator
    }
    public static func isCanonical(_ value: String) -> Bool {
        value.range(of: "^-?[0-9]*(\\.[0-9]*)?$",options: .regularExpression) != nil
    }
    public func canonicalize(_ display: String) -> String {
        let raw = display.replacingOccurrences(of: groupSeparator,with: "").replacingOccurrences(of: decimalSeparator,with: ".")
        var output = "", decimal = false
        for (index,scalar) in raw.unicodeScalars.enumerated() {
            if scalar.value >= 48 && scalar.value <= 57 { output.unicodeScalars.append(scalar) }
            else if scalar == "." && !decimal { output += "."; decimal = true }
            else if scalar == "-" && index == 0 { output += "-" }
        }
        return output
    }
    public func display(_ canonical: String) -> String {
        precondition(Self.isCanonical(canonical),"Expected an ASCII canonical number string")
        let negative = canonical.hasPrefix("-"), raw = negative ? String(canonical.dropFirst()) : canonical
        let components = raw.split(separator: ".",maxSplits: 1,omittingEmptySubsequences: false)
        let integer = Array(components[0]); var grouped = ""
        for (index,digit) in integer.enumerated() { if index > 0 && (integer.count-index)%3 == 0 { grouped += groupSeparator }; grouped.append(digit) }
        return (negative ? "-" : "") + grouped + (components.count > 1 ? decimalSeparator + components[1] : "")
    }
    public func displayOffset(in display: String,canonicalOffset: Int) -> Int {
        guard canonicalOffset > 0 else { return 0 }
        let units = Array(display.utf16), separator = groupSeparator.utf16.first!; var seen = 0
        for index in units.indices where units[index] != separator {
            seen += 1
            if seen == canonicalOffset { var end = index+1; while end < units.count && units[end] == separator { end += 1 }; return end }
        }
        return units.count
    }
    public func format(_ display: String,selection: NSRange?) -> (canonical: String,display: String,selection: NSRange?) {
        let canonical = canonicalize(display), formatted = self.display(canonical)
        guard let selection else { return (canonical,formatted,nil) }
        let raw = display as NSString
        func map(_ offset: Int) -> Int { displayOffset(in: formatted,canonicalOffset: canonicalize(raw.substring(to: min(max(0,offset),raw.length))).utf16.count) }
        let from = map(selection.location), to = map(selection.location+selection.length)
        return (canonical,formatted,NSRange(location: from,length: max(0,to-from)))
    }
    /// Maps endpoints independently, preserving a backward selection's order.
    public func format(_ display: String,baseOffset: Int,extentOffset: Int) -> SXXWFormattedNumberEdit {
        let canonical = canonicalize(display),formatted = self.display(canonical),raw = display as NSString
        func map(_ offset: Int) -> Int { guard offset >= 0 else { return formatted.utf16.count }; return displayOffset(in: formatted,canonicalOffset: canonicalize(raw.substring(to: min(offset,raw.length))).utf16.count) }
        return SXXWFormattedNumberEdit(canonical: canonical,display: formatted,baseOffset: map(baseOffset),extentOffset: map(extentOffset))
    }
}

@MainActor
private final class SXXWGroupedInput: SXXWInput {
    var onSelectionChanged: (() -> Void)?

    func textFieldDidChangeSelection(_ textField: UITextField) {
        onSelectionChanged?()
    }

    override func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        let allowsEdit = super.textField(textField, shouldChangeCharactersIn: range, replacementString: string)
        if allowsEdit { onSelectionChanged?() }
        return allowsEdit
    }
}

/// Keeps one UITextField and defers formatting and canonical events throughout
/// marked-text composition. The host owns the canonical number string.
@MainActor
public final class SXXWNumberInput: SXXWElementView {
    public let input: SXXWInput
    public let actionButton: SXXWButton
    public private(set) var text: String
    public var numberFormat: SXXWInputNumberFormat { didSet { if oldValue != numberFormat && input.textField.markedTextRange == nil { _ = setText(text) } } }
    private var appliedFormat: SXXWInputNumberFormat
    private var formattedDisplay: String
    private var lastFormattedSelection: NSRange?
    public var isEnabled = true { didSet { updateInteraction() } }
    public var isReadOnly = false { didSet { updateInteraction() } }
    public var actionTitle: String? { didSet { updateAction() } }
    /// Optional icon style; the title remains the readable action name.
    public var actionImage: UIImage? { didSet { updateAction() } }
    private let actionSeparator = UIView(),actionSeparatorLine = UIView()
    private var textActionHugging = UILayoutPriority.defaultLow,textActionCompression = UILayoutPriority.defaultHigh
    public var onTextChanged: ((String) -> Void)?
    public var onAction: (() -> Void)?
    public var onSubmit: ((String) -> Void)?
    public init(text: String = "",label: String? = nil,placeholder: String? = nil,numberFormat: SXXWInputNumberFormat = .init(),theme: SXXWUIKitTheme) {
        precondition(SXXWInputNumberFormat.isCanonical(text))
        self.text = text; self.numberFormat = numberFormat; self.appliedFormat = numberFormat
        formattedDisplay = numberFormat.display(text)
        let editor = SXXWGroupedInput(text: formattedDisplay,label: label,placeholder: placeholder,theme: theme)
        input = editor
        actionButton = SXXWButton("",variant: .text,size: .large,theme: theme)
        super.init(theme: theme); pin(input,in: self)
        input.textField.keyboardType = .numbersAndPunctuation
        actionButton.isHidden = true; actionButton.visualHeightOverride = 28; actionButton.horizontalPaddingOverride = 0
        textActionHugging = actionButton.contentHuggingPriority(for: .horizontal); textActionCompression = actionButton.contentCompressionResistancePriority(for: .horizontal)
        actionButton.styleTransitionDuration = 0.12; actionButton.styleTransitionCurve = .standard
        actionButton.recipe = { t,b in b.visualBackgroundColor = .clear; b.visualBorderWidth = 0; b.setContentForeground(t.componentColor(.inputValue)); b.titleLabel.font = sxxwP1Font(t,.bodySmall,size: 13); b.setIconGeometry(size: 16,spacing: 0) }
        actionSeparator.addSubview(actionSeparatorLine); actionSeparatorLine.translatesAutoresizingMaskIntoConstraints = false
        let separatorWidth = actionSeparator.widthAnchor.constraint(equalToConstant: 17); separatorWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([separatorWidth,actionSeparatorLine.centerXAnchor.constraint(equalTo: actionSeparator.centerXAnchor),actionSeparatorLine.centerYAnchor.constraint(equalTo: actionSeparator.centerYAnchor),actionSeparatorLine.widthAnchor.constraint(equalToConstant: 1),actionSeparatorLine.heightAnchor.constraint(equalToConstant: 12)])
        actionSeparator.isHidden = true; input.trailingView.addArrangedSubview(actionSeparator)
        input.trailingView.addArrangedSubview(actionButton)
        actionButton.onPress = { [weak self] in guard let self, self.isEnabled && !self.isReadOnly else { return }; self.onAction?() }
        editor.onSelectionChanged = { [weak self] in self?.recordSelection() }
        input.onTextChanged = { [weak self] _ in self?.editingChanged() }
        input.onSubmit = { [weak self] _ in guard let self, self.input.textField.markedTextRange == nil else { return }; self.onSubmit?(self.text) }
        refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func updateAction() {
        let hasImage = actionImage != nil
        let readableTitle = actionTitle?.trimmingCharacters(in: .whitespacesAndNewlines)
        actionButton.image = actionImage?.withAlignmentRectInsets(.zero); actionButton.title = hasImage && (readableTitle?.isEmpty ?? true) ? "Input action" : actionTitle ?? ""
        actionButton.titleLabel.isHidden = hasImage
        actionButton.isHidden = !hasImage && actionTitle?.isEmpty != false
        actionButton.visualWidthOverride = hasImage ? 24 : nil
        actionButton.setContentHuggingPriority(hasImage ? .required : textActionHugging,for: .horizontal)
        actionButton.setContentCompressionResistancePriority(hasImage ? .required : textActionCompression,for: .horizontal)
        actionSeparator.isHidden = !hasImage
        actionButton.setNeedsLayout(); invalidateIntrinsicContentSize()
    }
    @discardableResult public func setText(_ canonical: String) -> Bool {
        precondition(SXXWInputNumberFormat.isCanonical(canonical))
        guard input.textField.markedTextRange == nil else { return false }
        applyCanonical(canonical); return true
    }
    private func applyCanonical(_ canonical: String) {
        let display = numberFormat.display(canonical)
        if input.text == display {
            text = canonical
            appliedFormat = numberFormat
            formattedDisplay = display
            recordSelection()
            return
        }
        let oldDisplay = input.text as NSString, newDisplay = display as NSString
        // selectionAffinity is optional UITextInput protocol API; UITextField
        // on the supported runtime does not necessarily implement its selectors.
        let supportsAffinity = input.textField.responds(to: NSSelectorFromString("selectionAffinity")) && input.textField.responds(to: NSSelectorFromString("setSelectionAffinity:"))
        let affinity: UITextStorageDirection? = supportsAffinity ? input.textField.selectionAffinity : nil
        func remap(_ oldOffset: Int) -> Int {
            let canonicalOffset = appliedFormat.canonicalize(oldDisplay.substring(to: oldOffset)).utf16.count
            let mapped = numberFormat.displayOffset(in: display,canonicalOffset: canonicalOffset)
            // Both sides of a grouping separator share the same canonical offset.
            if oldOffset < oldDisplay.length,
               oldDisplay.character(at: oldOffset) == appliedFormat.groupSeparator.utf16.first,
               mapped > 0,
               newDisplay.character(at: mapped-1) == numberFormat.groupSeparator.utf16.first {
                return mapped-1
            }
            return mapped
        }
        let selection = input.selectedOffsets.map { range in
            let start = min(max(0,range.location),oldDisplay.length)
            let end = start+min(max(0,range.length),oldDisplay.length-start)
            let from = remap(start), to = remap(end)
            return NSRange(location: from,length: max(0,to-from))
        }
        text = canonical; _ = input.setText(display)
        if let selection { restoreSelection(selection) }
        if let affinity { input.textField.selectionAffinity = affinity }
        appliedFormat = numberFormat
        formattedDisplay = display
        recordSelection()
    }
    internal func editingChanged() {
        guard isEnabled && !isReadOnly && input.textField.markedTextRange == nil else { return }
        let editedDisplay = input.text
        let canonical = appliedFormat.canonicalize(editedDisplay)
        let groupingCaret = canonical == text ? caretAcrossDeletedGrouping(in: editedDisplay) : nil
        applyCanonical(canonical)
        if let groupingCaret {
            // The separator is display-only. Place the caret on the other side
            // so a second deletion in the same direction reaches a digit.
            restoreSelection(NSRange(location: groupingCaret, length: 0))
            recordSelection()
        } else {
            onTextChanged?(canonical)
        }
    }

    private func recordSelection() {
        guard input.textField.markedTextRange == nil, input.text == formattedDisplay else { return }
        lastFormattedSelection = input.selectedOffsets
    }

    private func caretAcrossDeletedGrouping(in editedDisplay: String) -> Int? {
        guard let selection = input.selectedOffsets, selection.length == 0 else { return nil }
        let previous = formattedDisplay as NSString
        let index = selection.location
        guard index >= 0, index < previous.length,
              previous.length == editedDisplay.utf16.count + 1,
              previous.character(at: index) == appliedFormat.groupSeparator.utf16.first,
              previous.replacingCharacters(in: NSRange(location: index,length: 1),with: "") == editedDisplay else { return nil }
        let forward = lastFormattedSelection == NSRange(location: index,length: 0)
        return index + (forward ? 1 : 0)
    }

    private func restoreSelection(_ range: NSRange) {
        let field = input.textField, count = input.text.utf16.count
        if let begin = field.position(from: field.beginningOfDocument,offset: min(count,range.location)),let end = field.position(from: field.beginningOfDocument,offset: min(count,range.location+range.length)) { field.selectedTextRange = field.textRange(from: begin,to: end) }
    }
    private func updateInteraction() { input.isEnabled = isEnabled; input.isReadOnly = isReadOnly; actionButton.isEnabled = isEnabled && !isReadOnly }
    public override func applyTheme(_ t: SXXWResolvedTheme) { input.setTheme(theme); actionButton.setTheme(theme); actionSeparatorLine.backgroundColor = t.color(.borderPrimary); input.prefersReducedMotion = prefersReducedMotion; invalidateIntrinsicContentSize() }
    public override var intrinsicContentSize: CGSize { input.intrinsicContentSize }
}

/// A composition of two independently owned editors; narrow proposals reflow
/// vertically without replacing either native UITextField.
@MainActor
public final class SXXWInputPair: SXXWElementView {
    public let firstInput: SXXWInput
    public let secondInput: SXXWInput
    private var lastMeasuredSize = CGSize.zero
    public var onFirstChanged: ((String) -> Void)?
    public var onSecondChanged: ((String) -> Void)?
    public var isEnabled = true { didSet { firstInput.isEnabled = isEnabled; secondInput.isEnabled = isEnabled } }
    public var isReadOnly = false { didSet { firstInput.isReadOnly = isReadOnly; secondInput.isReadOnly = isReadOnly } }
    public init(first: String = "",second: String = "",firstLabel: String? = nil,secondLabel: String? = nil,theme: SXXWUIKitTheme) {
        firstInput = SXXWInput(text: first,label: firstLabel,theme: theme); secondInput = SXXWInput(text: second,label: secondLabel,theme: theme)
        super.init(theme: theme); addSubview(firstInput); addSubview(secondInput)
        firstInput.onTextChanged = { [weak self] in self?.onFirstChanged?($0) }; secondInput.onTextChanged = { [weak self] in self?.onSecondChanged?($0) }; refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func metrics(_ width: CGFloat) -> (first: CGSize,second: CGSize,wraps: Bool) {
        let available = max(0,width),firstWidth = min(240,available),secondWidth = min(96,available)
        func height(_ input: SXXWInput,_ width: CGFloat) -> CGFloat { input.systemLayoutSizeFitting(CGSize(width: width,height: 0),withHorizontalFittingPriority: .required,verticalFittingPriority: .fittingSizeLevel).height }
        return (CGSize(width: firstWidth,height: height(firstInput,firstWidth)),CGSize(width: secondWidth,height: height(secondInput,secondWidth)),available < 344)
    }
    public override func sizeThatFits(_ size: CGSize) -> CGSize {
        let width = size.width.isFinite && size.width > 0 ? size.width : 344,m = metrics(width)
        return CGSize(width: min(344,width),height: m.wraps ? m.first.height+8+m.second.height : max(m.first.height,m.second.height))
    }
    public override func systemLayoutSizeFitting(_ targetSize: CGSize) -> CGSize {
        sizeThatFits(targetSize)
    }
    public override func systemLayoutSizeFitting(_ targetSize: CGSize,withHorizontalFittingPriority horizontalFittingPriority: UILayoutPriority,verticalFittingPriority: UILayoutPriority) -> CGSize {
        let proposedWidth = targetSize.width.isFinite && targetSize.width > 0 ? targetSize.width : bounds.width > 0 ? bounds.width : 344
        var result = sizeThatFits(CGSize(width: proposedWidth,height: 0))
        if horizontalFittingPriority == .required { result.width = proposedWidth }
        if verticalFittingPriority == .required && targetSize.height.isFinite && targetSize.height >= 0 { result.height = targetSize.height }
        return result
    }
    public override func layoutSubviews() {
        super.layoutSubviews(); let m = metrics(bounds.width),rtl = effectiveUserInterfaceLayoutDirection == .rightToLeft
        firstInput.frame = CGRect(x: rtl ? bounds.width-m.first.width : 0,y: 0,width: m.first.width,height: m.first.height)
        secondInput.frame = CGRect(x: rtl ? bounds.width-m.second.width-(m.wraps ? 0 : m.first.width+8) : m.wraps ? 0 : m.first.width+8,y: m.wraps ? m.first.height+8 : 0,width: m.second.width,height: m.second.height)
        let measured = sizeThatFits(bounds.size); if measured != lastMeasuredSize { lastMeasuredSize = measured; invalidateIntrinsicContentSize() }
    }
    public override func applyTheme(_ t: SXXWResolvedTheme) { firstInput.setTheme(theme); secondInput.setTheme(theme); invalidateIntrinsicContentSize(); setNeedsLayout() }
    public override var intrinsicContentSize: CGSize { sizeThatFits(CGSize(width: bounds.width > 0 ? bounds.width : 344,height: 0)) }
}
#endif
