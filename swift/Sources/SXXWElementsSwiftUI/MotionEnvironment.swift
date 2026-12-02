#if canImport(UIKit) && canImport(SwiftUI)
import SwiftUI

private struct SXXWReducedMotionKey: EnvironmentKey {
    static let defaultValue = false
}
public extension EnvironmentValues {
    /// Additional host reduction. The system's read-only accessibility preference
    /// still applies, so false inherits rather than disables the system setting.
    var sxxwReducedMotion: Bool {
        get { self[SXXWReducedMotionKey.self] }
        set { self[SXXWReducedMotionKey.self] = newValue }
    }
}
#endif
