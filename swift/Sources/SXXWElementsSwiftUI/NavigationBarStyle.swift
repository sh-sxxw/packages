#if os(iOS) && canImport(SwiftUI)
import SwiftUI
import SXXWElementsUIKit

@available(iOS 14.0, *)
public extension View {
    /// Applies the shared title style to a page in its existing system navigation stack.
    func sxxwNavigationBarStyle(_ style: SXXWNavigationBarStyle) -> some View {
        switch style {
        case .inline: navigationBarTitleDisplayMode(.inline)
        case .large: navigationBarTitleDisplayMode(.large)
        }
    }
}
#endif
