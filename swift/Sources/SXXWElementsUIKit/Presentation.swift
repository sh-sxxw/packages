#if canImport(UIKit)
import UIKit

public enum SXXWDismissReason: Equatable { case cancelButton, backdrop, escape, gesture, programmatic, hostRemoved }
public enum SXXWPresentationResult<Value> { case value(Value), cancelled(SXXWDismissReason) }

/// A presentation's one result channel. A second dismissal race cannot overwrite the first result.
@MainActor
public final class SXXWResultDelivery<Value> {
    public private(set) var isCompleted = false
    private var completion: ((SXXWPresentationResult<Value>) -> Void)?
    public init(_ completion: @escaping (SXXWPresentationResult<Value>) -> Void) { self.completion = completion }
    @discardableResult public func complete(_ result: SXXWPresentationResult<Value>) -> Bool {
        guard !isCompleted else { return false }
        isCompleted = true; let callback = completion; completion = nil; callback?(result); return true
    }
}

@MainActor
open class SXXWDialogController<Value>: SXXWThemeViewController, UIAdaptivePresentationControllerDelegate, SXXWMotionPreferenceProviding {
    public var prefersReducedMotion = false { didSet { if prefersReducedMotion != oldValue && isViewLoaded { panelMotion.ownerPreferenceChanged(); sxxwNotifyMotionPreference(in: view) } } }
    public let content: UIView
    public let actions = UIStackView()
    public let titleLabel = UILabel()
    public let bodyScrollView = UIScrollView()
    public let panel = UIView()
    public var dismissesOnBackdrop = false
    /// Called for a close request when provided. The host then calls finish/cancel; no double close.
    public var onCloseRequested: ((SXXWDismissReason) -> Void)?
    public private(set) var isFinishing = false
    private let delivery: SXXWResultDelivery<Value>
    private var pendingResult: SXXWPresentationResult<Value>?
    private var hasAppeared = false
    private var entranceAnimated = false
    private let isSheet: Bool
    internal var motionRecipe: SXXWModalMotionRecipe
    private let backdrop = UIControl()
    private let immediateTransition = SXXWImmediateTransitionDelegate()
    private lazy var panelMotion = SXXWElementMotion(owner: view)
    internal var transitionMotion: SXXWElementMotion { panelMotion }
    internal private(set) var panelMotionSample: (opacity: CGFloat, offset: CGFloat, scrim: CGFloat) = (1,0,1)
    private func applyMotion(_ value: (opacity: CGFloat, offset: CGFloat, scrim: CGFloat)) {
        panelMotionSample = value; panel.alpha = value.opacity
        panel.transform = CGAffineTransform(translationX: 0,y: panel.bounds.height * value.offset)
        backdrop.alpha = value.scrim
    }
    private func animateEntrance() {
        panelMotion.animate("modal",duration: motionRecipe.entranceDuration,frame: { [weak self] p in
            guard let self else { return }; self.applyMotion(self.motionRecipe.sample(entering: true,fraction: p))
        },completion: { [weak self] in self?.announceTitle() })
    }
    private func closeAfterMotion(animated: Bool, completion: @escaping () -> Void) {
        panelMotion.sampleNow(); let from = panelMotionSample, recipe = motionRecipe
        panelMotion.cancel("modal"); panelMotion.cancel("keyboard")
        guard animated && hasAppeared else { applyMotion((0,from.offset,0)); completion(); return }
        panel.isUserInteractionEnabled = false
        panelMotion.animate("modal",duration: recipe.exitDuration,frame: { [weak self] p in
            let exit = recipe.sample(entering: false,fraction: p)
            let offset = recipe == .panel ? from.offset + exit.offset : recipe == .choiceSheet ? SXXWMotionTiming.lerp(from.offset,1,exit.offset) : 0
            self?.applyMotion((from.opacity * exit.opacity,offset,from.scrim * exit.scrim))
        },completion: completion)
    }
    private let availableArea = UILayoutGuide()
    private var availableBottom: NSLayoutConstraint?
    public weak var restoresFocusTo: UIView?
    // Preserve the designated initializer overridden by existing subclasses.
    public init(title: String, content: UIView, isSheet: Bool = false, theme: SXXWUIKitTheme,
                onResult: @escaping (SXXWPresentationResult<Value>) -> Void) {
        self.content = content; self.isSheet = isSheet; motionRecipe = isSheet ? .panel : .centerDialog; delivery = SXXWResultDelivery(onResult)
        super.init(theme: theme)
        configureDialog(title: title)
    }

    public init(title: String, content: UIView, isSheet: Bool = false, theme: SXXWUIKitTheme? = nil,
                onResult: @escaping (SXXWPresentationResult<Value>) -> Void) {
        self.content = content; self.isSheet = isSheet; motionRecipe = isSheet ? .panel : .centerDialog; delivery = SXXWResultDelivery(onResult)
        super.init(theme: theme)
        configureDialog(title: title)
    }

    private func configureDialog(title: String) {
        titleLabel.text = title; titleLabel.numberOfLines = 0
        modalPresentationStyle = .overFullScreen; transitioningDelegate = immediateTransition
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
    open override func viewDidLoad() {
        super.viewDidLoad()
        backdrop.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backdrop)
        NSLayoutConstraint.activate([backdrop.leadingAnchor.constraint(equalTo: view.leadingAnchor), backdrop.trailingAnchor.constraint(equalTo: view.trailingAnchor), backdrop.topAnchor.constraint(equalTo: view.topAnchor), backdrop.bottomAnchor.constraint(equalTo: view.bottomAnchor)])
        backdrop.addTarget(self, action: #selector(backdropActivated), for: .touchUpInside)
        panel.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(panel)
        let outer = UIStackView(); outer.axis = .vertical; outer.spacing = 16
        actions.axis = .vertical; actions.spacing = 8
        outer.addArrangedSubview(titleLabel); outer.addArrangedSubview(bodyScrollView); outer.addArrangedSubview(actions)
        pin(outer, in: panel, insets: .init(top: 24, leading: 20, bottom: 20, trailing: 20))
        content.translatesAutoresizingMaskIntoConstraints = false; bodyScrollView.addSubview(content)
        NSLayoutConstraint.activate([content.topAnchor.constraint(equalTo: bodyScrollView.contentLayoutGuide.topAnchor), content.bottomAnchor.constraint(equalTo: bodyScrollView.contentLayoutGuide.bottomAnchor), content.leadingAnchor.constraint(equalTo: bodyScrollView.contentLayoutGuide.leadingAnchor), content.trailingAnchor.constraint(equalTo: bodyScrollView.contentLayoutGuide.trailingAnchor), content.widthAnchor.constraint(equalTo: bodyScrollView.frameLayoutGuide.widthAnchor)])
        let desiredHeight = bodyScrollView.heightAnchor.constraint(equalTo: content.heightAnchor); desiredHeight.priority = .defaultHigh; desiredHeight.isActive = true
        let desiredWidth = panel.widthAnchor.constraint(equalToConstant: isSheet ? 540 : 360); desiredWidth.priority = .defaultHigh
        view.addLayoutGuide(availableArea)
        availableBottom = availableArea.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        NSLayoutConstraint.activate([availableArea.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), availableArea.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor), availableArea.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor), availableBottom!])
        let bottom = panel.bottomAnchor.constraint(lessThanOrEqualTo: availableArea.bottomAnchor, constant: -12)
        NSLayoutConstraint.activate([desiredWidth, panel.leadingAnchor.constraint(greaterThanOrEqualTo: availableArea.leadingAnchor, constant: 16), panel.trailingAnchor.constraint(lessThanOrEqualTo: availableArea.trailingAnchor, constant: -16), panel.centerXAnchor.constraint(equalTo: view.centerXAnchor), panel.topAnchor.constraint(greaterThanOrEqualTo: availableArea.topAnchor, constant: 12), bottom])
        if isSheet { panel.bottomAnchor.constraint(equalTo: availableArea.bottomAnchor, constant: -12).isActive = true }
        else { panel.centerYAnchor.constraint(equalTo: availableArea.centerYAnchor).isActive = true }
        bodyScrollView.keyboardDismissMode = .interactive
        NotificationCenter.default.addObserver(self, selector: #selector(updateKeyboard(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        view.accessibilityViewIsModal = true
        presentationController?.delegate = self
        refreshTheme()
    }
    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated); view.layoutIfNeeded()
        entranceAnimated = animated && !hasAppeared
        if !hasAppeared { applyMotion(entranceAnimated && !prefersReducedMotion && !UIAccessibility.isReduceMotionEnabled ? motionRecipe.sample(entering: true,fraction: 0) : (1,0,1)) }
    }
    open override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated); hasAppeared = true; presentationController?.delegate = self
        if entranceAnimated && !isFinishing { animateEntrance() } else if !isFinishing { applyMotion((1,0,1)); announceTitle() }
    }
    open override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated); panelMotion.finishAll()
        if hasAppeared && presentingViewController == nil { delivery.complete(pendingResult ?? .cancelled(.hostRemoved)) }
    }
    private func announceTitle() { if !isFinishing { UIAccessibility.post(notification: .screenChanged,argument: titleLabel) } }
    deinit { NotificationCenter.default.removeObserver(self) }
    @objc private func updateKeyboard(_ notification: Notification) {
        guard !isFinishing, let window = view.window, let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let inWindow = window.convert(frame, from: window.screen.coordinateSpace)
        let inView = view.convert(inWindow, from: window)
        let intersection = view.bounds.intersection(inView)
        let overlap = intersection.isNull ? 0 : max(0, view.bounds.maxY - intersection.minY - view.safeAreaInsets.bottom)
        panelMotion.sampleNow(); let from = availableBottom?.constant ?? 0
        let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        panelMotion.animate("keyboard",duration: duration) { [weak self] p in
            guard let self else { return }
            self.availableBottom?.constant = SXXWMotionTiming.lerp(from,-overlap,SXXWMotionCurve.easeInOut.value(p))
            UIView.performWithoutAnimation { self.view.layoutIfNeeded() }
        }
    }
    open override var keyCommands: [UIKeyCommand]? { [UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: #selector(escapeActivated))] }
    @objc private func escapeActivated() { requestClose(.escape) }
    private func restoreTriggerFocus() {
        guard let target = restoresFocusTo, target.window != nil, !target.isHidden, target.alpha > 0, target.isUserInteractionEnabled,
              (target as? UIControl)?.isEnabled != false else { return }
        if target.canBecomeFirstResponder { target.becomeFirstResponder() }
        if #available(iOS 15.0, *) { UIFocusSystem.focusSystem(for: target)?.requestFocusUpdate(to: target) }
        else { target.superview?.setNeedsFocusUpdate() }
        target.superview?.updateFocusIfNeeded()
        UIAccessibility.post(notification: .layoutChanged, argument: target)
    }
    @objc private func backdropActivated() { if dismissesOnBackdrop { requestClose(.backdrop) } }
    public func requestClose(_ reason: SXXWDismissReason) {
        guard !isFinishing else { return }
        if let onCloseRequested { onCloseRequested(reason) } else { cancel(reason) }
    }
    public func cancel(_ reason: SXXWDismissReason = .programmatic, animated: Bool = true) { finish(.cancelled(reason), animated: animated) }
    public func finish(_ result: SXXWPresentationResult<Value>, animated: Bool = true) {
        guard !isFinishing else { return }
        isFinishing = true; pendingResult = result
        guard presentingViewController != nil else { delivery.complete(result); return }
        closeAfterMotion(animated: animated) { [weak self, delivery] in
            guard let self else { delivery.complete(result); return }
            self.dismissImmediately { [weak self, delivery] in self?.restoreTriggerFocus(); delivery.complete(result) }
        }
    }
    open override func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        guard !isFinishing else { return }
        isFinishing = true; pendingResult = .cancelled(.programmatic)
        closeAfterMotion(animated: flag) { [weak self, delivery] in
            guard let self else { delivery.complete(.cancelled(.programmatic)); completion?(); return }
            self.dismissImmediately { [weak self, delivery] in self?.restoreTriggerFocus(); delivery.complete(.cancelled(.programmatic)); completion?() }
        }
    }
    private func dismissImmediately(_ completion: @escaping () -> Void) { super.dismiss(animated: false,completion: completion) }
    public func presentationControllerDidDismiss(_ presentationController: UIPresentationController) { delivery.complete(pendingResult ?? .cancelled(.gesture)) }
    public func addAction(_ title: String, variant: SXXWButtonVariant = .filled, handler: @escaping () -> Void) -> SXXWButton {
        loadViewIfNeeded()
        let button = SXXWButton(title, variant: variant, onPress: handler)
        actions.addArrangedSubview(button); return button
    }
    open override func applyTheme(_ t: SXXWResolvedTheme) {
        view.backgroundColor = .clear; backdrop.backgroundColor = t.color(.backgroundDialog)
        panel.backgroundColor = t.componentColor(.appDialogFill); panel.layer.cornerRadius = (try? t.radius(isSheet ? "sheet" : "dialog")) ?? 16
        titleLabel.font = t.font(.titleLarge); titleLabel.textColor = t.componentColor(.appDialogValue)
    }
}

@MainActor
public final class SXXWSheetController<Value>: SXXWDialogController<Value> {
    public init(title: String, content: UIView, theme: SXXWUIKitTheme? = nil, onResult: @escaping (SXXWPresentationResult<Value>) -> Void) {
        super.init(title: title, content: content, isSheet: true, theme: theme, onResult: onResult)
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
}

@MainActor
public final class SXXWChoiceSheetController<Value: Hashable>: SXXWDialogController<Value> {
    public let options: [SXXWElementOption<Value>]
    public init(title: String, options: [SXXWElementOption<Value>], selected: Value? = nil,
                cancelTitle: String, theme: SXXWUIKitTheme? = nil, onResult: @escaping (SXXWPresentationResult<Value>) -> Void) throws {
        guard Set(options.map(\.value)).count == options.count else { throw SXXWElementError.duplicateOption }
        self.options = options
        let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 8
        super.init(title: title, content: stack, isSheet: true, theme: theme, onResult: onResult)
        motionRecipe = .choiceSheet
        for option in options {
            let button = SXXWButton(option.title, variant: option.value == selected ? .tonal : .text)
            button.isEnabled = option.isEnabled
            if option.value == selected { button.accessibilityTraits.insert(.selected) }
            button.onPress = { [weak self] in self?.finish(.value(option.value)) }
            stack.addArrangedSubview(button)
        }
        _ = addAction(cancelTitle, variant: .text) { [weak self] in self?.cancel(.cancelButton) }
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("Use init") }
}

@MainActor
internal func sxxwMenuPresenterIsAvailable(_ presenter: UIViewController) -> Bool {
    var node: UIViewController? = presenter
    while let controller = node {
        if controller.presentedViewController != nil || controller.isBeingPresented || controller.isBeingDismissed { return false }
        node = controller.parent
    }
    return true
}
/// An anchored UIKit menu stays local to the supplied presenter and anchor.
@MainActor
public final class SXXWMenu<Value: Hashable> {
    public let options: [SXXWElementOption<Value>]
    public var onSelect: ((Value) -> Void)?
    public var prefersReducedMotion = false { didSet { active?.prefersReducedMotion = prefersReducedMotion } }
    private weak var active: SXXWMenuListController<Value>?
    private let theme: SXXWUIKitTheme?
    public init(options: [SXXWElementOption<Value>], theme: SXXWUIKitTheme? = nil, onSelect: ((Value) -> Void)? = nil) throws {
        guard Set(options.map(\.value)).count == options.count else { throw SXXWElementError.duplicateOption }
        self.options = options; self.theme = theme; self.onSelect = onSelect
    }
    @discardableResult public func present(from presenter: UIViewController, anchor: UIView, title: String? = nil) -> UIViewController? {
        guard options.contains(where: \.isEnabled), sxxwMenuPresenterIsAvailable(presenter),
              anchor.window != nil, presenter.view.window === anchor.window else { return nil }
        let openedCallback = onSelect
        let menu = SXXWMenuListController(options: options,title: title,anchor: anchor,theme: theme) { [weak self] value in
            if let self { self.onSelect?(value) } else { openedCallback?(value) }
        }
        menu.prefersReducedMotion = prefersReducedMotion; active = menu
        presenter.present(menu, animated: true)
        return menu
    }
}

@MainActor
private final class SXXWMenuListController<Value: Hashable>: SXXWThemeViewController, SXXWMotionPreferenceProviding {
    private let stack = UIStackView(), panel = UIView(), backdrop = UIControl()
    private let shadow = CALayer(), revealMask = CAShapeLayer()
    private let immediateTransition = SXXWImmediateTransitionDelegate()
    private let options: [SXXWElementOption<Value>]
    private let menuTitle: String?
    private weak var anchor: UIView?
    private let delivery: SXXWResultDelivery<Value>
    private var closing = false
    private var cornerRadius: CGFloat = 8
    private lazy var menuMotion = SXXWElementMotion(owner: view)
    private var menuSample: (opacity: CGFloat,width: CGFloat,height: CGFloat,rows: [CGFloat]) = (1,1,1,[])
    var prefersReducedMotion = false { didSet { if prefersReducedMotion != oldValue && isViewLoaded { menuMotion.ownerPreferenceChanged(); sxxwNotifyMotionPreference(in: view) } } }
    init(options: [SXXWElementOption<Value>],title: String?,anchor: UIView,theme: SXXWUIKitTheme?,selected: @escaping (Value) -> Void) {
        self.options = options; menuTitle = title; self.anchor = anchor; delivery = SXXWResultDelivery { if case .value(let value) = $0 { selected(value) } }
        super.init(theme: theme); themeAnchor = anchor; modalPresentationStyle = .overFullScreen; transitioningDelegate = immediateTransition
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Use init") }
    override func viewDidLoad() {
        super.viewDidLoad(); view.backgroundColor = .clear
        pin(backdrop,in: view); backdrop.addTarget(self,action: #selector(outsideTapped),for: .touchUpInside)
        view.layer.addSublayer(shadow); shadow.shadowColor = UIColor.black.cgColor; shadow.shadowOpacity = 0.18; shadow.shadowRadius = 12; shadow.shadowOffset = CGSize(width: 0,height: 4)
        view.addSubview(panel); panel.layer.cornerRadius = 8
        let scroll = UIScrollView(); scroll.contentInsetAdjustmentBehavior = .never; pin(scroll,in: panel)
        stack.axis = .vertical; stack.spacing = 4; stack.translatesAutoresizingMaskIntoConstraints = false; scroll.addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor,constant: 8),stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor,constant: -8),stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor,constant: 8),stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor,constant: -8),stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor,constant: -16)])
        if let menuTitle { let title = UILabel(); title.text = menuTitle; title.numberOfLines = 0; stack.addArrangedSubview(title) }
        for option in options {
            let button = SXXWButton(option.title,image: option.image,variant: .text,theme: theme); button.isEnabled = option.isEnabled
            button.onPress = { [weak self] in self?.close(selection: option.value) }; stack.addArrangedSubview(button)
        }
        view.accessibilityViewIsModal = true; refreshTheme()
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let safe = view.safeAreaLayoutGuide.layoutFrame.insetBy(dx: 12,dy: 8), width = min(280,max(0,safe.width))
        let measuringSize = CGSize(width: width,height: panel.bounds.height > 0 ? min(panel.bounds.height,safe.height) : min(420,safe.height))
        if panel.bounds.size != measuringSize { panel.frame.size = measuringSize }
        panel.layoutIfNeeded()
        let content = stack.systemLayoutSizeFitting(CGSize(width: max(0,width-16),height: 0),withHorizontalFittingPriority: .required,verticalFittingPriority: .fittingSizeLevel)
        let height = min(420,safe.height,max(44,content.height+16))
        let source = anchor.map { $0.convert($0.bounds,to: view) } ?? CGRect(x: safe.midX,y: safe.midY,width: 0,height: 0)
        let rtl = view.effectiveUserInterfaceLayoutDirection == .rightToLeft
        let x = min(max(safe.minX,rtl ? source.maxX-width : source.minX),safe.maxX-width)
        let below = source.maxY+4, above = source.minY-height-4
        let y = below+height <= safe.maxY ? below : above >= safe.minY ? above : max(safe.minY,min(below,safe.maxY-height))
        let frame = CGRect(x: x,y: y,width: width,height: height)
        if panel.frame != frame { panel.frame = frame }
        panel.layoutIfNeeded()
        renderValues(menuSample)
    }
    private func renderValues(_ value: (opacity: CGFloat,width: CGFloat,height: CGFloat,rows: [CGFloat])) {
        menuSample = value; panel.alpha = value.opacity
        CATransaction.begin(); CATransaction.setDisableActions(true)
        revealMask.frame = panel.bounds
        let reveal = CGRect(x: 0,y: 0,width: panel.bounds.width*value.width,height: panel.bounds.height*value.height)
        revealMask.path = UIBezierPath(roundedRect: reveal,cornerRadius: cornerRadius).cgPath
        shadow.frame = panel.frame; shadow.opacity = Float(value.opacity); shadow.shadowPath = UIBezierPath(roundedRect: reveal,cornerRadius: cornerRadius).cgPath
        CATransaction.commit()
        for (button,opacity) in zip(stack.arrangedSubviews.compactMap({ $0 as? SXXWButton }),value.rows) { button.alpha = opacity }
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated); view.layoutIfNeeded(); panel.layer.mask = revealMask
        renderValues(SXXWMenuMotionTiming.sample(entering: true,fraction: prefersReducedMotion || UIAccessibility.isReduceMotionEnabled ? 1 : 0,count: options.count))
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        menuMotion.animate("menu",duration: 0.3,frame: { [weak self] p in
            guard let self else { return }; self.renderValues(SXXWMenuMotionTiming.sample(entering: true,fraction: p,count: self.options.count))
        },completion: { [weak self] in
            guard let self, !self.closing, self.presentingViewController != nil, self.view.window != nil else { return }; self.panel.layer.mask = nil
            self.becomeFirstResponder()
            UIAccessibility.post(notification: .screenChanged,argument: self.stack.arrangedSubviews.first)
        })
    }
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated); menuMotion.finishAll()
        if !closing && (presentingViewController == nil || isBeingDismissed) { delivery.complete(.cancelled(.hostRemoved)) }
    }
    private func close(selection: Value? = nil,reason: SXXWDismissReason = .programmatic) {
        guard !closing else { return }; closing = true; panel.isUserInteractionEnabled = false
        let result = selection.map(SXXWPresentationResult.value) ?? .cancelled(reason)
        menuMotion.sampleNow(); let from = menuSample, delivery = delivery; panel.layer.mask = revealMask
        menuMotion.animate("menu",duration: 0.3,frame: { [weak self] p in
            guard let self else { return }; let exit = SXXWMenuMotionTiming.sample(entering: false,fraction: p,count: self.options.count)
            self.renderValues((from.opacity*exit.opacity,from.width*exit.width,from.height*exit.height,zip(from.rows,exit.rows).map(*)))
        },completion: { [weak self,delivery] in
            guard let self else { delivery.complete(result); return }
            if self.presentingViewController == nil { delivery.complete(result); return }
            if self.isBeingDismissed {
                // A host removed the menu during its own content exit. Let the
                // current UIKit removal transaction finish before releasing the result.
                DispatchQueue.main.async { delivery.complete(result) }; return
            }
            let trigger = self.anchor
            self.dismiss(animated: false) {
                delivery.complete(result)
                if let trigger,trigger.window != nil,!trigger.isHidden,trigger.isUserInteractionEnabled { UIAccessibility.post(notification: .layoutChanged,argument: trigger) }
            }
        })
    }
    @objc private func outsideTapped() { close(reason: .backdrop) }
    override var canBecomeFirstResponder: Bool { true }
    override var keyCommands: [UIKeyCommand]? { [UIKeyCommand(input: UIKeyCommand.inputEscape,modifierFlags: [],action: #selector(escapeMenu))] }
    @objc private func escapeMenu() { close(reason: .escape) }
    override func accessibilityPerformEscape() -> Bool { close(reason: .escape); return true }
    override func applyTheme(_ t: SXXWResolvedTheme) {
        view.backgroundColor = .clear; panel.backgroundColor = t.componentColor(.menuFill)
        cornerRadius = (try? t.radius("r8")) ?? 8; panel.layer.cornerRadius = cornerRadius
        for child in stack.arrangedSubviews {
            if let label = child as? UILabel { label.font = t.font(.titleSmall); label.textColor = t.color(.contentPrimary) }
            (child as? SXXWButton)?.setTheme(theme)
        }
    }
}

#endif

#if canImport(UIKit)
/// UIKit still owns containment and dismissal; the content clock owns visible motion.
@MainActor
private final class SXXWImmediateTransitionDelegate: NSObject, UIViewControllerTransitioningDelegate {
    func animationController(forPresented presented: UIViewController,presenting: UIViewController,source: UIViewController) -> UIViewControllerAnimatedTransitioning? { SXXWImmediateTransition(presenting: true) }
    func animationController(forDismissed dismissed: UIViewController) -> UIViewControllerAnimatedTransitioning? { SXXWImmediateTransition(presenting: false) }
}
@MainActor
private final class SXXWImmediateTransition: NSObject, UIViewControllerAnimatedTransitioning {
    let presenting: Bool
    init(presenting: Bool) { self.presenting = presenting }
    func transitionDuration(using transitionContext: UIViewControllerContextTransitioning?) -> TimeInterval { 0 }
    func animateTransition(using context: UIViewControllerContextTransitioning) {
        if presenting, let controller = context.viewController(forKey: .to) { let view = context.view(forKey: .to) ?? controller.view!; view.frame = context.finalFrame(for: controller); context.containerView.addSubview(view) }
        if !presenting { context.view(forKey: .from)?.removeFromSuperview() }
        context.completeTransition(!context.transitionWasCancelled)
    }
}
#endif
