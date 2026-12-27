#if canImport(UIKit)
import UIKit

public struct SXXWButtonDimensions {
    public let height: CGFloat, horizontalPadding: CGFloat, fontSize: CGFloat, cornerRadius: CGFloat, iconSize: CGFloat
    public static func recipe(_ size: SXXWElementSize) -> SXXWButtonDimensions {
        switch size {
        case .extraSmall: return .init(height: 28, horizontalPadding: 8, fontSize: 12, cornerRadius: 4, iconSize: 12)
        case .small: return .init(height: 32, horizontalPadding: 12, fontSize: 12, cornerRadius: 4, iconSize: 12)
        case .medium: return .init(height: 36, horizontalPadding: 12, fontSize: 14, cornerRadius: 8, iconSize: 14)
        case .large: return .init(height: 40, horizontalPadding: 16, fontSize: 14, cornerRadius: 8, iconSize: 16)
        case .extraLarge: return .init(height: 48, horizontalPadding: 20, fontSize: 16, cornerRadius: 12, iconSize: 20)
        }
    }
}

/// Four visual recipes share one native control and accessible name. The visual surface
/// is centered in an independent minimum 44pt hit region, and expands for large text.
@MainActor
open class SXXWButton: SXXWElementControl {
    public var title: String { didSet { titleLabel.text = title; accessibilityLabel = title; invalidateIntrinsicContentSize() } }
    public var image: UIImage? { didSet { icon.image = image; icon.isHidden = image == nil; invalidateIntrinsicContentSize() } }
    public var variant: SXXWButtonVariant { didSet { refreshTheme() } }
    public var size: SXXWElementSize? { didSet { refreshTheme() } }
    public var isLoading = false { didSet { refreshTheme() } }
    public var onPress: (() -> Void)?
    public var configureStyle: ((SXXWButton, SXXWResolvedTheme) -> Void)? { didSet { refreshTheme() } }
    public var fillColor: UIColor? { didSet { refreshTheme() } }
    public var foregroundColor: UIColor? { didSet { refreshTheme() } }
    public var font: UIFont? { didSet { refreshTheme() } }
    public var cornerRadius: CGFloat? { didSet { refreshTheme() } }
    internal var visualHeightOverride: CGFloat?
    internal var visualWidthOverride: CGFloat?
    internal var visualFillsBounds = false
    internal var visualBorderWidth: CGFloat { get { surface.layer.borderWidth } set { surface.layer.borderWidth = newValue } }
    internal var visualBorderColor: UIColor { get { surface.layer.borderColor.map(UIColor.init(cgColor:)) ?? .clear } set { surface.layer.borderColor = newValue.cgColor } }
    internal var horizontalPaddingOverride: CGFloat?
    internal var verticalPaddingOverride: CGFloat?
    internal func setContentForeground(_ color: UIColor) { titleLabel.textColor = color; icon.tintColor = color; trailingIcon.tintColor = color }
    internal var trailingImage: UIImage? { didSet { trailingIcon.image = trailingImage; trailingIcon.isHidden = trailingImage == nil; invalidateIntrinsicContentSize() } }
    internal func setIconGeometry(size: CGFloat,spacing: CGFloat) {
        iconWidth.constant = size; iconHeight.constant = size
        trailingIconWidth.constant = size; trailingIconHeight.constant = size; content.spacing = spacing
    }
    internal func setTrailingIconColor(_ color: UIColor) { trailingIcon.tintColor = color }
    internal var recipe: ((SXXWResolvedTheme, SXXWButton) -> Void)?
    internal var styleTransitionDuration: TimeInterval = 0.2
    internal var styleTransitionCurve: SXXWMotionCurve = .linear
    private var targetStyleColors: [UIColor] = []
    private var targetStyleShape: [CGFloat] = []
    private var targetStyleFont: UIFont?
    private func styleColors() -> [UIColor] { [surface.backgroundColor ?? .clear, titleLabel.textColor ?? .clear, icon.tintColor ?? .clear, surface.layer.borderColor.map(UIColor.init(cgColor:)) ?? .clear, underline.backgroundColor.map(UIColor.init(cgColor:)) ?? .clear, trailingIcon.tintColor ?? .clear] }
    private func setStyleColors(_ colors: [UIColor]) { sxxwWithoutLayerActions { surface.backgroundColor = colors[0]; titleLabel.textColor = colors[1]; icon.tintColor = colors[2]; surface.layer.borderColor = colors[3].cgColor; underline.backgroundColor = colors[4].cgColor; trailingIcon.tintColor = colors[5] } }
    internal var visualCornerRadius: CGFloat { get { surface.layer.cornerRadius } set { surface.layer.cornerRadius = newValue } }
    internal var visualBackgroundColor: UIColor? { get { surface.backgroundColor } set { surface.backgroundColor = newValue } }
    internal var visualUnderlineColor: UIColor { underline.backgroundColor.map(UIColor.init(cgColor:)) ?? .clear }
    internal var showsUnderline = false { didSet { setNeedsLayout() } }
    internal var underlineColor: UIColor? { didSet { sxxwWithoutLayerActions { underline.backgroundColor = (showsUnderline ? underlineColor : .clear)?.cgColor } } }
    public var visualFrame: CGRect { surface.frame }
    public let titleLabel = UILabel()
    private let surface = UIView()
    private let underline = CALayer()
    private let icon = UIImageView()
    private let trailingIcon = UIImageView()
    private let content = UIStackView()
    private let spinner = UIActivityIndicatorView(style: .medium)
    private var iconWidth: NSLayoutConstraint!
    private var iconHeight: NSLayoutConstraint!
    private var trailingIconWidth: NSLayoutConstraint!
    private var trailingIconHeight: NSLayoutConstraint!
    private var leadingInset: NSLayoutConstraint!
    private var trailingInset: NSLayoutConstraint!
    // Preserve the designated initializer overridden by existing subclasses.
    public init(_ title: String, image: UIImage? = nil, variant: SXXWButtonVariant = .filled,
                size: SXXWElementSize? = nil, theme: SXXWUIKitTheme, onPress: (() -> Void)? = nil) {
        self.title = title; self.image = image; self.variant = variant; self.size = size; self.onPress = onPress
        super.init(theme: theme)
        configureButton()
    }

    public init(_ title: String, image: UIImage? = nil, variant: SXXWButtonVariant = .filled,
                size: SXXWElementSize? = nil, theme: SXXWUIKitTheme? = nil, onPress: (() -> Void)? = nil) {
        self.title = title; self.image = image; self.variant = variant; self.size = size; self.onPress = onPress
        super.init(theme: theme)
        configureButton()
    }

    private func configureButton() {
        accessibilityTraits = .button; accessibilityLabel = title
        surface.isUserInteractionEnabled = false; addSubview(surface)
        titleLabel.text = title; titleLabel.numberOfLines = 0; titleLabel.textAlignment = .center
        icon.image = image; icon.contentMode = .scaleAspectFit; icon.isHidden = image == nil
        content.axis = .horizontal; content.spacing = 8; content.alignment = .center; content.isUserInteractionEnabled = false
        trailingIcon.contentMode = .scaleAspectFit; trailingIcon.isHidden = true
        content.addArrangedSubview(icon); content.addArrangedSubview(titleLabel); content.addArrangedSubview(trailingIcon)
        content.translatesAutoresizingMaskIntoConstraints = false; addSubview(content)
        iconWidth = icon.widthAnchor.constraint(equalToConstant: 20); iconHeight = icon.heightAnchor.constraint(equalToConstant: 20)
        trailingIconWidth = trailingIcon.widthAnchor.constraint(equalToConstant: 20); trailingIconHeight = trailingIcon.heightAnchor.constraint(equalToConstant: 20)
        iconWidth.priority = .defaultHigh; trailingIconWidth.priority = .defaultHigh
        leadingInset = content.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 20)
        trailingInset = content.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -20)
        NSLayoutConstraint.activate([iconWidth, iconHeight, trailingIconWidth, trailingIconHeight, leadingInset, trailingInset, content.centerXAnchor.constraint(equalTo: centerXAnchor), content.centerYAnchor.constraint(equalTo: centerYAnchor)])
        spinner.translatesAutoresizingMaskIntoConstraints = false; addSubview(spinner)
        NSLayoutConstraint.activate([spinner.centerXAnchor.constraint(equalTo: centerXAnchor), spinner.centerYAnchor.constraint(equalTo: centerYAnchor)])
        spinner.hidesWhenStopped = false
        elementMotion.onAvailabilityChanged = { [weak self] in self?.updateSpinner() }
        layer.addSublayer(underline); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func dimensions(_ t: SXXWResolvedTheme) -> SXXWButtonDimensions {
        if let size { return .recipe(size) }
        return .init(height: t.controlHeight, horizontalPadding: (try? t.spacing("base")) ?? 16,
                     fontSize: t.fontSize(.labelLarge), cornerRadius: (try? t.radius("button")) ?? 8, iconSize: t.controlIconSize)
    }
    open override var intrinsicContentSize: CGSize {
        let d = dimensions(theme.resolve(for: traitCollection))
        let fitting = content.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        let padding = horizontalPaddingOverride ?? (size == nil ? d.horizontalPadding : ((try? theme.resolve(for: traitCollection).spacing("s\(Int(d.horizontalPadding))")) ?? d.horizontalPadding))
        return CGSize(width: max(44, fitting.width + padding * 2), height: max(44, d.height, fitting.height + (verticalPaddingOverride ?? 8)))
    }
    open override func layoutSubviews() {
        super.layoutSubviews()
        let d = dimensions(theme.resolve(for: traitCollection))
        let height = max(visualHeightOverride ?? d.height, content.bounds.height + (verticalPaddingOverride ?? 8))
        let width = min(bounds.width,visualWidthOverride ?? bounds.width)
        surface.frame = visualFillsBounds ? bounds : CGRect(x: max(0,(bounds.width-width)/2), y: max(0, (bounds.height - height) / 2), width: width, height: min(bounds.height, height))
        sxxwWithoutLayerActions { underline.frame = CGRect(x: 0, y: bounds.height - 2, width: bounds.width, height: 2) }
    }
    open override var isInteractionAvailable: Bool { isEnabled && !isLoading }
    open override func activate() {
        guard isEnabled && !isLoading else { return }
        onPress?(); sendActions(for: .primaryActionTriggered)
    }
    open override func applyTheme(_ t: SXXWResolvedTheme) {
        elementMotion.sampleNow(); let prior = styleColors()
        let priorShape = [surface.layer.cornerRadius,surface.layer.borderWidth], priorFont = titleLabel.font!
        let background: UIColor, foreground: UIColor
        let inactive = !isEnabled || isLoading
        if inactive {
            if isLoading && variant == .filled { background = t.componentColor(.buttonLoadingBackground); foreground = t.componentColor(.buttonLoadingForeground) }
            else { background = variant == .text || variant == .outlined ? .clear : t.componentColor(.buttonDisabledBackground); foreground = t.componentColor(.buttonDisabledForeground) }
        } else {
            switch variant {
            case .filled: background = t.color(isHighlighted || isHovered ? .brandDefaultDim : .brandDefault); foreground = t.color(.contentInverse)
            case .tonal: background = t.componentColor(isHovered || isHighlighted ? .buttonTonalHover : .buttonTonalBackground); foreground = t.color(.contentPrimary)
            case .outlined: background = isHovered || isHighlighted ? t.color(.overlayHover) : .clear; foreground = t.color(.contentPrimary)
            case .text: background = isHovered || isHighlighted ? t.color(.overlayHover) : .clear; foreground = t.color(.brandDefault)
            }
        }
        backgroundColor = .clear; surface.backgroundColor = background
        titleLabel.textColor = foreground; icon.tintColor = foreground; trailingIcon.tintColor = foreground
        let d = dimensions(t)
        let role: SXXWTextRole = size == nil ? .labelLarge : size == .extraLarge ? .titleMedium : d.fontSize == 12 ? .bodySmall : .bodyMedium
        titleLabel.font = t.font(role); titleLabel.adjustsFontForContentSizeCategory = true
        iconWidth?.constant = d.iconSize; iconHeight?.constant = d.iconSize
        trailingIconWidth?.constant = t.controlIconSize; trailingIconHeight?.constant = t.controlIconSize
        let padding = horizontalPaddingOverride ?? (size == nil ? d.horizontalPadding : ((try? t.spacing("s\(Int(d.horizontalPadding))")) ?? d.horizontalPadding))
        leadingInset?.constant = padding; trailingInset?.constant = -padding
        surface.layer.cornerRadius = d.cornerRadius
        surface.layer.borderWidth = variant == .outlined ? 1 : 0
        surface.layer.borderColor = t.color(.borderPrimary).cgColor
        layer.borderWidth = isFocused ? 2 : 0; layer.borderColor = t.color(.brandDefault).cgColor; layer.cornerRadius = d.cornerRadius
        content.alpha = isLoading ? 0 : 1; spinner.color = foreground
        updateSpinner()
        accessibilityValue = isLoading ? loadingAccessibilityValue : nil
        recipe?(t, self)
        if let fillColor { surface.backgroundColor = fillColor }
        if let foregroundColor { titleLabel.textColor = foregroundColor; icon.tintColor = foregroundColor; trailingIcon.tintColor = foregroundColor; spinner.color = foregroundColor }
        if let font { titleLabel.font = font }
        if let cornerRadius { surface.layer.cornerRadius = cornerRadius }
        configureStyle?(self, t)
        let target = styleColors(), shape = [surface.layer.cornerRadius,surface.layer.borderWidth], targetFont = titleLabel.font!
        if targetStyleColors != target || targetStyleShape != shape || targetStyleFont != targetFont {
            let first = targetStyleColors.isEmpty, from = first ? target : prior, fromShape = first ? shape : priorShape
            let fromFont = first ? targetFont : priorFont, fontSize = first ? targetFont.pointSize : priorFont.pointSize
            targetStyleColors = target; targetStyleShape = shape; targetStyleFont = targetFont
            let curve = styleTransitionCurve
            elementMotion.animate("style", duration: styleTransitionDuration) { [weak self] p in
                guard let self else { return }; let progress = curve.value(p)
                self.setStyleColors(zip(from,target).map { sxxwMixColor($0.0,$0.1,progress) })
                self.surface.layer.cornerRadius = SXXWMotionTiming.lerp(fromShape[0],shape[0],progress)
                self.surface.layer.borderWidth = SXXWMotionTiming.lerp(fromShape[1],shape[1],progress)
                if fontSize == targetFont.pointSize { self.titleLabel.font = targetFont }
                else {
                    self.titleLabel.font = p == 1 ? targetFont : p == 0 ? fromFont : UIFont(descriptor: targetFont.fontDescriptor,size: SXXWMotionTiming.lerp(fontSize,targetFont.pointSize,progress))
                    self.invalidateIntrinsicContentSize(); self.setNeedsLayout()
                }
            }
        } else { setStyleColors(prior); surface.layer.cornerRadius = priorShape[0]; surface.layer.borderWidth = priorShape[1]; titleLabel.font = priorFont }
        invalidateIntrinsicContentSize(); setNeedsLayout()
    }
    private func updateSpinner() {
        if isLoading && elementMotion.canAnimate { spinner.startAnimating() } else { spinner.stopAnimating() }
        spinner.isHidden = !isLoading
    }
    internal override func motionPreferenceDidChange() { updateSpinner() }
    public var loadingAccessibilityValue: String? { didSet { refreshTheme() } }
}

@MainActor
public final class SXXWIconButton: SXXWButton {
    public init(image: UIImage, accessibleName: String, tooltip: String? = nil, theme: SXXWUIKitTheme? = nil,
                onPress: (() -> Void)? = nil) throws {
        guard !accessibleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw SXXWElementError.emptyAccessibleName }
        super.init("", image: image, variant: .text, theme: theme, onPress: onPress)
        titleLabel.isHidden = true; horizontalPaddingOverride = 8
        recipe = { t, button in
            if button.isEnabled && !button.isLoading { button.setContentForeground(t.color(.contentPrimary)) }
            button.visualCornerRadius = (try? t.radius("iconButton")) ?? 8
        }
        if #available(iOS 15.0, *), let tooltip { addInteraction(UIToolTipInteraction(defaultToolTip: tooltip)) }
        accessibilityLabel = accessibleName; accessibilityHint = tooltip; refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
}
#endif

#if canImport(UIKit)
/// A menu trigger that resolves only its own responder-chain presenter.
@MainActor
public final class SXXWMenuButton<Value: Hashable>: SXXWButton {
    public private(set) var options: [SXXWElementOption<Value>]
    public var onSelect: ((Value) -> Void)?
    private var menu: SXXWMenu<Value>?
    public init(_ title: String, options: [SXXWElementOption<Value>], theme: SXXWUIKitTheme? = nil) throws {
        guard Set(options.map(\.value)).count == options.count else { throw SXXWElementError.duplicateOption }
        self.options = options
        super.init(title, variant: .tonal, theme: theme)
        titleLabel.textAlignment = .natural; titleLabel.numberOfLines = 1; titleLabel.lineBreakMode = .byTruncatingTail
        trailingImage = UIImage(systemName: "chevron.down")
        recipe = { t, button in
            button.visualBackgroundColor = t.componentColor(.inputFill)
            button.visualBorderWidth = 1; button.visualBorderColor = try! t.semanticColor("border.primary")
            button.visualCornerRadius = (try? t.radius("menu")) ?? (try? t.radius("button")) ?? 4
            button.visualHeightOverride = t.controlHeight
            button.titleLabel.font = t.font(.bodyMedium)
            button.setContentForeground(t.color(button.isInteractionAvailable ? .contentPrimary : .contentDisabled))
        }
        refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public func setOptions(_ items: [SXXWElementOption<Value>]) throws {
        guard Set(items.map(\.value)).count == items.count else { throw SXXWElementError.duplicateOption }
        options = items; refreshTheme()
    }
    public override var isInteractionAvailable: Bool { super.isInteractionAvailable && options.contains(where: \.isEnabled) }
    internal override func motionPreferenceDidChange() { super.motionPreferenceDidChange(); menu?.prefersReducedMotion = sxxwIsMotionReduced(for: self) }
    public override func activate() {
        guard isInteractionAvailable else { return }
        var responder: UIResponder? = next
        while let current = responder {
            if let presenter = current as? UIViewController {
                guard sxxwMenuPresenterIsAvailable(presenter) else { return }
                menu = try? SXXWMenu(options: options, theme: theme) { [weak self] in self?.onSelect?($0) }
                menu?.prefersReducedMotion = sxxwIsMotionReduced(for: self)
                menu?.present(from: presenter, anchor: self)
                return
            }
            responder = current.next
        }
    }
}
#endif
