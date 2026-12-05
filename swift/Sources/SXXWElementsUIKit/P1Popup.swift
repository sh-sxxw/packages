#if canImport(UIKit)
import UIKit

public enum SXXWPopupPlacement { case above, below }
public enum SXXWPopupAppearance { case popup, datePicker }

@MainActor internal final class SXXWP1ResultRelay<Value> {
    var onResult: ((SXXWPresentationResult<Value>) -> Void)?
    var onValue: ((Value) -> Void)?
    func deliver(_ result: SXXWPresentationResult<Value>) { if case .value(let value) = result { onValue?(value) }; onResult?(result) }
}

/// One anchored renderer shared by interactive Popup, information Tooltip and
/// date panels. The plain reference popup has no entrance/exit animation.
@MainActor
open class SXXWPopupController<Value>: SXXWThemeViewController, SXXWMotionPreferenceProviding {
    public let content: UIView
    public var placement: SXXWPopupPlacement = .above
    public var maximumWidth: CGFloat = 280
    public var maximumHeight: CGFloat?
    public var contentPadding: CGFloat = 12
    public var gap: CGFloat = 4
    public var showsArrow = true
    public var appearance: SXXWPopupAppearance = .popup
    public var scrollable = true
    public var treatsContentAsModal = true
    public var prefersReducedMotion = false { didSet { if isViewLoaded { motion.ownerPreferenceChanged(); sxxwNotifyMotionPreference(in: view) } } }
    public private(set) var isClosing = false
    public let body = UIView()
    private let backdrop = UIControl(),scroll = UIScrollView(),arrow = CAShapeLayer()
    private let delivery: SXXWResultDelivery<Value>
    private var pending: SXXWPresentationResult<Value>?
    private weak var anchor: UIView?
    internal var anchorRect: ((UIView) -> CGRect)?
    private weak var originalWindow: UIWindow?
    private var displayLink: CADisplayLink?
    private lazy var follower = SXXWPopupFollower(owner: self)
    private lazy var motion = SXXWElementMotion(owner: view)
    internal var transitionMotion: SXXWElementMotion { motion }
    private var contentWidth: NSLayoutConstraint?,contentInsets: [NSLayoutConstraint] = []
    private var baseFrame = CGRect.zero,lastAnchor = CGRect.null,keyboardTop: CGFloat?
    private var fill = UIColor.clear,border = UIColor.clear,radius: CGFloat = 8
    internal private(set) var presentationFraction: CGFloat = 1
    public init(content: UIView,theme: SXXWUIKitTheme,onResult: @escaping (SXXWPresentationResult<Value>) -> Void) {
        self.content = content; delivery = SXXWResultDelivery(onResult)
        super.init(theme: theme); modalPresentationStyle = .overFullScreen
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    /// Returns false without consuming the result channel if the supplied local
    /// presenter/anchor cannot currently host a popup.
    @discardableResult public func present(from presenter: UIViewController,anchor: UIView) -> Bool {
        guard !delivery.isCompleted,!isClosing,presentingViewController == nil,anchor.window != nil,presenter.viewIfLoaded?.window === anchor.window,sxxwMenuPresenterIsAvailable(presenter),maximumWidth.isFinite,maximumWidth > 0,contentPadding.isFinite,contentPadding >= 0,gap.isFinite,gap >= 0,maximumHeight.map({ $0.isFinite && $0 > 0 }) ?? true else { return false }
        self.anchor = anchor; originalWindow = anchor.window
        presenter.present(self,animated: false); return true
    }
    open override func viewDidLoad() {
        super.viewDidLoad(); view.backgroundColor = .clear; pin(backdrop,in: view); backdrop.addTarget(self,action: #selector(outside),for: .touchUpInside)
        view.layer.addSublayer(arrow); view.addSubview(body); body.layer.shadowColor = UIColor.black.cgColor; body.layer.shadowOpacity = appearance == .datePicker ? 0.4 : 0; body.layer.shadowRadius = 12; body.layer.shadowOffset = CGSize(width: 0,height: 8)
        pin(scroll,in: body); scroll.contentInsetAdjustmentBehavior = .never
        content.translatesAutoresizingMaskIntoConstraints = false; scroll.addSubview(content)
        contentInsets = [content.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor,constant: contentPadding),content.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor,constant: -contentPadding),content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor,constant: contentPadding),content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor,constant: -contentPadding)]
        contentWidth = content.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor,constant: -contentPadding*2); NSLayoutConstraint.activate(contentInsets+[contentWidth!])
        NotificationCenter.default.addObserver(self,selector: #selector(keyboard(_:)),name: UIResponder.keyboardWillChangeFrameNotification,object: nil)
        refreshTheme()
    }
    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated); view.semanticContentAttribute = anchor?.effectiveUserInterfaceLayoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight
        view.accessibilityViewIsModal = treatsContentAsModal; view.layoutIfNeeded(); applyPresentation(appearance == .datePicker && !prefersReducedMotion && !UIAccessibility.isReduceMotionEnabled ? 0 : 1)
    }
    open override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated); becomeFirstResponder()
        displayLink = CADisplayLink(target: follower,selector: #selector(SXXWPopupFollower.tick)); displayLink?.add(to: .main,forMode: .common)
        motion.animate("popup",duration: appearance == .datePicker ? 0.16 : 0) { [weak self] p in self?.applyPresentation(SXXWMotionCurve.easeOut.value(p)) }
        UIAccessibility.post(notification: treatsContentAsModal ? .screenChanged : .layoutChanged,argument: content)
    }
    open override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated); displayLink?.invalidate(); displayLink = nil; motion.finishAll()
        if presentingViewController == nil || isBeingDismissed { delivery.complete(pending ?? .cancelled(.hostRemoved)) }
    }
    deinit { displayLink?.invalidate(); NotificationCenter.default.removeObserver(self) }
    fileprivate func followAnchor() {
        guard !isClosing else { return }
        guard let anchor,anchor.window != nil,anchor.window === originalWindow,!anchor.isHidden else { cancel(.hostRemoved,animated: false); return }
        let frame = anchor.convert(anchorRect?(anchor) ?? anchor.bounds,to: view)
        if frame != lastAnchor { lastAnchor = frame; view.setNeedsLayout() }
    }
    @objc private func keyboard(_ note: Notification) {
        guard let window = view.window,let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let local = view.convert(window.convert(frame,from: window.screen.coordinateSpace),from: window)
        keyboardTop = local.intersects(view.bounds) ? local.minY : nil; view.setNeedsLayout()
    }
    open override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews(); guard let anchor else { return }
        var safe = view.safeAreaLayoutGuide.layoutFrame.insetBy(dx: 12,dy: 12)
        if let keyboardTop { safe.size.height = max(0,min(safe.maxY,keyboardTop-12)-safe.minY) }
        guard safe.width > 0 && safe.height > 0 else { return }
        let source = anchor.convert(anchorRect?(anchor) ?? anchor.bounds,to: view),arrowHeight: CGFloat = showsArrow ? 7 : 0
        let natural = content.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        let width = min(maximumWidth,safe.width,max(1,natural.width > 0 ? natural.width+contentPadding*2 : maximumWidth))
        let measured = content.systemLayoutSizeFitting(CGSize(width: max(1,width-contentPadding*2),height: 0),withHorizontalFittingPriority: .required,verticalFittingPriority: .fittingSizeLevel)
        let above = max(0,min(safe.maxY,source.minY)-safe.minY-gap-arrowHeight),below = max(0,safe.maxY-max(safe.minY,source.maxY)-gap-arrowHeight)
        let height = min(max(above,below),maximumHeight ?? safe.height,max(1,measured.height+contentPadding*2))
        let preferred = placement == .above ? above : below,alternate = placement == .above ? below : above
        let isAbove = height <= preferred || preferred >= alternate ? placement == .above : placement != .above
        let x = min(max(safe.minX,source.midX-width/2),safe.maxX-width)
        let y = min(max(safe.minY,isAbove ? source.minY-gap-arrowHeight-height : source.maxY+gap+arrowHeight),safe.maxY-height)
        baseFrame = CGRect(x: x,y: y,width: width,height: height)
        body.bounds = CGRect(origin: .zero,size: baseFrame.size); body.center = CGPoint(x: baseFrame.midX,y: baseFrame.midY)
        body.layer.cornerRadius = radius; body.layer.shadowPath = UIBezierPath(roundedRect: body.bounds,cornerRadius: radius).cgPath
        body.layer.borderWidth = appearance == .datePicker ? 1 : 0; body.layer.borderColor = border.cgColor
        scroll.isScrollEnabled = scrollable; scroll.layer.cornerRadius = radius; scroll.clipsToBounds = true
        let triangle = UIBezierPath(),arrowX = min(max(x+radius+7,source.midX),x+width-radius-7),baseY = isAbove ? baseFrame.maxY-1 : baseFrame.minY+1
        triangle.move(to: CGPoint(x: arrowX-7,y: baseY)); triangle.addLine(to: CGPoint(x: arrowX,y: isAbove ? baseFrame.maxY+7 : baseFrame.minY-7)); triangle.addLine(to: CGPoint(x: arrowX+7,y: baseY)); triangle.close()
        sxxwWithoutLayerActions { arrow.path = triangle.cgPath; arrow.fillColor = fill.cgColor; arrow.isHidden = !showsArrow }
        applyPresentation(presentationFraction)
    }
    private func applyPresentation(_ p: CGFloat) {
        presentationFraction = p; body.alpha = p; arrow.opacity = Float(p)
        if appearance == .datePicker { body.transform = CGAffineTransform(translationX: 0,y: -4*(1-p)).scaledBy(x: 0.96+0.04*p,y: 0.96+0.04*p) } else { body.transform = .identity }
    }
    @objc private func outside() { cancel(.backdrop) }
    public func cancel(_ reason: SXXWDismissReason = .programmatic,animated: Bool = true) { finish(.cancelled(reason),animated: animated) }
    public func finish(_ result: SXXWPresentationResult<Value>,animated: Bool = true) {
        guard !isClosing else { return }; isClosing = true; pending = result; displayLink?.invalidate(); displayLink = nil
        guard presentingViewController != nil else { delivery.complete(result); return }
        body.isUserInteractionEnabled = false; motion.sampleNow(); let from = presentationFraction
        motion.animate("popup",duration: animated && appearance == .datePicker ? 0.12 : 0,frame: { [weak self] p in self?.applyPresentation(from*(1-SXXWMotionCurve.easeIn.value(p))) },completion: { [weak self] in self?.removePresentation(result) })
    }
    private func removePresentation(_ result: SXXWPresentationResult<Value>,completion: (() -> Void)? = nil) {
        super.dismiss(animated: false) { [self] in
            if let anchor,anchor.window != nil,!anchor.isHidden,anchor.isUserInteractionEnabled { if anchor.canBecomeFirstResponder { anchor.becomeFirstResponder() }; if #available(iOS 15.0, *) { UIFocusSystem.focusSystem(for: anchor)?.requestFocusUpdate(to: anchor) }; anchor.superview?.setNeedsFocusUpdate(); anchor.superview?.updateFocusIfNeeded(); UIAccessibility.post(notification: .layoutChanged,argument: anchor) }
            delivery.complete(result); completion?()
        }
    }
    open override func dismiss(animated flag: Bool,completion: (() -> Void)? = nil) { guard !isClosing else { completion?(); return }; isClosing = true; pending = .cancelled(.programmatic); displayLink?.invalidate(); displayLink = nil; motion.cancel("popup"); removePresentation(.cancelled(.programmatic),completion: completion) }
    open override var canBecomeFirstResponder: Bool { true }
    open override var keyCommands: [UIKeyCommand]? { [UIKeyCommand(input: UIKeyCommand.inputEscape,modifierFlags: [],action: #selector(escape))] }
    @objc private func escape() { cancel(.escape) }
    open override func accessibilityPerformEscape() -> Bool { cancel(.escape); return true }
    open override func applyTheme(_ t: SXXWResolvedTheme) {
        view.backgroundColor = .clear; fill = t.componentColor(appearance == .datePicker ? .datePickerPanel : .menuFill); body.backgroundColor = fill
        border = t.componentColor(.datePickerBorder); radius = appearance == .datePicker ? (t.appearance == .dark ? 8 : 6) : ((try? t.radius("menu")) ?? 8)
        sxxwSetPopupContentTheme(content,theme: theme); view.setNeedsLayout()
    }
}

@MainActor private final class SXXWPopupFollower: NSObject {
    weak var owner: SXXWPopupControllerProtocol?
    init<Value>(owner: SXXWPopupController<Value>) { self.owner = owner }
    @objc func tick() { owner?.sxxwFollowAnchor() }
}
@MainActor private protocol SXXWPopupControllerProtocol: AnyObject { func sxxwFollowAnchor() }
extension SXXWPopupController: SXXWPopupControllerProtocol { fileprivate func sxxwFollowAnchor() { followAnchor() } }
@MainActor private func sxxwSetPopupContentTheme(_ view: UIView,theme: SXXWUIKitTheme) {
    if let element = view as? SXXWElementView { element.setTheme(theme) }
    else if let control = view as? SXXWElementControl { control.setTheme(theme) }
    else { for child in view.subviews { sxxwSetPopupContentTheme(child,theme: theme) } }
}

/// A stable local trigger owns a popup presentation without a global presenter.
@MainActor
public final class SXXWPopupButton<Value>: SXXWElementView {
    public let button: SXXWButton
    public let content: UIView
    public var placement: SXXWPopupPlacement = .above
    public var onResult: ((SXXWPresentationResult<Value>) -> Void)? { didSet { resultRelay.onResult = onResult } }
    private let resultRelay = SXXWP1ResultRelay<Value>()
    public private(set) var activePopup: SXXWPopupController<Value>?
    public var isEnabled = true { didSet { button.isEnabled = isEnabled; if !isEnabled { activePopup?.cancel(.programmatic,animated: false) } } }
    public init(title: String,content: UIView,theme: SXXWUIKitTheme) {
        self.content = content; button = SXXWButton(title,variant: .outlined,theme: theme); super.init(theme: theme); pin(button,in: self)
        button.onPress = { [weak self] in self?.toggle() }
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    @discardableResult public func show() -> Bool {
        guard isEnabled,activePopup == nil else { return false }
        var responder: UIResponder? = self; var presenter: UIViewController?
        while let node = responder { if let controller = node as? UIViewController { presenter = controller; break }; responder = node.next }
        guard let presenter else { return false }
        let relay = resultRelay
        let popup = SXXWPopupController<Value>(content: content,theme: theme) { [weak self,relay] result in self?.activePopup = nil; self?.button.accessibilityValue = nil; relay.deliver(result) }
        popup.placement = placement; popup.prefersReducedMotion = sxxwIsMotionReduced(for: self)
        guard popup.present(from: presenter,anchor: button) else { return false }; activePopup = popup; button.accessibilityValue = "Expanded"; return true
    }
    public func toggle() { if let activePopup { activePopup.cancel(.programmatic) } else { _ = show() } }
    public func close(_ reason: SXXWDismissReason = .programmatic) { activePopup?.cancel(reason) }
    public override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { activePopup?.cancel(.hostRemoved,animated: false) } }
    internal override func motionPreferenceDidChange() { activePopup?.prefersReducedMotion = sxxwIsMotionReduced(for: self) }
    public override var intrinsicContentSize: CGSize { button.intrinsicContentSize }
    public override func applyTheme(_ t: SXXWResolvedTheme) { button.setTheme(theme); activePopup?.setTheme(theme) }
}

@MainActor
public final class SXXWTooltip: SXXWElementView {
    public let button: SXXWButton
    public var text: String { didSet { label.text = text; button.accessibilityHint = text; activePopup?.view.setNeedsLayout() } }
    public var isEnabled = true { didSet { button.isEnabled = isEnabled; if !isEnabled { activePopup?.cancel(.programmatic,animated: false) } } }
    public private(set) var activePopup: SXXWPopupController<Void>?
    private let label = UILabel()
    public init(title: String,text: String,accessibleName: String,theme: SXXWUIKitTheme) {
        precondition(!accessibleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        self.text = text; button = SXXWButton(title,variant: .text,theme: theme); super.init(theme: theme)
        label.text = text; label.numberOfLines = 0; pin(button,in: self); button.accessibilityLabel = accessibleName; button.accessibilityHint = text
        button.onPress = { [weak self] in self?.show() }; button.addGestureRecognizer(UILongPressGestureRecognizer(target: self,action: #selector(longPress(_:)))); refreshTheme()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    @objc private func longPress(_ gesture: UILongPressGestureRecognizer) { if gesture.state == .began { show() } }
    public func show() {
        guard isEnabled else { return }; if let activePopup { activePopup.cancel(.programmatic); return }
        var node: UIResponder? = self
        while let responder = node {
            if let presenter = responder as? UIViewController {
                let popup = SXXWPopupController<Void>(content: label,theme: theme) { [weak self] _ in self?.activePopup = nil }; popup.treatsContentAsModal = false
                if popup.present(from: presenter,anchor: button) { activePopup = popup }; return
            }; node = responder.next
        }
    }
    public override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { activePopup?.cancel(.hostRemoved,animated: false) } }
    public override func applyTheme(_ t: SXXWResolvedTheme) { button.setTheme(theme); label.font = t.font(.bodySmall); label.adjustsFontForContentSizeCategory = true; label.textColor = t.color(.contentPrimary); activePopup?.setTheme(theme) }
    public override var intrinsicContentSize: CGSize { button.intrinsicContentSize }
}
#endif
