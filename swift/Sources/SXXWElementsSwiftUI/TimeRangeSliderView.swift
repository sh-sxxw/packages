#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI
import SXXWElementsUIKit
import SXXWThemeSwiftUI

public struct SXXWTimeRangeSliderView: UIViewRepresentable {
    @SXXWThemeSource private var theme: SXXWUIKitTheme
    @Environment(\.isEnabled) private var enabled
    @Binding private var selection: ClosedRange<Int>
    private let duration: Int, step: Int, minimumSpan: Int
    private let startLabel: String, endLabel: String
    private let distribution: [Int], labels: [String], lastBinFraction: CGFloat
    private let valueFormatter: ((Int) -> String)?
    private let onBarTap: ((Int) -> Void)?
    private let onEnd: ((ClosedRange<Int>) -> Void)?, onCancel: ((ClosedRange<Int>) -> Void)?

    public init(duration: Int, selection: Binding<ClosedRange<Int>>, step: Int, minimumSpan: Int = 0,
                startLabel: String, endLabel: String, distribution: [Int] = [], lastBinFraction: CGFloat = 1,
                labels: [String] = [], valueFormatter: ((Int) -> String)? = nil, theme: SXXWUIKitTheme? = nil,
                onBarTap: ((Int) -> Void)? = nil, onEnd: ((ClosedRange<Int>) -> Void)? = nil,
                onCancel: ((ClosedRange<Int>) -> Void)? = nil) {
        self.duration = duration
        self._selection = selection
        self.step = step
        self.minimumSpan = minimumSpan
        self.startLabel = startLabel
        self.endLabel = endLabel
        self.distribution = distribution
        self.lastBinFraction = lastBinFraction
        self.labels = labels
        self.valueFormatter = valueFormatter
        self._theme = SXXWThemeSource(theme)
        self.onBarTap = onBarTap
        self.onEnd = onEnd
        self.onCancel = onCancel
    }

    public func makeUIView(context: Context) -> SXXWTimeRangeSlider {
        SXXWTimeRangeSlider(startLabel: startLabel, endLabel: endLabel, theme: theme)
    }

    public func updateUIView(_ view: SXXWTimeRangeSlider, context: Context) {
        view.setTheme(theme)
        view.isEnabled = enabled
        view.startLabel = startLabel
        view.endLabel = endLabel
        view.labels = labels
        view.distribution = distribution
        view.lastBinFraction = lastBinFraction
        view.configure(duration: duration, selection: selection, step: step, minimumSpan: minimumSpan)
        view.valueFormatter = valueFormatter
        view.onBarTap = onBarTap
        view.onEnd = onEnd
        view.onCancel = onCancel
        view.onValueChanged = { [weak view, binding = _selection] next in
            binding.wrappedValue = next
            view?.setSelection(binding.wrappedValue)
        }
    }

    @available(iOS 16.0, *)
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: SXXWTimeRangeSlider, context: Context) -> CGSize? {
        sxxwElementFittingSize(uiView, proposal: proposal)
    }

    public static func dismantleUIView(_ view: SXXWTimeRangeSlider, coordinator: ()) {
        view.onValueChanged = nil
        view.onBarTap = nil
        view.onEnd = nil
        view.onCancel = nil
        view.valueFormatter = nil
        view.isEnabled = false
    }
}
#endif
