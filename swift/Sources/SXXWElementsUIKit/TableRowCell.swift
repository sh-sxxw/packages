#if os(iOS)
import UIKit
import SXXWThemeUIKit

/// A single reuse pool for all accessories. Keep the native switch for its
/// accessibility, keyboard and pointer behavior.
@MainActor
final class TableRowCell: UITableViewCell {
    static let reuseID = "SXXWTableRow"
    var configuredRevision: UInt = 0
    var onToggle: ((TableRowCell, Bool) -> Void)?

    private let icon = UIImageView()
    private let title = UILabel()
    private let subtitle = UILabel()
    private let value = UILabel()
    private let labels = UIStackView()
    private let textAndValue = UIStackView()
    private let content = UIStackView()
    private lazy var iconWidth = icon.widthAnchor.constraint(equalToConstant: 0)
    private lazy var valueWidth = value.widthAnchor.constraint(lessThanOrEqualTo: textAndValue.widthAnchor, multiplier: 0.45)
    private lazy var minimumHeight = contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
    private lazy var trailingSymbol = UIImageView()
    private lazy var toggle: UISwitch = {
        let control = UISwitch()
        control.addTarget(self, action: #selector(toggleChanged), for: .valueChanged)
        return control
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        for label in [title, subtitle, value] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }
        icon.contentMode = .scaleAspectFit
        labels.axis = .vertical
        labels.addArrangedSubview(title)
        labels.addArrangedSubview(subtitle)
        textAndValue.addArrangedSubview(labels)
        textAndValue.addArrangedSubview(value)
        value.setContentHuggingPriority(.init(251), for: .horizontal)
        value.setContentCompressionResistancePriority(.init(751), for: .horizontal)
        labels.setContentHuggingPriority(.defaultLow, for: .horizontal)
        content.alignment = .center
        content.addArrangedSubview(icon)
        content.addArrangedSubview(textAndValue)
        content.translatesAutoresizingMaskIntoConstraints = false
        content.accessibilityElementsHidden = true
        contentView.addSubview(content)
        minimumHeight.priority = .init(999)
        let guide = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            content.topAnchor.constraint(equalTo: guide.topAnchor),
            content.bottomAnchor.constraint(equalTo: guide.bottomAnchor),
            icon.heightAnchor.constraint(equalTo: icon.widthAnchor),
            minimumHeight
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Use init(style:reuseIdentifier:)") }

    @objc private func toggleChanged() { onToggle?(self, toggle.isOn) }

    override var semanticContentAttribute: UISemanticContentAttribute {
        didSet {
            if semanticContentAttribute != oldValue { setNeedsLayout() }
        }
    }

    override func layoutSubviews() {
        // A table's forced direction can stop at UITableViewCell's content view.
        // Mirror the stacks too, including when SwiftUI changes direction in place.
        let rtl = effectiveUserInterfaceLayoutDirection == .rightToLeft
        let direction: UISemanticContentAttribute = rtl ? .forceRightToLeft : .forceLeftToRight
        if content.semanticContentAttribute != direction {
            content.semanticContentAttribute = direction
            textAndValue.semanticContentAttribute = direction
        }
        super.layoutSubviews()
        // Numeric strings have no intrinsic writing direction. Align with the
        // interface so that a checkmark never displaces just the selected year.
        let leading: NSTextAlignment = rtl ? .right : .left
        let trailing: NSTextAlignment = rtl ? .left : .right
        let valueAlignment = textAndValue.axis == .vertical ? leading : trailing
        if title.textAlignment != leading { title.textAlignment = leading }
        if subtitle.textAlignment != leading { subtitle.textAlignment = leading }
        if value.textAlignment != valueAlignment { value.textAlignment = valueAlignment }
    }

    func configure(_ row: SXXWTableRow, enabled: Bool, theme: SXXWResolvedTheme) {
        let enabled = enabled && row.isEnabled
        let primary: SXXWColorToken = row.isDestructive ? .downNegative : .contentPrimary
        backgroundColor = theme.color(.backgroundCard)
        tintColor = theme.color(enabled ? .brandDefault : .contentDisabled)
        title.text = row.title
        title.font = theme.font(.bodyLarge)
        title.textColor = theme.color(enabled ? primary : .contentDisabled)
        subtitle.text = row.subtitle
        subtitle.isHidden = row.subtitle?.isEmpty != false
        subtitle.font = theme.font(.bodySmall)
        subtitle.textColor = theme.color(enabled ? .contentSecondary : .contentDisabled)
        value.text = row.value
        value.isHidden = row.value?.isEmpty != false
        value.font = theme.font(.bodyMedium)
        value.textColor = subtitle.textColor
        icon.image = row.image
        icon.tintColor = row.isDestructive ? title.textColor : tintColor
        if let image = row.image {
            icon.isHidden = false
            if image.isSymbolImage || image.renderingMode == .alwaysTemplate {
                iconWidth.constant = theme.controlIconSize
            } else {
                let maximum = max(theme.controlIconSize, theme.controlHeight - 2 * (try! theme.spacing("s8")))
                iconWidth.constant = min(maximum, max(image.size.width, image.size.height))
            }
            iconWidth.isActive = true
        } else {
            iconWidth.isActive = false
            icon.isHidden = true
        }
        minimumHeight.constant = max(44, theme.controlHeight)
        let padding = try! theme.spacing("s10")
        let inset = try! theme.spacing("s16")
        contentView.directionalLayoutMargins = .init(top: padding, leading: inset, bottom: padding, trailing: inset)
        content.spacing = try! theme.spacing("s12")
        labels.spacing = try! theme.spacing("s4")
        let stacked = theme.traits.preferredContentSizeCategory.isAccessibilityCategory
        valueWidth.isActive = !stacked && !value.isHidden
        textAndValue.axis = stacked ? .vertical : .horizontal
        textAndValue.alignment = stacked ? .fill : .center
        textAndValue.spacing = stacked ? labels.spacing : try! theme.spacing("itemGap")
        setNeedsLayout()

        let label = [row.title, row.subtitle].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
        accessibilityIdentifier = row.id
        accessibilityLabel = label
        accessibilityValue = row.value
        if #available(iOS 18.0, *) {
            accessibilityExpandedStatus = row.disclosure.map { $0.isExpanded ? .expanded : .collapsed } ?? .unsupported
        } else if let disclosure = row.disclosure {
            accessibilityValue = disclosure.accessibilityValue
        }
        isAccessibilityElement = true
        accessibilityTraits = row.isSelectable ? (row.accessory == .externalLink ? .link : .button) : .staticText
        if !enabled { accessibilityTraits.insert(.notEnabled) }
        selectionStyle = enabled && row.isSelectable ? .default : .none
        if let disclosure = row.disclosure {
            let image = disclosure.isExpanded ? UIImage(systemName: "chevron.down")
                : UIImage(systemName: "chevron.forward") ?? UIImage(systemName: "chevron.right")?.imageFlippedForRightToLeftLayoutDirection()
            setTrailingSymbol(image, theme: theme, enabled: enabled)
        } else if case let .toggle(isOn) = row.accessory {
            isAccessibilityElement = false
            toggle.accessibilityLabel = [label, row.value].compactMap { $0 }.joined(separator: ", ")
            toggle.accessibilityIdentifier = row.id + ".toggle"
            toggle.onTintColor = theme.componentColor(.switchOnTrack)
            toggle.isEnabled = enabled
            if toggle.isOn != isOn { toggle.setOn(isOn, animated: false) }
            accessoryType = .none
            if accessoryView !== toggle { accessoryView = toggle }
        } else {
            if row.accessory != .externalLink { accessoryView = nil }
            switch row.accessory {
            case .checkmark:
                accessoryType = .checkmark
                accessibilityTraits.insert(.selected)
            case .disclosure: accessoryType = .disclosureIndicator
            case .externalLink:
                let image = UIImage(systemName: "arrow.up.forward") ?? UIImage(systemName: "arrow.up.right")
                setTrailingSymbol(image, theme: theme, enabled: enabled)
            default: accessoryType = .none
            }
        }
    }

    private func setTrailingSymbol(_ image: UIImage?, theme: SXXWResolvedTheme, enabled: Bool) {
        accessoryType = .none
        trailingSymbol.image = image
        trailingSymbol.tintColor = theme.color(enabled ? .contentSecondary : .contentDisabled)
        trailingSymbol.preferredSymbolConfiguration = .init(font: theme.font(.bodyMedium))
        trailingSymbol.sizeToFit()
        trailingSymbol.isAccessibilityElement = false
        if accessoryView !== trailingSymbol { accessoryView = trailingSymbol }
    }
}
#endif
