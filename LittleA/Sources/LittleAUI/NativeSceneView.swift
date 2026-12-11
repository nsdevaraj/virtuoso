import UIKit
import LittleA

final class NativeSceneView: UIView {
    private struct TouchContact {
        let touch: UITouch
        let id: Int32
    }

    weak var engine: LittleAEngine?
    var sceneSize = CGSize(width: 1, height: 1)
    var onInteraction: (() -> Void)?
    var onError: ((Error) -> Void)?
    var inputEnabled = false
    private var activeTouch: UITouch?
    private var contacts: [ObjectIdentifier: TouchContact] = [:]
    private var nextTouchID: Int32 = 0
    private var semanticSnapshot: [LittleASemanticNode] = []
    private var semanticBounds = CGRect.zero
    private var semanticElements: [UInt32: SceneAccessibilityElement] = [:]
    private let textInput = NativeTextInput()
    private var semanticTextHandle: UInt32?

    var viewport: PlayerViewport { PlayerViewport(sceneSize: sceneSize, bounds: bounds) }
    var isEditingText: Bool { textInput.isFirstResponder }

    func prepareInput() throws -> Bool {
        guard textInput.handle != nil, let engine, try engine.textInputState() == nil else { return false }
        try engine.focusText(id: nil)
        textInput.dismiss()
        return true
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.contentsGravity = .resize
        backgroundColor = .clear
        isAccessibilityElement = false
        isMultipleTouchEnabled = true
        addSubview(textInput)
        textInput.onInteraction = { [weak self] in self?.onInteraction?() }
        textInput.onError = { [weak self] error in self?.report(error) }
    }

    required init?(coder: NSCoder) { fatalError("Use init(frame:)") }

    func present(_ rgba: Data, width: UInt32, height: UInt32) throws {
        guard rgba.count == Int(width) * Int(height) * 4,
              let provider = CGDataProvider(data: rgba as CFData),
              let image = CGImage(width: Int(width), height: Int(height), bitsPerComponent: 8,
                                  bitsPerPixel: 32, bytesPerRow: Int(width) * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: littleAFrameBitmapInfo,
                                  provider: provider, decode: nil, shouldInterpolate: true,
                                  intent: .defaultIntent) else {
            throw LittleAError.apiFailure("Cannot create native scene image")
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.contents = image
        CATransaction.commit()
        try refreshAccessibility()
    }

    func clear() {
        releaseInput()
        engine = nil
        layer.contents = nil
        semanticSnapshot = []
        semanticBounds = .zero
        semanticElements = [:]
        semanticTextHandle = nil
        accessibilityElements = nil
    }

    func releaseInput() {
        engine?.pointerCancel()
        activeTouch = nil
        for contact in contacts.values {
            _ = engine?.touch(id: contact.id, x: 0, y: 0, pressed: false)
        }
        contacts.removeAll()
        do {
            try textInput.cancelComposition()
            try engine?.focusText(id: nil)
        } catch { report(error) }
        textInput.dismiss()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard inputEnabled else { return }
        for touch in touches where viewport.contentRect.contains(touch.location(in: self)) {
            updateContact(touch, pressed: true)
        }
        guard let touch = touches.first(where: { contacts[ObjectIdentifier($0)] != nil }) else { return }
        if let active = activeTouch {
            // A genuinely live second finger is ignored, so the first keeps
            // the pointer. A tracked touch UIKit already finished — or handed
            // back recycled as this very sequence — is dropped instead of
            // rejecting the new one, since holding it would wedge every later
            // touch (the scene would stop responding entirely).
            guard active.phase == .ended || active.phase == .cancelled || active === touch else {
                onInteraction?()
                return
            }
            engine?.pointerCancel()
            releaseContact(active)
            activeTouch = nil
        }
        activeTouch = touch
        activate(viewport.scenePoint(touch.location(in: self)), release: false)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        var hasContact = false
        for touch in touches where contacts[ObjectIdentifier(touch)] != nil {
            updateContact(touch, pressed: true)
            hasContact = true
        }
        if let touch = trackedTouch(in: touches) {
            let point = viewport.scenePoint(touch.location(in: self))
            _ = engine?.pointerDrag(x: Float(point.x), y: Float(point.y))
        }
        if hasContact { onInteraction?() }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        var primary: UITouch?
        var hasContact = false
        for touch in touches {
            if contacts[ObjectIdentifier(touch)] != nil {
                releaseContact(touch)
                hasContact = true
            }
            if activeTouch === touch { primary = touch }
        }
        if let touch = primary {
            let point = viewport.scenePoint(touch.location(in: self))
            _ = engine?.pointerDrag(x: Float(point.x), y: Float(point.y))
            engine?.pointerUp()
            activeTouch = nil
        }
        if hasContact || primary != nil { onInteraction?() }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        var cancelledPrimary = false
        var hasContact = false
        for touch in touches {
            if contacts[ObjectIdentifier(touch)] != nil {
                releaseContact(touch)
                hasContact = true
            }
            if activeTouch === touch { cancelledPrimary = true }
        }
        if cancelledPrimary {
            engine?.pointerCancel()
            activeTouch = nil
            do {
                try textInput.cancelComposition()
                try engine?.focusText(id: nil)
            } catch { report(error) }
            textInput.dismiss()
        }
        if hasContact { onInteraction?() }
    }

    /// The tracked touch when this event carries it, releasing a tracked
    /// touch that UIKit has already finished elsewhere. A sequence whose end
    /// never reached this view would otherwise keep `activeTouch` set — and a
    /// held pointer leaves the scene's own input latched down as well.
    private func trackedTouch(in touches: Set<UITouch>) -> UITouch? {
        guard let touch = activeTouch else { return nil }
        if touches.contains(touch) { return touch }
        if touch.phase == .ended || touch.phase == .cancelled {
            engine?.pointerCancel()
            releaseContact(touch)
            activeTouch = nil
        }
        return nil
    }

    private func updateContact(_ touch: UITouch, pressed: Bool) {
        let key = ObjectIdentifier(touch)
        let contact: TouchContact
        if let existing = contacts[key] {
            contact = existing
        } else {
            guard pressed, contacts.count < 32 else { return }
            let id = nextTouchID
            nextTouchID = nextTouchID == Int32.max ? 0 : nextTouchID + 1
            contact = TouchContact(touch: touch, id: id)
            contacts[key] = contact
        }
        let point = viewport.scenePoint(touch.location(in: self))
        _ = engine?.touch(id: contact.id, x: Float(point.x), y: Float(point.y), pressed: pressed)
        if !pressed { contacts.removeValue(forKey: key) }
    }

    private func releaseContact(_ touch: UITouch) {
        updateContact(touch, pressed: false)
    }

    func activate(_ point: CGPoint, release: Bool = true) {
        guard inputEnabled, let engine else { return }
        textInput.commitDisplayedText()
        engine.pointerDown(x: Float(point.x), y: Float(point.y))
        if release { engine.pointerUp() }
        onInteraction?()
    }

    override func accessibilityPerformEscape() -> Bool {
        if isEditingText {
            releaseInput()
            onInteraction?()
            return true
        }
        return dismissTopmostDialog()
    }

    /// VoiceOver's two-finger double-tap means "get me out of here", and on a
    /// LittleA scene the thing that can be exited is an open dialog. The engine
    /// returns the focus the dialog took when it opened, so nothing here has to
    /// remember what came before it.
    private func dismissTopmostDialog() -> Bool {
        guard inputEnabled, let engine else { return false }
        guard let dialog = try? engine.semanticNodes().first(where: { $0.role == .dialog }) else {
            return false
        }
        return perform(.dismiss, handle: dialog.handle, engine: engine)
    }

    fileprivate func perform(_ action: LittleASemanticAction, handle: UInt32,
                             engine: LittleAEngine) -> Bool {
        guard inputEnabled, self.engine === engine else { return false }
        do {
            guard try engine.semanticNodes().contains(where: { $0.handle == handle }) else { return false }
            textInput.commitDisplayedText()
            try engine.semanticAction(handle: handle, action: action)
            onInteraction?()
            return true
        } catch {
            report(error)
            return false
        }
    }

    private func report(_ error: Error) {
        if let onError { onError(error) } else { NSLog("[LittleA] %@", error.localizedDescription) }
    }

    func refreshAccessibility() throws {
        guard let engine else { return }
        let nodes = try engine.semanticNodes()
        if inputEnabled, let state = try engine.textInputState() {
            try textInput.synchronize(state, engine: engine, viewport: viewport,
                                      label: nodes.first(where: { $0.handle == state.handle })?.label)
        } else {
            textInput.dismiss()
        }
        guard nodes != semanticSnapshot || bounds != semanticBounds
                || semanticTextHandle != textInput.handle else { return }
        semanticSnapshot = nodes
        semanticBounds = bounds
        semanticTextHandle = textInput.handle
        var current: [UInt32: SceneAccessibilityElement] = [:]
        accessibilityElements = nodes.map { node -> NSObject in
            if node.handle == textInput.handle { return textInput }
            let element = semanticElements[node.handle] ?? SceneAccessibilityElement(accessibilityContainer: self)
            current[node.handle] = element
            element.scene = self
            element.engine = engine
            element.handle = node.handle
            element.role = node.role
            element.accessibilityLabel = node.label
            element.accessibilityValue = node.text
            element.accessibilityFrameInContainerSpace = viewport.viewRect(node.bounds)
            element.accessibilityTraits = []
            element.scrollsVertically = false
            element.scrollsHorizontally = false
            switch node.role {
            case .button, .checkbox, .radio, .comboBox:
                element.accessibilityTraits = .button
            case .text: element.accessibilityTraits = .staticText
            case .image: element.accessibilityTraits = .image
            default: break
            }
            switch node.state {
            case .toggle(let checked):
                if checked { element.accessibilityTraits.insert(.selected) }
            case .range(let value, let min, let max):
                element.accessibilityValue = String(value)
                if min < max { element.accessibilityTraits.insert(.adjustable) }
            case .choice(let selected, let count, _):
                // Name the selected option ahead of its position; the index
                // alone is all a reader had before captions crossed the ABI.
                let position = "\(selected + 1) / \(count)"
                let caption = node.choiceLabels.indices.contains(selected) ? node.choiceLabels[selected] : ""
                element.accessibilityValue = selected < 0
                    ? NSLocalizedString("No selection", comment: "Unselected LittleA choice control")
                    : caption.isEmpty ? position : "\(caption), \(position)"
                if count > 0 { element.accessibilityTraits.insert(.adjustable) }
            case .scroll(let vertical, let horizontal):
                element.scrollsVertically = vertical
                element.scrollsHorizontally = horizontal
            default: break
            }
            // `Close` in the VoiceOver rotor, offered only where the engine will
            // answer a dismissal. An action that reports success over a dialog
            // still on screen leaves the reader inside a modal they were told
            // they had left.
            element.accessibilityCustomActions = node.role == .dialog
                ? [UIAccessibilityCustomAction(
                    name: NSLocalizedString("Close", comment: "Dismiss a LittleA dialog"),
                    actionHandler: { [weak self, weak engine] _ in
                        guard let self, let engine else { return false }
                        return self.perform(.dismiss, handle: node.handle, engine: engine)
                    })]
                : nil
            return element
        }
        semanticElements = current
    }
}

private final class SceneAccessibilityElement: UIAccessibilityElement {
    weak var scene: NativeSceneView?
    weak var engine: LittleAEngine?
    var handle: UInt32 = 0
    var role: LittleASemanticRole = .group
    /// The axes a scroll area announced. VoiceOver offers every three-finger
    /// swipe to every element, so the pane has to know which ones it can honour
    /// before the gesture arrives: answering `true` and then refusing moves the
    /// reader's place in the content without moving the content.
    var scrollsVertically = false
    var scrollsHorizontally = false

    override func accessibilityActivate() -> Bool {
        switch role {
        case .button, .checkbox, .radio, .comboBox, .textField:
            return perform(.activate)
        case .slider, .stepper, .listBox, .tabList:
            return perform(.focus)
        default:
            return false
        }
    }

    override func accessibilityIncrement() {
        if accessibilityTraits.contains(.adjustable) { _ = perform(.increment) }
    }

    override func accessibilityDecrement() {
        if accessibilityTraits.contains(.adjustable) { _ = perform(.decrement) }
    }

    /// The three-finger swipe. A pane that cannot go this way answers `false`,
    /// which lets UIKit pass the swipe up rather than announce a scroll that
    /// did not happen.
    override func accessibilityScroll(_ direction: UIAccessibilityScrollDirection) -> Bool {
        guard let action = Self.scrollAction(direction, vertical: scrollsVertically,
                                             horizontal: scrollsHorizontally) else { return false }
        guard perform(action) else { return false }
        UIAccessibility.post(notification: .pageScrolled, argument: self)
        return true
    }

    static func scrollAction(_ direction: UIAccessibilityScrollDirection, vertical: Bool,
                             horizontal: Bool) -> LittleASemanticAction? {
        // UIKit names the swipe; whether the pane can go that way is the
        // announcement's business, so the rule lives with the ABI it feeds.
        let movement: LittleAScrollDirection?
        switch direction {
        case .up: movement = .up
        case .down: movement = .down
        case .left: movement = .left
        case .right: movement = .right
        case .next: movement = .readingOrder(forward: true, vertical: vertical, horizontal: horizontal)
        case .previous: movement = .readingOrder(forward: false, vertical: vertical, horizontal: horizontal)
        default: movement = nil
        }
        guard let movement, movement.isScrollable(vertical: vertical, horizontal: horizontal) else {
            return nil
        }
        return .scroll(movement, 0)
    }

    private func perform(_ action: LittleASemanticAction) -> Bool {
        guard let scene, let engine else { return false }
        return scene.perform(action, handle: handle, engine: engine)
    }
}