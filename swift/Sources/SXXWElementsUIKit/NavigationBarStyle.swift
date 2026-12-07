#if os(iOS)
import UIKit

/// Title styles for the system navigation bar. The host supplies the title and actions.
public enum SXXWNavigationBarStyle: Sendable {
    case inline
    case large

    /// Applies the title style without changing the bar's system material or its items.
    @MainActor
    public func apply(to item: UINavigationItem, in bar: UINavigationBar) {
        switch self {
        case .inline:
            item.largeTitleDisplayMode = .never
        case .large:
            bar.prefersLargeTitles = true
            item.largeTitleDisplayMode = .always
        }
    }
}
#endif
