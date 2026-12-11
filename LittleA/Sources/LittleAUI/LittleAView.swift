import UIKit
import AVFoundation
import LittleA

@MainActor
public final class LittleAView: UIView {
    public private(set) var engine: LittleAEngine?
    public private(set) var isPlaying = false
    public private(set) var lastError: Error?
    public var onError: ((Error) -> Void)?
    public var onEvents: (([LittleADrainedEvent]) -> Void)?
    public var onPlaybackChanged: ((Bool) -> Void)?
    /// Called when the trait collection reports that the surface turned. A
    /// rotation names the orientation the surface is in, so a host can lay
    /// out for it instead of reading an anonymous viewport resize.
    public var onRotation: ((HostRotation) -> Void)?
    public var resizesToViewBounds = false
    /// The orientation the view's surface is in. `unknown` until the host
    /// reports one.
    public private(set) var interfaceOrientation: HostInterfaceOrientation = .unknown
    /// The last rotation the view saw through its trait collection.
    public private(set) var lastRotation: HostRotation?
    /// The fixed rate this view steps the loaded scene at: the rate `load`
    /// was given, or the scene's authored rate when it was given none. `nil`
    /// until a scene is loaded.
    public var framesPerSecond: Double? { engine == nil ? nil : clock.fps }

    private let canvas = NativeSceneView(frame: .zero)
    private var media: NativeMedia?
    private var clock = PlayerClock(fps: 60)
    private var displayLink: CADisplayLink?
    private var heldKeys = Set<String>()
    private var refreshing = false
    private var frameRefreshTask: Task<Void, Never>?
    private var frameBuffer = Data()
    private var disposed = false
    /// What the view last read about its surface, so a trait-collection change
    /// can be read as a turn of the device rather than a layout pass.
    private var traitFacts = HostTraitFacts(horizontalSizeClass: .unspecified,
                                            verticalSizeClass: .unspecified,
                                            orientation: .unknown)
    /// What the host's lifecycle signals interrupted, so a foregrounding
    /// resumes the running scene and not one the user paused on purpose.
    private var lifecycle = HostLifecycleState()
    /// Counts the loads this view has been asked for. Preparing a scene
    /// suspends, so a later load can start meanwhile; the one whose number is
    /// still the latest when it is ready is the only one that installs.
    private var loadGeneration: UInt64 = 0
    /// Where a test parks a load: after its scene is prepared and before it
    /// is installed, so two loads can be ordered against each other.
    var beforeInstall: (() async -> Void)?
    private lazy var displayTarget = DisplayTarget(view: self)

    public override var canBecomeFirstResponder: Bool { engine != nil && !disposed }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        backgroundColor = .clear
        isAccessibilityElement = false
        canvas.frame = bounds
        canvas.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(canvas)
        canvas.onInteraction = { [weak self] in self?.refreshReportingErrors() }
        canvas.onError = { [weak self] error in self?.report(error) }
        NotificationCenter.default.addObserver(self, selector: #selector(interrupted),
            name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(interrupted),
            name: AVAudioSession.interruptionNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(reducedMotionChanged),
            name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
        // The scene and application lifecycle, beside the older
        // `willResignActive` that a host sending only that one still uses.
        NotificationCenter.default.addObserver(self, selector: #selector(interrupted),
            name: UIScene.willDeactivateNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(backgrounded),
            name: UIScene.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(backgrounded),
            name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(foregrounded),
            name: UIScene.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(foregrounded),
            name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(activated),
            name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(activated),
            name: UIScene.didActivateNotification, object: nil)
    }

    deinit {
        displayLink?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }

    /// Load a `.lab`. Pass `framesPerSecond` for a packaged game whose build
    /// record declares the rate; omit it and the loaded scene's authored rate
    /// drives playback, so an imported bundle is not assumed to be 60 fps.
    ///
    /// The newest load wins: one that another load has replaced before it
    /// could install throws `CancellationError` and changes nothing.
    public func load(bundleData: Data, framesPerSecond: Double? = nil,
                     scene: String? = nil, globalScope: LittleAGlobalDataScope? = nil) async throws {
        guard !disposed else { throw LittleAError.apiFailure("The view is disposed") }
        guard !bundleData.isEmpty, bundleData.count <= 64 * 1024 * 1024 else {
            throw LittleAError.apiFailure("Expected a LAB up to 64 MiB")
        }
        loadGeneration &+= 1
        let generation = loadGeneration
        let loaded: LittleAEngine
        switch (scene, globalScope) {
        case let (name?, scope?): loaded = try LittleAEngine(bundleData: bundleData, scene: name, globalScope: scope)
        case let (name?, nil): loaded = try LittleAEngine(bundleData: bundleData, scene: name)
        case let (nil, scope?): loaded = try LittleAEngine(bundleData: bundleData, globalScope: scope)
        case (nil, nil): loaded = try LittleAEngine(bundleData: bundleData)
        }
        guard let framesPerSecond = playbackFramesPerSecond(
            override: framesPerSecond, authored: Double(loaded.framesPerSecond)) else {
            throw LittleAError.apiFailure("Expected a frame rate from 1 to 240")
        }
        if resizesToViewBounds { try resizeEngineToViewBounds(loaded) }
        guard loaded.width > 0, loaded.height > 0 else {
            throw LittleAError.apiFailure("The scene has no renderable stage")
        }
        if let message = try loaded.scriptError() { throw LittleAError.apiFailure(message) }
        loaded.pause()
        _ = loaded.setReducedMotion(UIAccessibility.isReduceMotionEnabled)
        let preparedMedia = try NativeMedia(engine: loaded, fps: framesPerSecond)
        try preparedMedia.update(frame: loaded.playhead)
        let preparedFrame = try await makeFrame(engine: loaded, media: preparedMedia)
        await beforeInstall?()
        // Checked before the view is touched: a replaced load used to pause
        // the scene that replaced it, and install over it if it woke first.
        guard generation == loadGeneration else {
            preparedMedia.dispose()
            throw CancellationError()
        }
        // Stopping playback tells the host, whose callback may dispose the
        // view, so that is asked only afterwards.
        pause()
        guard !disposed else {
            preparedMedia.dispose()
            throw LittleAError.apiFailure("The view was disposed during load")
        }
        canvas.clear()
        media?.dispose()
        engine = loaded
        media = preparedMedia
        clock = PlayerClock(fps: framesPerSecond)
        lastError = nil
        canvas.engine = loaded
        canvas.sceneSize = CGSize(width: Int(loaded.width), height: Int(loaded.height))
        canvas.inputEnabled = window != nil
        if let frame = preparedFrame {
            try canvas.present(frame.bytes, width: frame.width, height: frame.height)
        }
    }

    public func play() throws {
        guard !disposed, let engine else { throw LittleAError.apiFailure("No scene is loaded") }
        guard !isPlaying else { return }
        guard lastError == nil else { throw LittleAError.apiFailure("Reload the scene after a playback failure") }
        try media?.resume()
        engine.play()
        isPlaying = true
        canvas.inputEnabled = window != nil
        clock.reset()
        let link = CADisplayLink(target: displayTarget, selector: #selector(DisplayTarget.step(_:)))
        link.add(to: .main, forMode: .common)
        displayLink = link
        onPlaybackChanged?(true)
    }

    /// Stops the scene. A host that stops it on purpose also ends the
    /// interruption the lifecycle signals opened, so a later foreground does
    /// not start a scene the host has said should not run.
    public func pause() {
        lifecycle.forgetInterruption()
        pauseScene()
    }

    /// Stops the scene without ending the lifecycle's interruption, so the
    /// foreground that follows the interruption restores it.
    private func pauseScene() {
        displayLink?.invalidate()
        displayLink = nil
        cancelInput()
        engine?.pause()
        media?.pause()
        clock.reset()
        let changed = isPlaying
        isPlaying = false
        if changed { onPlaybackChanged?(false) }
    }

    public func cancelInput() {
        for key in heldKeys { engine?.keyUp(key) }
        heldKeys.removeAll()
        canvas.releaseInput()
        resignFirstResponder()
        refreshReportingErrors()
    }

    public func seek(frame: Float) async throws {
        guard !disposed, let engine, frame.isFinite, frame >= 0 else {
            throw LittleAError.apiFailure("Expected a loaded scene and a nonnegative finite frame")
        }
        engine.seek(frame: frame)
        clock.reset()
        try await refresh()
    }

    public func refresh() async throws {
        guard !disposed, let engine, let media else { throw LittleAError.apiFailure("No scene is loaded") }
        if refreshing {
            await frameRefreshTask?.value
            guard !disposed, self.engine === engine, self.media === media else {
                throw LittleAError.apiFailure("The scene changed during refresh")
            }
        }
        guard !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        let events = try refreshScene(engine, media: media)
        if let frame = try await makeFrame(engine: engine, media: media) {
            guard !disposed, self.engine === engine, self.media === media else { return }
            try canvas.present(frame.bytes, width: frame.width, height: frame.height)
        }
        if !events.isEmpty { onEvents?(events) }
    }

    public func dispose() {
        guard !disposed else { return }
        disposed = true
        pause()
        canvas.inputEnabled = false
        canvas.clear()
        media?.dispose()
        media = nil
        engine = nil
        NotificationCenter.default.removeObserver(self)
        onEvents = nil
        onPlaybackChanged = nil
        onRotation = nil
        onError = nil
    }

    public func keyDown(_ key: String) {
        guard !disposed, canvas.inputEnabled, heldKeys.insert(key).inserted else { return }
        engine?.keyDown(key)
        refreshReportingErrors()
    }

    public func keyUp(_ key: String) {
        guard heldKeys.remove(key) != nil else { return }
        engine?.keyUp(key)
        refreshReportingErrors()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        canvas.frame = bounds
        do {
            if resizesToViewBounds, let engine { try resizeEngineToViewBounds(engine) }
            refreshReportingErrors()
        } catch {
            report(error)
        }
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { pause() }
        canvas.inputEnabled = window != nil && engine != nil && lastError == nil && !disposed
    }

    @objc private func interrupted() {
        applyLifecycle(.willResignActive)
    }

    @objc private func backgrounded() {
        applyLifecycle(.didEnterBackground)
    }

    @objc private func foregrounded() {
        applyLifecycle(.willEnterForeground)
    }

    @objc private func activated() {
        applyLifecycle(.didBecomeActive)
    }

    @objc private func reducedMotionChanged() {
        _ = engine?.setReducedMotion(UIAccessibility.isReduceMotionEnabled)
        refreshReportingErrors()
    }

    /// UIKit calls this when the trait collection changes, which is what a
    /// rotation does: the surface turns, the size classes follow, and the
    /// host is told which orientation it is in instead of only that its
    /// bounds moved.
    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        applyTraitFacts(surfaceFacts())
    }

    /// Reports the host's surface facts to the view. A host that manages its
    /// own trait environment — a windowless host, an offscreen renderer —
    /// calls this with the facts it knows; UIKit's own
    /// `traitCollectionDidChange` reads them from the trait collection and
    /// the window scene.
    public func applyTraitFacts(_ facts: HostTraitFacts) {
        let change = hostTraitChange(previous: traitFacts, current: facts)
        let previousOrientation = interfaceOrientation
        traitFacts = facts
        var rotation: HostRotation?
        switch change {
        case .none:
            let orientation = hostOrientation(for: facts)
            if orientation != .unknown { interfaceOrientation = orientation }
        case .rotation(let turned):
            interfaceOrientation = turned.to
            lastRotation = turned
            rotation = turned
        }
        // The engine's stage follows the surface whenever the orientation the
        // surface is in changes, and not only when the view recognised a turn:
        // a view that learns its orientation for the first time must show the
        // scene in the orientation it is in too.
        if interfaceOrientation != previousOrientation { resizeEngineToOrientation() }
        if let rotation { onRotation?(rotation) }
    }

    /// What the view reads about its surface: the size classes the trait
    /// collection reports and the orientation the window scene reports.
    private func surfaceFacts() -> HostTraitFacts {
        HostTraitFacts(horizontalSizeClass: HostSizeClass(traitCollection.horizontalSizeClass),
                       verticalSizeClass: HostSizeClass(traitCollection.verticalSizeClass),
                       orientation: windowSceneOrientation())
    }

    /// The orientation the host's window scene reports. A view outside a
    /// window scene has none, and the size classes answer for it.
    private func windowSceneOrientation() -> HostInterfaceOrientation {
        guard let orientation = window?.windowScene?.interfaceOrientation else { return .unknown }
        return HostInterfaceOrientation(orientation)
    }

    /// The engine's stage follows the orientation the surface is in for a host
    /// that asked for the stage to follow the view's bounds. The rotation
    /// itself resizes it, so the scene is in the new orientation before the
    /// next layout pass.
    private func resizeEngineToOrientation() {
        guard resizesToViewBounds, let engine else { return }
        do { try resizeEngineToViewBounds(engine) } catch { report(error) }
    }

    /// What a lifecycle signal does to the scene. The scene stops when the
    /// host takes it away and comes back when the host gives it back: only a
    /// scene that was running when the host interrupted it is resumed.
    private func applyLifecycle(_ signal: HostLifecycleSignal) {
        switch lifecycle.effect(of: signal, playing: isPlaying) {
        case .none:
            return
        case .pause:
            pauseScene()
            canvas.inputEnabled = false
        case .resume:
            resumeAfterInterruption()
        }
    }

    /// Starts the scene again after the host took it away. A scene the user
    /// paused on purpose, or one that failed, stays put.
    private func resumeAfterInterruption() {
        guard !disposed, lastError == nil, engine != nil else { return }
        do { try play() } catch { report(error) }
    }

    fileprivate func step(_ link: CADisplayLink) {
        guard isPlaying, let engine else { return }
        engine.frame(elapsed: clock.elapsed(at: link.timestamp), framesPerSecond: clock.fps)
        refreshReportingErrors()
    }

    private func refreshReportingErrors() {
        guard !disposed, lastError == nil, let engine, let media else { return }
        do {
            let events = try refreshScene(engine, media: media)
            if !events.isEmpty { onEvents?(events) }
        } catch {
            report(error)
            return
        }
        guard !refreshing else { return }
        refreshing = true
        let task = Task { @MainActor [weak self, weak engine] in
            defer {
                self?.refreshing = false
                self?.frameRefreshTask = nil
            }
            guard let self, let engine, let media = self.media,
                  !self.disposed, self.engine === engine, self.lastError == nil else { return }
            do {
                if let frame = try await self.makeFrame(engine: engine, media: media),
                   !self.disposed, self.engine === engine, self.media === media {
                    try self.canvas.present(frame.bytes, width: frame.width, height: frame.height)
                }
            } catch {
                self.report(error)
            }
        }
        frameRefreshTask = task
    }

    private func refreshScene(_ engine: LittleAEngine, media: NativeMedia) throws -> [LittleADrainedEvent] {
        // Pausing suspends time, not input: a paused scene still resolves what
        // an input or a write changed. The engine knows whether anything is
        // waiting, so this asks on every paused redraw.
        if !isPlaying { engine.settle() }
        _ = engine.refreshDataBindings()
        if try canvas.prepareInput() { _ = engine.refreshDataBindings() }
        if let message = try engine.scriptError() { throw LittleAError.apiFailure(message) }
        try media.update(frame: engine.playhead)
        try canvas.refreshAccessibility()
        guard onEvents != nil else { return [] }
        return try engine.drainEvents()
    }

    private func report(_ error: Error) {
        guard !disposed, lastError == nil else { return }
        // ARCH35: store the error in the lifecycle controller so it can be
        // queried. The controller transitions to Failed state.
        if let engine {
            try? engine.fail(error.localizedDescription)
        }
        lastError = error
        pause()
        canvas.inputEnabled = false
        if let onError { onError(error) } else { NSLog("[LittleA] %@", error.localizedDescription) }
    }

    private func makeFrame(engine: LittleAEngine, media: NativeMedia) async throws
        -> (bytes: Data, width: UInt32, height: UInt32)? {
        guard let dimensions = renderDimensions() else { return nil }
        let (width, height) = dimensions
        // A display-link step on a static scene changes nothing, so the layer
        // keeps showing the frame it already has.
        guard engine.needsRender(width: width, height: height, fit: .contain) else {
            return nil
        }
        try await media.prepareVideoFrames(width: width, height: height)
        guard engine.renderRGBA(into: &frameBuffer, width: width, height: height, fit: .contain) else {
            throw LittleAError.apiFailure("Native rendering failed")
        }
        return (frameBuffer, width, height)
    }

    private func resizeEngineToViewBounds(_ engine: LittleAEngine) throws {
        let width = bounds.width
        let height = bounds.height
        guard width > 0, height > 0, width.isFinite, height.isFinite else { return }
        let stageWidth = UInt32(max(1, floor(width)))
        let stageHeight = UInt32(max(1, floor(height)))
        if engine.width != stageWidth || engine.height != stageHeight {
            try engine.resize(width: stageWidth, height: stageHeight)
        }
        canvas.sceneSize = CGSize(width: Int(engine.width), height: Int(engine.height))
    }

    private func renderDimensions() -> (width: UInt32, height: UInt32)? {
        let width = bounds.width * contentScaleFactor
        let height = bounds.height * contentScaleFactor
        guard width > 0, height > 0, width.isFinite, height.isFinite else { return nil }
        let scale = min(1, min(4096 / max(width, height), sqrt(4_000_000 / width / height)))
        return (UInt32(max(1, floor(width * scale))), UInt32(max(1, floor(height * scale))))
    }

    private func keyName(_ press: UIPress) -> String? {
        guard let key = press.key else { return nil }
        switch key.keyCode {
        case .keyboardLeftArrow: return "ArrowLeft"
        case .keyboardRightArrow: return "ArrowRight"
        case .keyboardUpArrow: return "ArrowUp"
        case .keyboardDownArrow: return "ArrowDown"
        case .keyboardSpacebar: return "Space"
        case .keyboardEscape: return "Escape"
        default: return key.charactersIgnoringModifiers
        }
    }

    public override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if canvas.isEditingText { super.pressesBegan(presses, with: event); return }
        for press in presses { if let key = keyName(press) { keyDown(key) } }
    }

    public override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses { if let key = keyName(press) { keyUp(key) } }
        super.pressesEnded(presses, with: event)
    }

    public override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses { if let key = keyName(press) { keyUp(key) } }
        super.pressesCancelled(presses, with: event)
    }
}

@MainActor
private final class DisplayTarget: NSObject {
    weak var view: LittleAView?

    init(view: LittleAView) { self.view = view }

    @objc func step(_ link: CADisplayLink) { view?.step(link) }
}