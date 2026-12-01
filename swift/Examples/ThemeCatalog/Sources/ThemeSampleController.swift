import UIKit
import SwiftUI
import SXXWThemeUIKit
import SXXWThemeSwiftUI

@MainActor
final class ThemeSampleController: SXXWThemeViewController {
    var offersSwiftUI = true
    private let scroll = UIScrollView()
    private let stack = UIStackView()
    private let heading = UILabel()
    private let summary = UILabel()
    private let modeLabel = UILabel()
    private let modes = UISegmentedControl(items: ["系统", "亮色", "暗色"])
    private let input = UITextField()
    private let slider = UISlider()
    private let toggle = UISwitch()
    private let reset = UIButton(type: .system)
    private var swatches: [(SXXWColorToken, UIView, UILabel)] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "标准主题"
        navigationItem.backBarButtonItem = UIBarButtonItem(title: "返回", style: .plain, target: nil, action: nil)
        if offersSwiftUI {
            let item = UIBarButtonItem(title: "SwiftUI", style: .plain, target: self, action: #selector(showSwiftUI))
            item.accessibilityIdentifier = "catalog.openSwiftUI"
            navigationItem.rightBarButtonItem = item
        }
        scroll.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 16
        view.addSubview(scroll)
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -48),
        ])
        heading.text = "清晰，一以贯之。"
        heading.numberOfLines = 0
        summary.text = "切换外观，内容和编辑状态保持不变。所有控件均为系统控件，用于演示主题。"
        summary.numberOfLines = 0
        modeLabel.accessibilityIdentifier = "theme.currentMode"
        modes.accessibilityIdentifier = "theme.mode"
        modes.addTarget(self, action: #selector(changeMode), for: .valueChanged)
        modes.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        input.placeholder = "在这里输入，切换主题后仍会保留"
        input.accessibilityIdentifier = "theme.input"
        input.accessibilityLabel = "主题预览输入"
        input.borderStyle = .roundedRect
        input.heightAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true
        input.returnKeyType = .done
        input.addTarget(self, action: #selector(endEditing), for: .editingDidEndOnExit)
        slider.value = 0.4
        slider.accessibilityLabel = "预览比例"
        toggle.isOn = true
        toggle.accessibilityLabel = "预览开关"
        let toggleRow = UIStackView(arrangedSubviews: [toggle, UIView()])
        toggleRow.axis = .horizontal
        reset.setTitle("恢复默认", for: .normal)
        reset.accessibilityIdentifier = "theme.reset"
        reset.addTarget(self, action: #selector(resetTheme), for: .touchUpInside)
        reset.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        [heading, summary, modes, modeLabel, input, slider, toggleRow, reset].forEach(stack.addArrangedSubview)
        for token in SXXWColorToken.allCases {
            let chip = UIView()
            chip.layer.cornerRadius = 8
            chip.layer.borderWidth = 1
            chip.translatesAutoresizingMaskIntoConstraints = false
            chip.widthAnchor.constraint(equalToConstant: 36).isActive = true
            chip.heightAnchor.constraint(equalToConstant: 36).isActive = true
            let label = UILabel()
            label.text = token.rawValue
            label.numberOfLines = 0
            let row = UIStackView(arrangedSubviews: [chip, label])
            row.axis = .horizontal
            row.spacing = 12
            row.alignment = .center
            stack.addArrangedSubview(row)
            swatches.append((token, chip, label))
        }
        refreshTheme()
    }

    override func applyTheme(_ resolved: SXXWResolvedTheme) {
        super.applyTheme(resolved)
        heading.font = resolved.font(.headlineMedium)
        heading.textColor = resolved.color(.contentPrimary)
        summary.font = resolved.font(.bodyMedium)
        summary.textColor = resolved.color(.contentSecondary)
        modeLabel.font = resolved.font(.bodySmall)
        modeLabel.textColor = resolved.color(.contentSecondary)
        modeLabel.text = "当前：\(resolved.appearance == .dark ? "暗色" : "亮色")"
        modes.selectedSegmentIndex = SXXWThemeMode.allCases.firstIndex(of: theme.controller.configuration.mode)!
        modes.selectedSegmentTintColor = resolved.color(.brandDefault)
        let controlFont = resolved.font(.labelLarge)
        modes.setTitleTextAttributes([.font: controlFont, .foregroundColor: resolved.color(.contentPrimary)], for: .normal)
        modes.setTitleTextAttributes([.font: controlFont, .foregroundColor: UIColor.white], for: .selected)
        input.font = resolved.font(.bodyLarge)
        input.attributedPlaceholder = NSAttributedString(string: "在这里输入，切换主题后仍会保留", attributes: [
            .font: resolved.font(.bodyLarge), .foregroundColor: resolved.color(.contentSecondary),
        ])
        input.textColor = resolved.color(.contentPrimary)
        input.backgroundColor = resolved.color(.backgroundInput)
        input.tintColor = resolved.color(.brandDefault)
        slider.tintColor = resolved.color(.brandDefault)
        toggle.onTintColor = resolved.color(.brandDefault)
        reset.tintColor = resolved.color(.brandDefault)
        reset.titleLabel?.font = controlFont
        for (token, chip, label) in swatches {
            chip.backgroundColor = resolved.color(token)
            chip.layer.borderColor = resolved.color(.borderPrimary).cgColor
            label.textColor = resolved.color(.contentPrimary)
            label.font = resolved.font(.bodyMedium)
        }
        let bar = navigationController?.navigationBar
        bar?.tintColor = resolved.color(.brandDefault)
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = resolved.color(.backgroundWidget)
        appearance.titleTextAttributes = [.font: resolved.font(.titleMedium), .foregroundColor: resolved.color(.contentPrimary)]
        appearance.largeTitleTextAttributes = [.font: resolved.font(.headlineMedium), .foregroundColor: resolved.color(.contentPrimary)]
        for buttonAppearance in [appearance.buttonAppearance, appearance.doneButtonAppearance, appearance.backButtonAppearance] {
            for state in [buttonAppearance.normal, buttonAppearance.highlighted, buttonAppearance.disabled, buttonAppearance.focused] {
                state.titleTextAttributes = [.font: resolved.font(.bodyLarge)]
            }
        }
        for item in [navigationItem.rightBarButtonItem, navigationItem.backBarButtonItem].compactMap({ $0 }) {
            item.setTitleTextAttributes([.font: resolved.font(.bodyLarge)], for: .normal)
            item.setTitleTextAttributes([.font: resolved.font(.bodyLarge)], for: .highlighted)
        }
        bar?.standardAppearance = appearance
        bar?.compactAppearance = appearance
        bar?.scrollEdgeAppearance = appearance
    }

    @objc private func changeMode() {
        try? theme.controller.setMode(SXXWThemeMode.allCases[modes.selectedSegmentIndex])
    }
    @objc private func resetTheme() { try? theme.controller.reset() }
    @objc private func endEditing() { input.resignFirstResponder() }
    @objc private func showSwiftUI() {
        let controller = UIHostingController(rootView: SXXWThemeScope(theme: theme) { CatalogSwiftUIContent() })
        controller.title = "SwiftUI 封装"
        navigationController?.pushViewController(controller, animated: true)
    }
}

private struct CatalogSwiftUIContent: View {
    @EnvironmentObject private var theme: SXXWUIKitTheme
    var body: some View {
        SXXWThemedController(theme: theme, make: { theme in
            let controller = ThemeSampleController(theme: theme)
            controller.offersSwiftUI = false
            return controller
        })
    }
}
