#if canImport(UIKit)
import UIKit

@MainActor
public final class SXXWCard: SXXWElementView {
    public let content: UIView
    public var configureStyle: ((SXXWCard, SXXWResolvedTheme) -> Void)? { didSet { refreshTheme() } }
    public var padding: CGFloat { didSet { updateInsets() } }
    public var showsBorder = false { didSet { refreshTheme() } }
    public var clipsContent = false { didSet { clipsToBounds = clipsContent } }
    private var constraintsForInsets: [NSLayoutConstraint] = []
    public convenience init(content: UIView, padding: CGFloat = 16, theme: SXXWUIKitTheme? = nil) {
        self.init(content: content, padding: padding, theme: theme, fallback: { SXXWUIKitTheme() })
    }
    internal init(content: UIView, padding: CGFloat, theme: SXXWUIKitTheme?,
                  fallback: @escaping @MainActor () -> SXXWUIKitTheme) {
        self.content = content; self.padding = padding
        super.init(theme: theme, fallback: fallback)
        content.translatesAutoresizingMaskIntoConstraints = false; addSubview(content)
        updateInsets(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func updateInsets() {
        NSLayoutConstraint.deactivate(constraintsForInsets)
        constraintsForInsets = [content.topAnchor.constraint(equalTo: topAnchor, constant: padding), content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -padding), content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: padding), content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -padding)]
        NSLayoutConstraint.activate(constraintsForInsets); invalidateIntrinsicContentSize()
    }
    public override func applyTheme(_ t: SXXWResolvedTheme) {
        backgroundColor = t.color(.backgroundCard); layer.cornerRadius = (try? t.radius("card")) ?? 8
        layer.borderColor = t.color(.borderCard).cgColor; layer.borderWidth = showsBorder ? 1 : 0
        configureStyle?(self, t)
    }
    public override var intrinsicContentSize: CGSize {
        let s = content.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        return CGSize(width: s.width + padding * 2, height: s.height + padding * 2)
    }
}

public enum SXXWBadgeKind { case info, success, warning, error }
@MainActor
public final class SXXWBadge: SXXWElementView {
    public let label = UILabel()
    private var requestedCornerRadius: CGFloat = 999
    public var text: String { didSet { label.text = text; invalidateIntrinsicContentSize() } }
    public var kind: SXXWBadgeKind { didSet { refreshTheme() } }
    public init(_ text: String, kind: SXXWBadgeKind = .info, theme: SXXWUIKitTheme? = nil) {
        self.text = text; self.kind = kind
        super.init(theme: theme); label.text = text; label.numberOfLines = 0
        pin(label, in: self, insets: .init(top: 4, leading: 8, bottom: 4, trailing: 8)); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public override func applyTheme(_ t: SXXWResolvedTheme) {
        let foreground: SXXWColorToken, fill: SXXWColorToken
        switch kind {
        case .info: foreground = .brandDefault; fill = .brandDefaultOpacity
        case .success: foreground = .upPositive; fill = .upPositiveOpacity
        case .warning: foreground = t.appearance == .light ? .warningDefaultHover : .warningDefault; fill = .warningDefaultOpacity
        case .error: foreground = .downNegative; fill = .downNegativeOpacity
        }
        backgroundColor = t.color(fill); label.textColor = t.color(foreground); label.font = t.font(.labelMedium)
        requestedCornerRadius = (try? t.radius("badge")) ?? 999
        updateCornerRadius(); setNeedsLayout()
        label.adjustsFontForContentSizeCategory = true; invalidateIntrinsicContentSize()
    }
    public override func layoutSubviews() { super.layoutSubviews(); updateCornerRadius() }
    private func updateCornerRadius() { layer.cornerRadius = min(requestedCornerRadius, min(bounds.width, bounds.height) / 2) }
    public override var intrinsicContentSize: CGSize { let s = label.intrinsicContentSize; return CGSize(width: s.width + 16, height: s.height + 8) }
}

@MainActor
public final class SXXWDivider: SXXWElementView {
    public var axis: NSLayoutConstraint.Axis { didSet { invalidateIntrinsicContentSize(); setNeedsDisplay() } }
    public var thickness: CGFloat = 1 { didSet { precondition(thickness.isFinite && thickness > 0); invalidateIntrinsicContentSize(); setNeedsDisplay() } }
    public var inset: CGFloat = 0 { didSet { setNeedsDisplay() } }
    public init(axis: NSLayoutConstraint.Axis = .horizontal, theme: SXXWUIKitTheme? = nil) {
        self.axis = axis; super.init(theme: theme); isOpaque = false; isAccessibilityElement = false; refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    public override var intrinsicContentSize: CGSize { axis == .horizontal ? CGSize(width: UIView.noIntrinsicMetric, height: thickness) : CGSize(width: thickness, height: UIView.noIntrinsicMetric) }
    public override func applyTheme(_ t: SXXWResolvedTheme) { setNeedsDisplay() }
    public override func draw(_ rect: CGRect) {
        theme.resolve(for: traitCollection).color(.borderPrimary).setFill()
        let line = axis == .horizontal ? CGRect(x: inset, y: 0, width: max(0, bounds.width - inset * 2), height: thickness) : CGRect(x: 0, y: inset, width: thickness, height: max(0, bounds.height - inset * 2))
        UIBezierPath(rect: line).fill()
    }
}

public enum SXXWStateKind { case empty, error, loading }
@MainActor
open class SXXWStateView: SXXWElementView {
    public let titleLabel = UILabel(), messageLabel = UILabel()
    public let imageView = UIImageView()
    public let actionButton: SXXWButton
    public let progress: SXXWProgress
    public var kind: SXXWStateKind { didSet { updateState() } }
    // Preserve the designated initializer overridden by existing subclasses.
    public init(kind: SXXWStateKind = .empty, title: String, message: String? = nil, image: UIImage? = nil,
                actionTitle: String? = nil, loadingAccessibleName: String = "", theme: SXXWUIKitTheme, onAction: (() -> Void)? = nil) {
        self.kind = kind; actionButton = SXXWButton(actionTitle ?? "", variant: .tonal, onPress: onAction)
        progress = SXXWProgress(accessibleName: loadingAccessibleName)
        super.init(theme: theme)
        configureState(title: title, message: message, image: image, actionTitle: actionTitle)
    }

    public init(kind: SXXWStateKind = .empty, title: String, message: String? = nil, image: UIImage? = nil,
                actionTitle: String? = nil, loadingAccessibleName: String = "", theme: SXXWUIKitTheme? = nil, onAction: (() -> Void)? = nil) {
        self.kind = kind; actionButton = SXXWButton(actionTitle ?? "", variant: .tonal, onPress: onAction)
        progress = SXXWProgress(accessibleName: loadingAccessibleName)
        super.init(theme: theme)
        configureState(title: title, message: message, image: image, actionTitle: actionTitle)
    }

    private func configureState(title: String, message: String?, image: UIImage?, actionTitle: String?) {
        let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 12; stack.alignment = .center
        titleLabel.text = title; titleLabel.numberOfLines = 0; titleLabel.textAlignment = .center
        messageLabel.text = message; messageLabel.numberOfLines = 0; messageLabel.textAlignment = .center
        imageView.image = image; imageView.contentMode = .scaleAspectFit; imageView.isHidden = image == nil; imageView.isAccessibilityElement = false
        pin(stack, in: self, insets: .init(top: 24, leading: 16, bottom: 24, trailing: 16))
        [imageView, progress, titleLabel, messageLabel, actionButton].forEach(stack.addArrangedSubview)
        messageLabel.isHidden = message == nil; actionButton.isHidden = actionTitle == nil
        updateState(); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    private func updateState() { progress.isHidden = kind != .loading; progress.isAnimating = kind == .loading; imageView.isHidden = kind == .loading || imageView.image == nil }
    open override func applyTheme(_ t: SXXWResolvedTheme) {
        titleLabel.font = t.font(.titleMedium); titleLabel.textColor = t.color(.contentPrimary)
        messageLabel.font = t.font(.bodyMedium); messageLabel.textColor = t.componentColor(.emptyForeground)
        imageView.tintColor = t.componentColor(.emptyForeground)
    }
}

@MainActor
public final class SXXWEmpty: SXXWStateView {
    public init(title: String, message: String? = nil, image: UIImage? = nil, actionTitle: String? = nil,
                theme: SXXWUIKitTheme? = nil, onAction: (() -> Void)? = nil) {
        super.init(kind: .empty, title: title, message: message, image: image, actionTitle: actionTitle, theme: theme, onAction: onAction)
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
}
#endif
