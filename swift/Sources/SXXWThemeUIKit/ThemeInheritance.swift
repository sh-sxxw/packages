#if canImport(UIKit)
import UIKit
import ObjectiveC

@MainActor private var scopeKey: UInt8 = 0
@MainActor private var bindingKey: UInt8 = 0
@MainActor private var dependentsKey: UInt8 = 0

// UIKit can move a whole unthemed stack between two scopes without changing
// a descendant's direct superview or window. A trait signals this move without
// retaining a controller inside a trait collection.
@available(iOS 17.0, *)
private struct SXXWScopeIdentity: UITraitDefinition {
    static let defaultValue: ObjectIdentifier? = nil
}

public extension UIView {
    /// The nearest UIKit scope. Set on a window or container once. Assign nil to
    /// remove the local override. There is no process-wide theme or window lookup.
    var sxxwTheme: SXXWUIKitTheme? {
        get {
            var node: UIView? = self
            while let view = node {
                if let binding = view.sxxwBinding { return binding.theme }
                if let installed = view.sxxwInstalledTheme { return installed }
                node = view.superview
            }
            return nil
        }
        set {
            if let binding = sxxwBinding {
                binding.setOverride(newValue)
                return
            }
            guard sxxwInstalledTheme !== newValue else { return }
            objc_setAssociatedObject(self, &scopeKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            sxxwSignalScope(newValue)
            sxxwRebindChildren()
        }
    }
}

private extension UIView {
    func sxxwSignalScope(_ theme: SXXWUIKitTheme?) {
        if #available(iOS 17.0, *) {
            if let theme {
                traitOverrides[SXXWScopeIdentity.self] = ObjectIdentifier(theme)
            } else {
                traitOverrides.remove(SXXWScopeIdentity.self)
            }
        }
    }

    var sxxwInstalledTheme: SXXWUIKitTheme? {
        objc_getAssociatedObject(self, &scopeKey) as? SXXWUIKitTheme
    }

    var sxxwBinding: SXXWThemeBinding? {
        get { objc_getAssociatedObject(self, &bindingKey) as? SXXWThemeBinding }
        set { objc_setAssociatedObject(self, &bindingKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    // A presented controller may be outside its anchor's physical subtree.
    // This weak list is allocated only at actual presentation boundaries.
    var sxxwDependents: NSHashTable<SXXWThemeBinding>? {
        get { objc_getAssociatedObject(self, &dependentsKey) as? NSHashTable<SXXWThemeBinding> }
        set { objc_setAssociatedObject(self, &dependentsKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    // Walk only when a scope changes identity. Ordinary palette updates go
    // straight to the subscribers of the existing controller.
    func sxxwRebindChildren() {
        for dependent in sxxwDependents?.allObjects ?? [] { dependent.updateSource() }
        for child in subviews {
            if let binding = child.sxxwBinding {
                (binding.host ?? binding).updateSource()
            } else if child.sxxwInstalledTheme == nil {
                child.sxxwRebindChildren()
            }
        }
    }
}

/// Shared by a page, Element or native adapter. Only the owner installs the
/// observation. Reparenting changes the source without changing the native view.
@MainActor
package final class SXXWThemeBinding {
    private weak var view: UIView?
    private var explicit: SXXWUIKitTheme?
    private var fallback: SXXWUIKitTheme?
    private let makeDefault: @MainActor () -> SXXWUIKitTheme
    private var observation: SXXWThemeObservation?
    private var refresh: (() -> Void)?
    // An Element that is itself a controller's root view keeps its own
    // binding. The controller supplies its parent scope, not an override.
    fileprivate weak var host: SXXWThemeBinding?
    private weak var sourceView: UIView?
    private var externalSource: (() -> UIView?)?
    package private(set) var theme: SXXWUIKitTheme

    package init(_ value: SXXWUIKitTheme?, makeDefault: @escaping @MainActor () -> SXXWUIKitTheme = { SXXWUIKitTheme() }) {
        explicit = value
        self.makeDefault = makeDefault
        theme = value ?? makeDefault()
        if value == nil { fallback = theme }
    }

    package func attach(to view: UIView, externalSource: (() -> UIView?)? = nil,
                        refresh: @escaping () -> Void) {
        if let old = self.view, old !== view {
            if old.sxxwBinding === self { old.sxxwBinding = nil }
            if old.sxxwBinding?.host === self { old.sxxwBinding?.host = nil }
        }
        self.view = view
        self.refresh = refresh
        self.externalSource = externalSource
        if let installed = view.sxxwInstalledTheme {
            if explicit == nil { explicit = installed }
            objc_setAssociatedObject(view, &scopeKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
        if let element = view.sxxwBinding, element !== self {
            element.host = self
        } else {
            view.sxxwBinding = self
            if #available(iOS 17.0, *) {
                view.registerForTraitChanges([SXXWScopeIdentity.self]) { (view: UIView, _: UITraitCollection) in
                    guard let binding = view.sxxwBinding else { return }
                    (binding.host ?? binding).updateSource()
                }
            }
        }
        if let explicit { view.sxxwSignalScope(view.sxxwBinding?.explicit ?? explicit) }
        observe()
        if !updateSource() { propagate() }
    }

    package func stop() {
        observation?.cancel()
        observation = nil
    }

    private func observe() {
        stop()
        observation = try? theme.controller.observe(deliverCurrent: false) { [weak self] _ in
            self?.refresh?()
        }
    }

    package func setOverride(_ value: SXXWUIKitTheme?, refreshIfUnchanged: Bool = false) {
        if explicit !== value {
            explicit = value
            if let view, let root = view.sxxwBinding {
                view.sxxwSignalScope(root.explicit ?? root.host?.explicit)
            }
        }
        if observation == nil, view != nil { observe() }
        if !updateSource(), refreshIfUnchanged { refresh?() }
    }

    @discardableResult
    package func updateSource() -> Bool {
        let next: SXXWUIKitTheme
        let external = explicit == nil ? externalSource?() : nil
        if external !== sourceView {
            sourceView?.sxxwDependents?.remove(self)
            sourceView = external
            if let external {
                if external.sxxwDependents == nil { external.sxxwDependents = .weakObjects() }
                external.sxxwDependents?.add(self)
            }
        }
        if let source = explicit ?? host?.theme ?? external?.sxxwTheme ?? view?.superview?.sxxwTheme {
            next = source
            fallback = nil
        } else {
            next = fallback ?? makeDefault()
            fallback = next
        }
        guard theme !== next else { return false }
        theme = next
        if observation != nil { observe() }
        refresh?()
        propagate()
        return true
    }

    private func propagate() {
        guard let view else { return }
        if let element = view.sxxwBinding, element !== self {
            element.updateSource()
        } else {
            view.sxxwRebindChildren()
        }
    }
}
#endif
