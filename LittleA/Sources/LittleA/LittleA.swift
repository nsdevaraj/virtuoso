import Foundation

#if canImport(CoreGraphics)
import CoreGraphics
#endif

import LittleAFFI

public enum LittleAError: Error, Equatable {
    case loadFailed
    case sceneLoadFailed(String)
    case loadDiagnostic(String)
    case globalScopeDiagnostic(String)
    case apiFailure(String)
    case invalidUTF8(String)
    case shortRead(api: String, expected: Int, actual: Int)
    case handleRefused(String)
}

extension LittleAError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .loadFailed:
            return "LittleA could not load the bundle."
        case .sceneLoadFailed(let scene):
            return "LittleA could not load scene '\(scene)'."
        case .loadDiagnostic(let message), .globalScopeDiagnostic(let message):
            return message
        case .apiFailure(let api):
            return "\(api) failed."
        case .invalidUTF8(let api):
            return "\(api) returned invalid UTF-8."
        case .shortRead(let api, let expected, let actual):
            return "\(api) returned \(actual) bytes; expected \(expected)."
        case .handleRefused(let message):
            return message
        }
    }
}

public enum LittleAFit: String, CaseIterable, Sendable {
    case contain
    case cover
    case fill
    case fitWidth = "fit-width"
    case fitHeight = "fit-height"
    case none
    case scaleDown = "scale-down"
}

#if canImport(CoreGraphics)
/// How to read a `littlea_render_rgba` buffer as a `CGImage` — the alpha
/// reading that function's own contract states, spelled nowhere else.
/// `ios/test/native.test.mjs` fails any Swift file that presents a frame
/// another way; `NativeSceneView` and the scene browser used to disagree
/// (S13-06).
public let littleAFrameBitmapInfo = CGBitmapInfo(rawValue:
    CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue)
#endif

public enum LittleAAssetKind: Int32, Sendable {
    case unknown = -1
    case image = 0
    case video = 1
    case audio = 2
    case font = 3
    case lut = 4
    case pose = 5

    public init(ffiValue: Int32) {
        self = Self(rawValue: ffiValue) ?? .unknown
    }
}

public enum LittleADataKind: Int32, Sendable {
    /// A kind this build does not know. Enumerating one must not fail the
    /// whole list: a host built against an older SDK still has to reach the
    /// paths it does understand (CQ82).
    case unknown = -1
    case number = 0
    case text = 1
    case boolean = 2
    case color = 3
    case enumeration = 4
    case image = 5
    case trigger = 6

    public init(ffiValue: Int32) {
        self = Self(rawValue: ffiValue) ?? .unknown
    }
}

public enum LittleAAudioEventKind: Int32, Sendable {
    case sfx = 0
    case bgm = 1
}

public enum LittleASemanticRole: Int32, Sendable {
    case text = 0
    case button = 1
    case checkbox = 2
    case radio = 3
    case slider = 4
    case stepper = 5
    case textField = 6
    case listBox = 7
    case comboBox = 8
    case tabList = 9
    case image = 10
    case group = 11
    case dialog = 12
    case scrollArea = 13
}

/// The axis a scroll gesture moves along. The C ABI carries it in the action
/// code, not the operand, because the operand is the distance.
public enum LittleAScrollDirection: Sendable {
    case up, down, left, right

    /// The axis a host's "next"/"previous" swipe takes. Reading order is
    /// vertical when the pane can go that way and horizontal otherwise, so a
    /// pane that scrolls one way pages along the axis it has rather than
    /// answering a swipe it is going to refuse. `nil` means the announced axes
    /// offer nothing to page along, and the gesture should not be offered.
    public static func readingOrder(forward: Bool, vertical: Bool, horizontal: Bool) -> LittleAScrollDirection? {
        if vertical { return forward ? .down : .up }
        if horizontal { return forward ? .right : .left }
        return nil
    }

    /// Whether a pane that announced these axes can go this way. A host that
    /// offers a swipe the engine will refuse moves the reader's place in the
    /// content without moving the content.
    public func isScrollable(vertical: Bool, horizontal: Bool) -> Bool {
        switch self {
        case .up, .down: return vertical
        case .left, .right: return horizontal
        }
    }
}

public enum LittleASemanticState: Sendable, Equatable {
    case none
    case toggle(checked: Bool)
    case range(value: Float, min: Float, max: Float)
    case text
    case choice(selected: Int, count: Int, expanded: Bool)
    /// Which axes a pane actually scrolls. VoiceOver offers a swipe in every
    /// direction, so the element has to decide before the gesture arrives
    /// whether the pane can honour it.
    case scroll(vertical: Bool, horizontal: Bool)
}

public enum LittleASemanticAction: Sendable, Equatable {
    case focus, activate, increment, decrement
    case setValue(Float)
    case selectIndex(Int32)
    case dismiss
    /// `0` means one page: the pane measures its own viewport.
    case scroll(LittleAScrollDirection, Float)
}

public struct LittleATextInputState: Sendable {
    public let handle: UInt32
    public let text: String
    public let committedText: String
    public let anchor: Int
    public let focus: Int
    public let isComposing: Bool
    public let isMultiline: Bool
    public let bounds: LittleASemanticNode.Bounds
}

public struct LittleAAsset: Sendable, Equatable {
    public let name: String
    public let kind: LittleAAssetKind
    public let isResolved: Bool
}

public struct LittleADataPath: Sendable, Equatable {
    public let path: String
    public let kind: LittleADataKind
}

public struct LittleAAudioEvent: Sendable, Equatable {
    public let frame: UInt32
    public let gain: Float
    public let isLooping: Bool
    public let kind: LittleAAudioEventKind
    public let clip: String
}

public struct LittleAVideoFrameRequest: Sendable, Equatable {
    public let index: UInt32
    public let source: String
    public let sourceTime: Float
    public let width: UInt32
    public let height: UInt32
    public let isMuted: Bool
}

/// The host-neutral projection of one authored `<mx:WebFrame>`.
public struct LittleAWebFrame: Codable, Sendable, Equatable {
    public let id: String
    public let label: String
    public let src: String
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double
    public let zoom: Double
    public let devTools: Bool
    public let transparent: Bool
    public let userAgent: String
    public let message: String

    enum CodingKeys: String, CodingKey {
        case id, label, src, x, y, width, height, zoom, transparent, message
        case devTools = "dev_tools"
        case userAgent = "user_agent"
    }
}

/// One playback lifecycle report taken by `pollPlayerEvent()`.
public enum LittleAPlayerEvent: Int32, Sendable {
    case load = 0
    case loadError = 1
    case play = 2
    case pause = 3
    case stop = 4
    case loop = 5
    case complete = 6
}

public enum LittleAComposeStatus: String, Sendable {
    case applied
    case empty
    case malformed
    case unknownNode = "unknown_node"
    case unknownParent = "unknown_parent"
    case indexOutOfRange = "index_out_of_range"
    case conflicting
    case cycle
}

public struct LittleAComposeResult: Sendable {
    public let status: LittleAComposeStatus
    public let error: String?
}

/// What a state machine did, as reported by `machineReports()`. A consumed
/// input leaves no other trace, so `inputFired` is observable only here.
public enum LittleAMachineReportKind: Int32, Sendable {
    case stateEntered = 0
    case stateExited = 1
    case transitioned = 2
    case inputFired = 3
    case layerStopped = 4
    case blendCompleted = 5
}

public struct LittleAMachineReport: Sendable, Equatable {
    public let kind: LittleAMachineReportKind
    /// The state-machine layer; `nil` for an `inputFired` report.
    public let layer: Int?
    /// The state for enter/exit and blend-completed, the *destination* for a
    /// transition, the input for a fired trigger, empty for a stopped layer.
    public let name: String
    /// The origin state of a transitioned report; `nil` for every other kind.
    public let origin: String?
}

public struct LittleASemanticNode: Sendable, Equatable {
    #if canImport(CoreGraphics)
    public typealias Bounds = CGRect
    #else
    public typealias Bounds = (x: Float, y: Float, width: Float, height: Float)
    #endif

    public let handle: UInt32
    public let role: LittleASemanticRole
    public let label: String
    public let text: String?
    public let state: LittleASemanticState
    /// The caption of each option of a `.choice` element, in index order, and
    /// empty for every other state. A choice widget without an authored
    /// `ariaLabel` has an empty `label`, so these are what a reader can name.
    /// Kept beside `state` so code that matches `.choice` keeps compiling.
    public let choiceLabels: [String]
    public let bounds: Bounds

    #if !canImport(CoreGraphics)
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.handle == rhs.handle && lhs.role == rhs.role && lhs.label == rhs.label && lhs.text == rhs.text
            && lhs.state == rhs.state && lhs.choiceLabels == rhs.choiceLabels && lhs.bounds == rhs.bounds
    }
    #endif
}

public final class LittleADrainedEvent {
    public let name: String
    private let properties: [String: String]

    fileprivate init(name: String, properties: [String: String]) {
        self.name = name
        self.properties = properties
    }

    public func property(_ key: String) throws -> String? {
        properties[key]
    }
}

/// An owned C handle to shared global data. Clone aliases; fork isolates.
/// Create, use and release every alias and attached engine on the same thread:
/// the C ABI refuses a handle anywhere else, and `LittleAEngine.lastHandleError()`
/// says so. ARC releases only the handle; `dispose()` explicitly invalidates
/// shared data, and `close()` ends this handle and reports what the ABI said.
public final class LittleAGlobalDataScope {
    /// Borrowed pointer. Do not free it separately from this Swift object.
    public let rawHandle: OpaquePointer

    public convenience init() throws {
        try self.init(ownedHandle: littlea_global_scope_new(), api: "littlea_global_scope_new")
    }

    private init(ownedHandle: OpaquePointer?, api: String) throws {
        guard let ownedHandle else {
            throw try Self.failure(api: api)
        }
        self.rawHandle = ownedHandle
    }

    private var isClosed = false

    /// Ends this handle on the calling thread and says what the C ABI answered.
    /// Aliases and attached engines keep the shared data; only `dispose()`
    /// invalidates it. A handle made on another thread is refused there and stays
    /// live, so this throws with the reason and the creating thread can close it
    /// again. Closing a scope that is already closed is harmless.
    public func close() throws {
        guard !isClosed else { return }
        // See `LittleAEngine.close`: the free itself writes this thread's refusal,
        // so the answer below belongs to this call.
        littlea_global_scope_free(rawHandle)
        guard let reason = try LittleAEngine.lastHandleError() else {
            isClosed = true
            return
        }
        throw LittleAError.handleRefused(reason)
    }

    deinit {
        guard !isClosed else { return }
        littlea_global_scope_free(rawHandle)
        let reason = (try? LittleAEngine.lastHandleError()) ?? nil
        if let reason {
            NSLog("LittleA could not release a global data scope on this thread: %@", reason)
        }
    }

    public var isDisposed: Bool { littlea_global_scope_is_disposed(rawHandle) == 1 }

    public func clone() throws -> LittleAGlobalDataScope {
        try LittleAGlobalDataScope(
            ownedHandle: littlea_global_scope_clone(rawHandle), api: "littlea_global_scope_clone"
        )
    }

    public func fork() throws -> LittleAGlobalDataScope {
        try LittleAGlobalDataScope(
            ownedHandle: littlea_global_scope_fork(rawHandle), api: "littlea_global_scope_fork"
        )
    }

    public func reset() throws {
        try check(littlea_global_scope_reset(rawHandle), api: "littlea_global_scope_reset")
    }

    public func dispose() throws {
        try check(littlea_global_scope_dispose(rawHandle), api: "littlea_global_scope_dispose")
    }

    public func snapshot() throws -> String {
        let api = "littlea_global_scope_snapshot"
        guard let snapshot = try LittleAEngine.readString(api: api, body: { out, count in
            littlea_global_scope_snapshot(rawHandle, out, count)
        }) else {
            throw try Self.failure(api: api)
        }
        return snapshot
    }

    public func restore(_ snapshot: String) throws {
        let result = LittleAEngine.withUTF8(snapshot) { bytes, count in
            littlea_global_scope_restore(rawHandle, bytes, count)
        }
        try check(result, api: "littlea_global_scope_restore")
    }

    /// Read on the same thread as the failed scope operation.
    public static func lastError() throws -> String? {
        try LittleAEngine.readString(api: "littlea_last_global_scope_error") { out, count in
            littlea_last_global_scope_error(out, count)
        }
    }

    private func check(_ result: Int32, api: String) throws {
        guard result == 1 else {
            throw try Self.failure(api: api)
        }
    }

    private static func failure(api: String) throws -> LittleAError {
        if let message = try lastError() {
            return .globalScopeDiagnostic(message)
        }
        return .apiFailure(api)
    }
}

public final class LittleAEngine {
    public static let version: UInt32 = littlea_version()

    /// Read on the same thread as the failed initializer, before another load.
    public static func lastLoadError() throws -> String? {
        try readString(api: "littlea_last_load_error") { out, outLen in
            littlea_last_load_error(out, outLen)
        }
    }

    /// Why the last call on this thread refused the handle it was given: it was
    /// already released, it was used off the thread that created it, or it was
    /// called from inside its own asset resolver. The C ABI holds every handle
    /// to those rules, so this binding does not check them again. `nil` when
    /// the last handle was accepted.
    public static func lastHandleError() throws -> String? {
        try readString(api: "littlea_last_handle_error") { out, outLen in
            littlea_last_handle_error(out, outLen)
        }
    }

    public let rawHandle: OpaquePointer
    private var cachedDataKinds: [String: LittleADataKind]?

    public convenience init(bundleData: Data) throws {
        let handle = Self.withDataBytes(bundleData) { bytes, count in
            littlea_load(bytes, count)
        }
        try self.init(loadedHandle: handle)
    }

    public convenience init(bundleData: Data, scene: String) throws {
        let handle = Self.withDataBytes(bundleData) { bytes, count in
            Self.withUTF8(scene) { sceneBytes, sceneCount in
                littlea_load_scene(bytes, count, sceneBytes, sceneCount)
            }
        }
        try self.init(loadedHandle: handle, scene: scene)
    }

    public convenience init(bundleData: Data, globalScope: LittleAGlobalDataScope) throws {
        let handle = Self.withDataBytes(bundleData) { bytes, count in
            littlea_load_with_global_scope(bytes, count, globalScope.rawHandle)
        }
        try self.init(loadedHandle: handle)
    }

    public convenience init(
        bundleData: Data, scene: String, globalScope: LittleAGlobalDataScope
    ) throws {
        let handle = Self.withDataBytes(bundleData) { bytes, count in
            Self.withUTF8(scene) { sceneBytes, sceneCount in
                littlea_load_scene_with_global_scope(
                    bytes, count, sceneBytes, sceneCount, globalScope.rawHandle
                )
            }
        }
        try self.init(loadedHandle: handle, scene: scene)
    }

    private init(loadedHandle handle: OpaquePointer?, scene: String? = nil) throws {
        guard let handle else {
            if let message = try Self.lastLoadError() {
                throw LittleAError.loadDiagnostic(
                    scene.map { "Scene '\($0)': \(message)" } ?? message
                )
            }
            if let scene {
                throw LittleAError.sceneLoadFailed(scene)
            }
            throw LittleAError.loadFailed
        }
        self.rawHandle = handle
    }

    private var isClosed = false

    /// Ends the engine on the calling thread and says what the C ABI answered,
    /// which is what a `deinit` has no route to do. A handle made on another
    /// thread is refused there and stays allocated, so this throws with the
    /// reason and keeps the handle live: the thread that created the engine can
    /// close it again. Closing an engine that is already closed is harmless.
    public func close() throws {
        guard !isClosed else { return }
        // No probe precedes the free: `littlea_free` takes the handle through the
        // same table every other call does, so it clears this thread's refusal when
        // it accepts and records one when it refuses. What is read below is the
        // answer to this call.
        littlea_free(rawHandle)
        guard let reason = try Self.lastHandleError() else {
            isClosed = true
            return
        }
        throw LittleAError.handleRefused(reason)
    }

    // MARK: - ARCH35 lifecycle methods

    /// Mark the engine as failed with the given error message (ARCH35).
    /// Transitions the lifecycle controller to Failed state.
    public func fail(_ error: String) throws {
        guard !isClosed else { return }
        error.withCString { ptr in
            littlea_fail(rawHandle, ptr)
        }
    }

    /// Dispose the engine with lifecycle awareness (ARCH35). Transitions
    /// the controller to Disposed state and frees the engine.
    public func disposeWithLifecycle() throws {
        guard !isClosed else { return }
        littlea_dispose(rawHandle)
        guard let reason = try Self.lastHandleError() else {
            isClosed = true
            return
        }
        throw LittleAError.handleRefused(reason)
    }

    /// Whether the lifecycle controller is in Playing state (ARCH35).
    public func isLifecyclePlaying() throws -> Bool {
        guard !isClosed else { return false }
        return littlea_lifecycle_is_playing(rawHandle) != 0
    }

    /// Whether the lifecycle controller is in Paused state (ARCH35).
    public func isLifecyclePaused() throws -> Bool {
        guard !isClosed else { return false }
        return littlea_lifecycle_is_paused(rawHandle) != 0
    }

    /// Whether the lifecycle controller is in Failed state (ARCH35).
    public func isLifecycleFailed() throws -> Bool {
        guard !isClosed else { return false }
        return littlea_lifecycle_is_failed(rawHandle) != 0
    }

    /// The error message from the lifecycle controller, or nil (ARCH35).
    public func lifecycleError() throws -> String? {
        guard !isClosed else { return nil }
        guard let ptr = littlea_lifecycle_error(rawHandle) else { return nil }
        return String(cString: ptr)
    }

    deinit {
        guard !isClosed else { return }
        littlea_free(rawHandle)
        // ARC cannot return a refusal, so the remaining route is to say it: a
        // release on a thread that did not create the handle leaves the engine
        // allocated until its own thread ends it. `close()` avoids this.
        let reason = (try? Self.lastHandleError()) ?? nil
        if let reason {
            NSLog("LittleA could not release an engine on this thread: %@", reason)
        }
    }

    public var width: UInt32 { littlea_width(rawHandle) }
    public var height: UInt32 { littlea_height(rawHandle) }
    /// The loaded scene's authored frames per second. Drive fixed steps at
    /// this rate unless a build record (the packaged game's `game.json`)
    /// declares another; a bundle opened from disk has no such record.
    public var framesPerSecond: Double { Double(littlea_frames_per_second(rawHandle)) }
    public var renderRGBALength: Int { littlea_render_rgba_required_len(rawHandle) }
    public var playhead: Float { littlea_playhead(rawHandle) }
    public var reducedMotionEnabled: Bool { littlea_reduced_motion(rawHandle) == 1 }
    public var audioSignature: UInt64 { littlea_audio_signature(rawHandle) }

    public func resize(width: UInt32, height: UInt32) throws {
        guard width > 0, height > 0, width <= 4096, height <= 4096,
              UInt64(width) * UInt64(height) <= 4_000_000 else {
            throw LittleAError.apiFailure("Render dimensions must be positive and at most 4 megapixels")
        }
        littlea_resize(rawHandle, Float(width), Float(height))
        if let message = try scriptError() { throw LittleAError.apiFailure(message) }
    }

    public func tick(deltaSeconds: Float) {
        littlea_tick(rawHandle, deltaSeconds)
    }

    /// One display frame of a playing scene, `elapsed` seconds after the last.
    /// The engine turns the time into steps at `framesPerSecond`, or at the
    /// scene's authored rate when that is nil, and answers how many ran. It
    /// carries time too short for a step, and cuts a late frame to a quarter
    /// second and eight steps, so a view holds no clock arithmetic.
    @discardableResult
    public func frame(elapsed: Double, framesPerSecond: Double? = nil) -> Int {
        Int(littlea_frame(rawHandle, elapsed, framesPerSecond ?? 0))
    }

    /// One display frame of a paused scene. No time passes; the engine settles
    /// once what an input or a write left waiting, so a trigger fired while
    /// paused is consumed. Returns whether anything was waiting.
    @discardableResult
    public func settle() -> Bool {
        littlea_settle(rawHandle) == 1
    }

    /// Apply local/shared bindings without ticking. Check `lastError()` for
    /// script failures, as after input or ticks. Returns whether bindings changed.
    @discardableResult
    public func refreshDataBindings() -> Bool {
        littlea_refresh_data_bindings(rawHandle) == 1
    }

    /// Retained script diagnostic; fatal errors freeze ticks and input.
    public func lastError() throws -> String? {
        try readOptionalString(api: "littlea_last_error") { out, outLen in
            littlea_last_error(rawHandle, out, outLen)
        }
    }

    public func scriptError() throws -> String? {
        try lastError()
    }

    public func play() {
        littlea_play(rawHandle)
    }

    public func stop() {
        littlea_stop(rawHandle)
    }

    public func pause() {
        littlea_pause(rawHandle)
    }

    public func seek(frame: Float) {
        littlea_seek(rawHandle, frame)
    }

    /// The rate the scene's time advances at: 1 is the authored speed and 0
    /// holds the playhead.
    public var speed: Float { littlea_speed(rawHandle) }

    /// Set the playback rate. The engine ignores a negative or non-finite
    /// rate and keeps the last one; play backwards with the play mode.
    public func setSpeed(_ speed: Float) {
        littlea_set_speed(rawHandle, speed)
    }

    /// Glide the playhead to `frame` over `duration` seconds along the cubic
    /// bezier `(x1, y1, x2, y2)` — a blend between two poses rather than a
    /// cut. Returns false when the control points are not finite, or when the
    /// engine's handle is refused (freed, or used off its thread). While a
    /// tween runs it owns the playhead; normal advancing resumes when it lands.
    @discardableResult
    public func tweenTo(
        frame: Float,
        duration: Float,
        x1: Float,
        y1: Float,
        x2: Float,
        y2: Float
    ) -> Bool {
        littlea_tween_to(rawHandle, frame, duration, x1, y1, x2, y2) == 1
    }

    /// Whether a playhead tween is in flight.
    public func isTweening() -> Bool {
        littlea_is_tweening(rawHandle) == 1
    }

    /// Abandon any in-flight playhead tween where it currently sits,
    /// restoring the play state from before the tween.
    public func cancelTween() {
        littlea_cancel_tween(rawHandle)
    }

    /// Number of pending native `Delay` action bodies.
    public func pendingDelayedActions() -> UInt32 {
        littlea_pending_delayed_actions(rawHandle)
    }

    /// Cancel every pending `Delay` body and clear the sticky scheduling
    /// error, returning how many were dropped. Already-run effects and
    /// historical `warnings()` are not undone.
    @discardableResult
    public func cancelDelayedActions() -> UInt32 {
        littlea_cancel_delayed_actions(rawHandle)
    }

    /// The first `Delay` scheduling/execution rejection, sticky until
    /// `cancelDelayedActions()` or a new engine; reading never clears it.
    public func delayedActionError() throws -> String? {
        try readOptionalString(api: "littlea_delayed_action_error") { out, outLen in
            littlea_delayed_action_error(rawHandle, out, outLen)
        }
    }

    /// Whether the loaded scene declares global data models.
    public func hasGlobalModels() -> Bool {
        littlea_has_global_models(rawHandle) == 1
    }

    /// The global-data token `"<scope epoch>:<revision>"`, which changes on
    /// every global-data write; `nil` when the scene has no global models.
    public func globalDataToken() throws -> String? {
        try readOptionalString(api: "littlea_global_data_token") { out, outLen in
            littlea_global_data_token(rawHandle, out, outLen)
        }
    }

    public func setReducedMotion(_ reduced: Bool) -> Bool {
        littlea_set_reduced_motion(rawHandle, reduced ? 1 : 0) == 1
    }

    public func sceneName(at index: UInt32) throws -> String? {
        try readOptionalString(api: "littlea_scene_name") { out, outLen in
            littlea_scene_name(rawHandle, index, out, outLen)
        }
    }

    public func sceneNames() throws -> [String] {
        try (0..<littlea_scene_count(rawHandle)).map { index in
            guard let name = try sceneName(at: index) else {
                    throw LittleAError.apiFailure("littlea_scene_name(\(index))")
            }
            return name
        }
    }

    /// The selected scene's WebFrame projection, already resolved for percent
    /// dimensions and nested placement by `SceneWebFrame::all_in`.
    public func webFrames() throws -> [LittleAWebFrame] {
        guard
            let json = try readOptionalString(api: "littlea_webframes_json", body: { out, outLen in
                littlea_webframes_json(rawHandle, out, outLen)
            })
        else {
            throw LittleAError.apiFailure("littlea_webframes_json")
        }
        do {
            return try JSONDecoder().decode([LittleAWebFrame].self, from: Data(json.utf8))
        } catch {
            throw LittleAError.apiFailure("littlea_webframes_json returned invalid JSON")
        }
    }

    public func asset(at index: UInt32) throws -> LittleAAsset? {
        guard
            let name = try readOptionalString(api: "littlea_asset_name", body: { out, outLen in
                littlea_asset_name(rawHandle, index, out, outLen)
            })
        else {
            return nil
        }
        let kind = LittleAAssetKind(ffiValue: littlea_asset_kind(rawHandle, index))
        let resolved = littlea_asset_is_resolved(rawHandle, index)
        return LittleAAsset(name: name, kind: kind, isResolved: resolved == 1)
    }

    public func assets() throws -> [LittleAAsset] {
        try (0..<littlea_asset_count(rawHandle)).map { index in
            guard let asset = try asset(at: index) else {
                throw LittleAError.apiFailure("asset enumeration failed at index \(index)")
            }
            return asset
        }
    }

    /// Original encoded bundle bytes by path, not a scene sound id. The returned
    /// copy outlives this engine. Missing/non-embedded assets return nil.
    public func assetData(named name: String) throws -> Data? {
        try Self.withUTF8(name) { nameBytes, nameCount in
            let length = littlea_asset_data(rawHandle, nameBytes, nameCount, nil, 0)
            guard length >= 0 else { return nil }
            var data = Data(count: length)
            let written = data.withUnsafeMutableBytes { buffer in
                littlea_asset_data(
                    rawHandle, nameBytes, nameCount,
                    buffer.bindMemory(to: UInt8.self).baseAddress, buffer.count
                )
            }
            guard written == length else {
                throw LittleAError.shortRead(
                    api: "littlea_asset_data", expected: length, actual: written
                )
            }
            return data
        }
    }

    /// Resolve an audio cue or sound-request id to its declared asset path.
    public func soundSource(id: String) throws -> String? {
        try Self.withUTF8(id) { bytes, count in
            try readOptionalString(api: "littlea_sound_source") { out, outLen in
                littlea_sound_source(rawHandle, bytes, count, out, outLen)
            }
        }
    }

    public func supplyImage(named name: String, data: Data) -> Bool {
        Self.withUTF8(name) { nameBytes, nameCount in
            Self.withDataBytes(data) { encodedBytes, encodedCount in
                littlea_supply_image(rawHandle, nameBytes, nameCount, encodedBytes, encodedCount) == 1
            }
        }
    }

    public func loadFont(named name: String, data: Data) -> Bool {
        Self.withUTF8(name) { nameBytes, nameCount in
            data.withUnsafeBytes { font in
                littlea_load_font(
                    rawHandle,
                    nameBytes,
                    nameCount,
                    font.baseAddress?.assumingMemoryBound(to: UInt8.self),
                    font.count
                ) == 1
            }
        }
    }

    public func prepareVideoFrames(
        width: UInt32,
        height: UInt32,
        fit: LittleAFit = .contain,
        alignX: Float = 0,
        alignY: Float = 0
    ) throws -> [LittleAVideoFrameRequest] {
        var options = LittleaRenderOptions(width: width, height: height,
                                           align_x: alignX, align_y: alignY)
        let count = Self.withUTF8(fit.rawValue) { fitBytes, fitCount in
            withUnsafePointer(to: &options) { optionsPtr in
                littlea_prepare_video_frames(rawHandle, fitBytes, fitCount, optionsPtr)
            }
        }
        guard count >= 0 else {
            throw LittleAError.apiFailure("littlea_prepare_video_frames")
        }
        return try (0..<UInt32(count)).map { index in
            guard let source = try readOptionalString(
                api: "littlea_video_frame_source",
                body: { out, outLen in
                    littlea_video_frame_source(rawHandle, index, out, outLen)
                }
            ) else {
                throw LittleAError.apiFailure("littlea_video_frame_source(\(index))")
            }
            return LittleAVideoFrameRequest(
                index: index,
                source: source,
                sourceTime: littlea_video_frame_time(rawHandle, index),
                width: littlea_video_frame_width(rawHandle, index),
                height: littlea_video_frame_height(rawHandle, index),
                isMuted: littlea_video_frame_muted(rawHandle, index) == 1
            )
        }
    }

    public func supplyVideoFrame(_ request: LittleAVideoFrameRequest, rgba: Data) -> Bool {
        Self.withDataBytes(rgba) { bytes, count in
            littlea_supply_video_frame(rawHandle, request.index, bytes, count) == 1
        }
    }

    public func clearVideoFrames() {
        littlea_clear_video_frames(rawHandle)
    }

    @available(*, deprecated, renamed: "supplyImage(named:data:)")
    public func supplyImage(named name: String, pngData: Data) -> Bool {
        supplyImage(named: name, data: pngData)
    }

    public func warnings() throws -> [String] {
        try (0..<littlea_warning_count(rawHandle)).map { index in
            guard let warning = try readOptionalString(api: "littlea_warning", body: { out, outLen in
                littlea_warning(rawHandle, index, out, outLen)
            }) else {
                throw LittleAError.apiFailure("littlea_warning(\(index))")
            }
            return warning
        }
    }

    /// Whether [`renderRGBA()`] would produce a frame the host has not already
    /// presented. The key covers authored state, draw-table and 3D-world
    /// revisions, the backdrop, the root transform, the stage size and
    /// host-supplied images, fonts and video frames.
    public func needsRender() -> Bool {
        littlea_needs_render(rawHandle) == 1
    }

    /// Whether [`renderRGBA(width:height:fit:alignX:alignY:)`] with exactly
    /// these arguments would produce new bytes, so a display-link host can
    /// skip rasterizing a scene that has not changed.
    public func needsRender(
        width: UInt32,
        height: UInt32,
        fit: LittleAFit,
        alignX: Float = 0,
        alignY: Float = 0
    ) -> Bool {
        var options = LittleaRenderOptions(width: width, height: height,
                                           align_x: alignX, align_y: alignY)
        return Self.withUTF8(fit.rawValue) { fitBytes, fitCount in
            withUnsafePointer(to: &options) { optionsPtr in
                littlea_needs_render_fit(rawHandle, fitBytes, fitCount, optionsPtr) == 1
            }
        }
    }

    public func renderRGBA() -> Data? {
        let len = renderRGBALength
        guard len > 0 else {
            return nil
        }
        var data = Data(count: len)
        let ok = data.withUnsafeMutableBytes { rawBuffer in
            littlea_render_rgba(rawHandle, rawBuffer.bindMemory(to: UInt8.self).baseAddress, rawBuffer.count)
        }
        return ok == 1 ? data : nil
    }

    public func renderRGBA(into buffer: UnsafeMutableRawBufferPointer) -> Bool {
        littlea_render_rgba(rawHandle, buffer.bindMemory(to: UInt8.self).baseAddress, buffer.count) == 1
    }

    public func renderRGBA(
        width: UInt32,
        height: UInt32,
        fit: LittleAFit,
        alignX: Float = 0,
        alignY: Float = 0
    ) -> Data? {
        // The C ABI re-checks the same arithmetic and returns 0 for oversized
        // surfaces; Swift must reach it without trapping on signed overflow.
        let (pixels, pixelOverflow) = Int(width).multipliedReportingOverflow(by: Int(height))
        let (len, byteOverflow) = pixels.multipliedReportingOverflow(by: 4)
        guard !pixelOverflow, !byteOverflow, len > 0 else {
            return nil
        }
        var data = Data(count: len)
        var options = LittleaRenderOptions(width: width, height: height,
                                           align_x: alignX, align_y: alignY)
        let ok = data.withUnsafeMutableBytes { rawBuffer in
            Self.withUTF8(fit.rawValue) { fitBytes, fitCount in
                withUnsafePointer(to: &options) { optionsPtr in
                    littlea_render_rgba_fit(
                        rawHandle,
                        rawBuffer.bindMemory(to: UInt8.self).baseAddress,
                        rawBuffer.count,
                        fitBytes,
                        fitCount,
                        optionsPtr
                    )
                }
            }
        }
        return ok == 1 ? data : nil
    }

    /// Rasterize into `buffer`, resizing it only when the frame size changed.
    /// A display-link host keeps one buffer, so a stream of dirty frames does
    /// not allocate a fresh whole-frame `Data` per tick.
    public func renderRGBA(
        into buffer: inout Data,
        width: UInt32,
        height: UInt32,
        fit: LittleAFit,
        alignX: Float = 0,
        alignY: Float = 0
    ) -> Bool {
        // The C ABI re-checks the same arithmetic and returns 0 for oversized
        // surfaces; Swift must reach it without trapping on signed overflow.
        let (pixels, pixelOverflow) = Int(width).multipliedReportingOverflow(by: Int(height))
        let (len, byteOverflow) = pixels.multipliedReportingOverflow(by: 4)
        guard !pixelOverflow, !byteOverflow, len > 0 else {
            return false
        }
        if buffer.count != len {
            buffer = Data(count: len)
        }
        var options = LittleaRenderOptions(width: width, height: height,
                                           align_x: alignX, align_y: alignY)
        let ok = buffer.withUnsafeMutableBytes { rawBuffer in
            Self.withUTF8(fit.rawValue) { fitBytes, fitCount in
                withUnsafePointer(to: &options) { optionsPtr in
                    littlea_render_rgba_fit(
                        rawHandle,
                        rawBuffer.bindMemory(to: UInt8.self).baseAddress,
                        rawBuffer.count,
                        fitBytes,
                        fitCount,
                        optionsPtr
                    )
                }
            }
        }
        return ok == 1
    }

    public func pointerDown(x: Float, y: Float) {
        littlea_pointer_down(rawHandle, x, y)
    }

    public func pointerMove(x: Float, y: Float) -> Bool {
        littlea_pointer_move(rawHandle, x, y) == 1
    }

    public func pointerDrag(x: Float, y: Float) -> Bool {
        littlea_pointer_drag(rawHandle, x, y) == 1
    }

    public func pointerUp() {
        littlea_pointer_up(rawHandle)
    }

    public func pointerCancel() {
        littlea_pointer_cancel(rawHandle)
    }

    @discardableResult
    public func touch(id: Int32, x: Float, y: Float, pressed: Bool) -> Bool {
        littlea_touch(rawHandle, id, x, y, pressed ? 1 : 0) == 1
    }

    /// Browser-style key name, e.g. "ArrowUp", "w", or " ". Does not insert text.
    @discardableResult
    public func keyDown(_ key: String) -> Bool {
        Self.withUTF8(key) { bytes, count in
            littlea_key_down(rawHandle, bytes, count) == 1
        }
    }

    @discardableResult
    public func keyUp(_ key: String) -> Bool {
        Self.withUTF8(key) { bytes, count in
            littlea_key_up(rawHandle, bytes, count) == 1
        }
    }

    public func scrollBy(id: String, delta: Float) -> Bool {
        Self.withUTF8(id) { bytes, count in
            littlea_scroll_by(rawHandle, bytes, count, delta) == 1
        }
    }

    public func fling(id: String, velocity: Float) -> Bool {
        Self.withUTF8(id) { bytes, count in
            littlea_fling(rawHandle, bytes, count, velocity) == 1
        }
    }

    public func widgetValue(id: String) -> Float {
        Self.withUTF8(id) { bytes, count in
            littlea_widget_value(rawHandle, bytes, count)
        }
    }

    public func widgetSelected(id: String) -> Bool? {
        let value = Self.withUTF8(id) { bytes, count in
            littlea_widget_selected(rawHandle, bytes, count)
        }
        guard value >= 0 else {
            return nil
        }
        return value == 1
    }

    public func widgetText(id: String) throws -> String? {
        try Self.withUTF8(id) { bytes, count in
            try readOptionalString(api: "littlea_widget_text") { out, outLen in
                littlea_widget_text(rawHandle, bytes, count, out, outLen)
            }
        }
    }

    public func typeText(_ text: String) -> Bool {
        Self.withUTF8(text) { bytes, count in
            littlea_type_text(rawHandle, bytes, count) == 1
        }
    }

    public func backspace() -> Bool {
        littlea_backspace(rawHandle) == 1
    }

    public func newline() -> Bool {
        littlea_newline(rawHandle) == 1
    }

    public func textInputState() throws -> LittleATextInputState? {
        var info = LittleATextInputInfo()
        let status = littlea_text_input_info(rawHandle, &info)
        if status == 0 { return nil }
        guard status == 1,
              let text = try readOptionalString(api: "littlea_text_input_text", body: {
                  littlea_text_input_text(rawHandle, 1, $0, $1)
              }),
              let committed = try readOptionalString(api: "littlea_text_input_text", body: {
                  littlea_text_input_text(rawHandle, 0, $0, $1)
              }) else {
            throw LittleAError.apiFailure("littlea_text_input_info/text")
        }
        #if canImport(CoreGraphics)
        let bounds = CGRect(x: CGFloat(info.x), y: CGFloat(info.y),
                            width: CGFloat(info.width), height: CGFloat(info.height))
        #else
        let bounds = (x: info.x, y: info.y, width: info.width, height: info.height)
        #endif
        return LittleATextInputState(handle: info.handle, text: text, committedText: committed,
            anchor: info.anchor, focus: info.focus, isComposing: info.composing != 0,
            isMultiline: info.multiline != 0, bounds: bounds)
    }

    @discardableResult
    public func focusText(id: String?) throws -> Bool {
        try Self.withUTF8(id ?? "") {
            try checkTextStatus(littlea_focus_text(rawHandle, $0, $1), api: "littlea_focus_text")
        }
    }

    public func setTextSelection(anchor: Int, focus: Int) throws {
        guard anchor >= 0, focus >= 0 else {
            throw LittleAError.apiFailure("Text selection offsets must be nonnegative UTF-8 boundaries")
        }
        _ = try checkTextStatus(littlea_set_text_selection(rawHandle, anchor, focus),
                               api: "littlea_set_text_selection")
    }

    @discardableResult
    public func replaceText(_ text: String, anchor: Int, focus: Int) throws -> Bool {
        guard anchor >= 0, focus >= 0 else {
            throw LittleAError.apiFailure("Text selection offsets must be nonnegative UTF-8 boundaries")
        }
        return try Self.withUTF8(text) {
            try checkTextStatus(littlea_replace_text(rawHandle, $0, $1, anchor, focus),
                                api: "littlea_replace_text")
        }
    }

    public func startComposition() throws {
        _ = try composition(phase: 0, text: "")
    }

    public func updateComposition(_ text: String) throws {
        _ = try composition(phase: 1, text: text)
    }

    @discardableResult
    public func commitComposition(_ text: String) throws -> Bool {
        try composition(phase: 2, text: text)
    }

    @discardableResult
    public func cancelComposition() throws -> Bool {
        try composition(phase: 3, text: "")
    }

    private func composition(phase: UInt32, text: String) throws -> Bool {
        try Self.withUTF8(text) {
            try checkTextStatus(littlea_composition(rawHandle, phase, $0, $1),
                                api: "littlea_composition")
        }
    }

    private func checkTextStatus(_ status: Int32, api: String) throws -> Bool {
        guard status >= 0 else {
            let reason: String
            switch status {
            case -2: reason = "no focused text field"
            case -3: reason = "not a text field"
            case -4: reason = "selection is not on a UTF-8 grapheme boundary"
            case -5: reason = "invalid text or control character"
            case -6: reason = "composition is active"
            case -7: reason = "no active composition"
            case -8: reason = "the field is behind an open modal"
            default: reason = "invalid argument"
            }
            throw LittleAError.apiFailure("\(api): \(reason)")
        }
        return status == 1
    }

    public func setBool(name: String, value: Bool) -> Bool {
        Self.withUTF8(name) { bytes, count in
            littlea_set_bool(rawHandle, bytes, count, value ? 1 : 0) == 1
        }
    }

    public func setNumber(name: String, value: Float) -> Bool {
        Self.withUTF8(name) { bytes, count in
            littlea_set_number(rawHandle, bytes, count, value) == 1
        }
    }

    public func fireTrigger(name: String) -> Bool {
        Self.withUTF8(name) { bytes, count in
            littlea_fire_trigger(rawHandle, bytes, count) == 1
        }
    }

    public func compose(operationsJSON: String) throws -> LittleAComposeResult {
        let status = Self.withUTF8(operationsJSON) { bytes, count in
            littlea_compose(rawHandle, bytes, count)
        }
        let mapped: LittleAComposeStatus
        switch status {
        case 1: mapped = .applied
        case 0: mapped = .empty
        case -1: mapped = .malformed
        case -2: mapped = .unknownNode
        case -3: mapped = .unknownParent
        case -4: mapped = .indexOutOfRange
        case -5: mapped = .conflicting
        case -6: mapped = .cycle
        default: throw LittleAError.apiFailure("littlea_compose: status \(status)")
        }
        if status >= 0 {
            return LittleAComposeResult(status: mapped, error: nil)
        }
        guard let diagnostic = try Self.readString(api: "littlea_last_compose_error", body: {
            littlea_last_compose_error($0, $1)
        }), !diagnostic.isEmpty else {
            throw LittleAError.apiFailure("Refused composition returned no diagnostic")
        }
        return LittleAComposeResult(status: mapped, error: diagnostic)
    }

    /// Write one typed input of one component instance from scalar JSON, and
    /// report whether the live value changed. `nil` is the ABI's refusal, whose
    /// reason `componentError()` keeps. B1: after a composition moves an
    /// instance, this keyed write is the host's only door to that instance.
    @discardableResult
    public func setComponentInput(instance: String, input: String,
                                  json: String) -> Bool? {
        let status = Self.withUTF8(instance) { instanceBytes, instanceCount in
            Self.withUTF8(input) { inputBytes, inputCount in
                Self.withUTF8(json) { jsonBytes, jsonCount in
                    littlea_set_component_input_json(rawHandle, instanceBytes, instanceCount,
                        inputBytes, inputCount, jsonBytes, jsonCount)
                }
            }
        }
        guard status >= 0 else {
            return nil
        }
        return status == 1
    }

    /// Read one live typed output of a component instance as scalar JSON, or
    /// `nil` when the instance or the port is not this scene's.
    public func componentOutput(instance: String, output: String) throws -> String? {
        try Self.withUTF8(instance) { instanceBytes, instanceCount in
            try Self.withUTF8(output) { outputBytes, outputCount in
                try Self.readString(api: "littlea_component_output_json") { out, outLen in
                    littlea_component_output_json(rawHandle, instanceBytes, instanceCount,
                        outputBytes, outputCount, out, outLen)
                }
            }
        }
    }

    /// Enter one instance's declared local view state; an empty name returns it
    /// to its base state. Returns whether the state was accepted, including when
    /// it was already active. `componentError()` keeps why a refusal refused.
    @discardableResult
    public func setComponentViewState(instance: String, state: String) -> Bool {
        Self.withUTF8(instance) { instanceBytes, instanceCount in
            Self.withUTF8(state) { stateBytes, stateCount in
                littlea_set_component_view_state(rawHandle, instanceBytes, instanceCount,
                    stateBytes, stateCount)
            }
        } == 1
    }

    /// The instance's active local view state, `""` for its base state, or
    /// `nil` when no such instance is installed.
    public func componentViewState(instance: String) throws -> String? {
        try Self.withUTF8(instance) { bytes, count in
            try Self.readString(api: "littlea_component_view_state") { out, outLen in
                littlea_component_view_state(rawHandle, bytes, count, out, outLen)
            }
        }
    }

    /// Read on the same thread as the failed component call: every component
    /// operation rewrites this reason, including a length probe.
    public func componentError() throws -> String? {
        try Self.readString(api: "littlea_last_component_error") {
            littlea_last_component_error($0, $1)
        }
    }

    public func boolInput(name: String) -> Bool? {
        let value = Self.withUTF8(name) { bytes, count in
            littlea_bool_input(rawHandle, bytes, count)
        }
        guard value >= 0 else {
            return nil
        }
        return value == 1
    }

    public func numberInput(name: String) -> Float? {
        let value = Self.withUTF8(name) { bytes, count in
            littlea_number_input(rawHandle, bytes, count)
        }
        return value.isNaN ? nil : value
    }

    public func drainEvents() throws -> [LittleADrainedEvent] {
        let count = littlea_drain_events(rawHandle)
        return try (0..<count).map { index in
            guard let name = try readOptionalString(api: "littlea_event_name", body: { out, outLen in
                littlea_event_name(rawHandle, index, out, outLen)
            }) else {
                throw LittleAError.apiFailure("littlea_event_name(\(index))")
            }
            let propertyCount = littlea_event_property_count(rawHandle, index)
            var properties: [String: String] = [:]
            for propertyIndex in 0..<propertyCount {
                guard let key = try readOptionalString(api: "littlea_event_property_key", body: { out, outLen in
                    littlea_event_property_key(rawHandle, index, propertyIndex, out, outLen)
                }), let value = try drainedEventProperty(at: index, key: key) else {
                        throw LittleAError.apiFailure("littlea_event_property(\(index))")
                }
                properties[key] = value
            }
            return LittleADrainedEvent(name: name, properties: properties)
        }
    }

    /// Take the oldest pending playback lifecycle event, or `nil` when the
    /// queue is empty. The engine reporting on its own playback, as distinct
    /// from `drainEvents()` (events the content declared). Poll in a loop
    /// once a frame until it returns `nil`.
    public func pollPlayerEvent() -> LittleAPlayerEvent? {
        let value = littlea_poll_player_event(rawHandle)
        guard value >= 0 else {
            return nil
        }
        return LittleAPlayerEvent(rawValue: value)
    }

    /// Drain this frame's state-machine observer reports: states entered and
    /// left, transitions with both ends, consumed triggers, stopped layers,
    /// completed blends. A consumed trigger leaves no other trace, so this is
    /// the only way to observe one. Drain once per frame.
    public func machineReports() throws -> [LittleAMachineReport] {
        let count = littlea_drain_machine_reports(rawHandle)
        return try (0..<count).map { index in
            guard let kind = LittleAMachineReportKind(
                rawValue: littlea_machine_report_kind(rawHandle, index)
            ) else {
                throw LittleAError.apiFailure("littlea_machine_report_kind(\(index))")
            }
            let layer = littlea_machine_report_layer(rawHandle, index)
            let name = try Self.readOffsetString(
                api: "littlea_machine_report_name",
                missing: LittleAError.apiFailure("littlea_machine_report_name(\(index))"),
                { out, outLen in littlea_machine_report_name(rawHandle, index, out, outLen) }
            ) ?? ""
            let origin = try Self.readOffsetString(
                api: "littlea_machine_report_from",
                missing: nil,
                { out, outLen in littlea_machine_report_from(rawHandle, index, out, outLen) }
            )
            return LittleAMachineReport(
                kind: kind,
                layer: layer < 0 ? nil : Int(layer),
                name: name,
                origin: origin
            )
        }
    }

    public func drainedEventProperty(at index: UInt32, key: String) throws -> String? {
        try Self.withUTF8(key) { bytes, count in
            try readOptionalString(api: "littlea_event_property") { out, outLen in
                littlea_event_property(rawHandle, index, bytes, count, out, outLen)
            }
        }
    }

    public func setDataNumber(path: String, value: Float) -> Bool {
        Self.withUTF8(path) { bytes, count in
            littlea_set_data_number(rawHandle, bytes, count, value) == 1
        }
    }

    public func setDataText(path: String, value: String) -> Bool {
        Self.withUTF8(path) { pathBytes, pathCount in
            Self.withUTF8(value) { valueBytes, valueCount in
                littlea_set_data_text(rawHandle, pathBytes, pathCount, valueBytes, valueCount) == 1
            }
        }
    }

    public func setDataBoolean(path: String, value: Bool) -> Bool {
        Self.withUTF8(path) { bytes, count in
            littlea_set_data_boolean(rawHandle, bytes, count, value ? 1 : 0) == 1
        }
    }

    public func setDataColor(path: String, rgba: UInt32) -> Bool {
        Self.withUTF8(path) { bytes, count in
            littlea_set_data_color(rawHandle, bytes, count, rgba) == 1
        }
    }

    public func setDataEnum(path: String, value: String) -> Bool {
        Self.withUTF8(path) { pathBytes, pathCount in
            Self.withUTF8(value) { valueBytes, valueCount in
                littlea_set_data_enum(rawHandle, pathBytes, pathCount, valueBytes, valueCount) == 1
            }
        }
    }

    public func dataNumber(path: String) -> Float? {
        let value = Self.withUTF8(path) { bytes, count in
            littlea_data_number(rawHandle, bytes, count)
        }
        return value.isNaN ? nil : value
    }

    /// Whether the loaded scene declares `objects.Camera` and this build
    /// carries the optional `objects` feature.
    public func objectsAvailable() -> Bool {
        littlea_objects_available(rawHandle) == 1
    }

    /// Offer one upright, tightly packed RGBA frame to the scene's object
    /// recognizer. `camera` may be empty to mean the scene's own camera. The
    /// bytes are copied before this returns. Returns false for a refused or
    /// unavailable seam; the scene's `objects.Status` says why.
    public func submitObjectFrame(
        camera: String = "",
        width: UInt32,
        height: UInt32,
        rgba: [UInt8]
    ) -> Bool {
        guard width > 0, height > 0,
              rgba.count == Int(width) * Int(height) * 4 else { return false }
        return Self.withUTF8(camera) { cameraBytes, cameraCount in
            rgba.withUnsafeBufferPointer { buffer in
                littlea_submit_object_frame(
                    rawHandle, cameraBytes, cameraCount, width, height,
                    buffer.baseAddress, buffer.count) == 1
            }
        }
    }

    /// Stop accepting frames and clear the scene's detections.
    public func clearObjectFrame() -> Bool {
        littlea_clear_object_frame(rawHandle) == 1
    }

    /// Publish the newest result without advancing the scene. Returns false
    /// when the seam is refused or absent.
    public func pollObjects() -> Bool {
        littlea_poll_objects(rawHandle) == 1
    }

    /// Worker state: 0 loading, 1 live, 2 failed, -1 absent/refused, -2 no
    /// `objects` feature in this build.
    public func objectsStatus() -> Int32 {
        littlea_objects_status(rawHandle)
    }

    public func dataText(path: String) throws -> String? {
        try Self.withUTF8(path) { bytes, count in
            try readOptionalString(api: "littlea_data_text") { out, outLen in
                littlea_data_text(rawHandle, bytes, count, out, outLen)
            }
        }
    }

    public func setDataImage(path: String, value: String) -> Bool {
        Self.withUTF8(path) { pathBytes, pathCount in
            Self.withUTF8(value) { valueBytes, valueCount in
                littlea_set_data_image(rawHandle, pathBytes, pathCount, valueBytes, valueCount) == 1
            }
        }
    }

    public func fireDataTrigger(path: String) -> Bool {
        Self.withUTF8(path) { bytes, count in
            littlea_fire_data_trigger(rawHandle, bytes, count) == 1
        }
    }

    public func dataImage(path: String) throws -> String? {
        try Self.withUTF8(path) { bytes, count in
            try readOptionalString(api: "littlea_data_image") { out, outLen in
                littlea_data_image(rawHandle, bytes, count, out, outLen)
            }
        }
    }

    public func dataBoolean(path: String) throws -> Bool? {
        guard try dataKind(forPath: path) == .boolean else {
            return nil
        }
        return Self.withUTF8(path) { bytes, count in
            littlea_data_boolean(rawHandle, bytes, count) == 1
        }
    }

    public func dataColor(path: String) throws -> UInt32? {
        guard try dataKind(forPath: path) == .color else {
            return nil
        }
        return Self.withUTF8(path) { bytes, count in
            littlea_data_color(rawHandle, bytes, count)
        }
    }

    public func dataPaths() throws -> [LittleADataPath] {
        let paths = try (0..<littlea_data_path_count(rawHandle)).map { index in
            guard
                let path = try readOptionalString(api: "littlea_data_path_name", body: { out, outLen in
                    littlea_data_path_name(rawHandle, index, out, outLen)
                })
            else {
                throw LittleAError.apiFailure("data path enumeration failed at index \(index)")
            }
            // An unknown kind enumerates as `.unknown` rather than throwing:
            // one path a newer engine added must not make every declared path
            // unreadable to an older host (CQ82).
            return LittleADataPath(
                path: path,
                kind: LittleADataKind(ffiValue: littlea_data_path_kind(rawHandle, index))
            )
        }
        cachedDataKinds = Dictionary(uniqueKeysWithValues: paths.map { ($0.path, $0.kind) })
        return paths
    }

    public func dataKind(forPath path: String) throws -> LittleADataKind? {
        if let cached = cachedDataKinds?[path] {
            return cached
        }
        _ = try dataPaths()
        return cachedDataKinds?[path]
    }

    public func dataEnumValues(path: String) throws -> [String] {
        var values: [String] = []
        var index: UInt32 = 0
        while let value = try Self.withUTF8(path, { bytes, count in
            try readOptionalString(api: "littlea_data_enum_value") { out, outLen in
                littlea_data_enum_value(rawHandle, bytes, count, index, out, outLen)
            }
        }) {
            values.append(value)
            index += 1
        }
        return values
    }

    public func audioEvents() throws -> [LittleAAudioEvent] {
        try (0..<littlea_audio_event_count(rawHandle)).map { index in
            guard
                let kind = LittleAAudioEventKind(rawValue: littlea_audio_event_kind(rawHandle, index)),
                let clip = try readOptionalString(api: "littlea_audio_event_clip", body: { out, outLen in
                    littlea_audio_event_clip(rawHandle, index, out, outLen)
                })
            else {
                throw LittleAError.apiFailure("audio event enumeration failed at index \(index)")
            }
            return LittleAAudioEvent(
                frame: littlea_audio_event_frame(rawHandle, index),
                gain: littlea_audio_event_gain(rawHandle, index),
                isLooping: littlea_audio_event_looping(rawHandle, index) == 1,
                kind: kind,
                clip: clip
            )
        }
    }

    public func semanticNodes() throws -> [LittleASemanticNode] {
        let count = littlea_semantics_count(rawHandle)
        return try (0..<count).map { index in
            var handle: UInt32 = 0
            guard
                littlea_semantics_handle(rawHandle, index, &handle) == 1,
                let role = LittleASemanticRole(rawValue: littlea_semantics_role(rawHandle, index)),
                let label = try readOptionalString(api: "littlea_semantics_label", body: { out, outLen in
                    littlea_semantics_label(rawHandle, index, out, outLen)
                })
            else {
                throw LittleAError.apiFailure("semantics enumeration failed at index \(index)")
            }
            let text = try readSemanticText(at: index)
            let state = try readSemanticState(at: index)
            let choiceLabels = try readChoiceLabels(at: index, state: state)
            let bounds = try readSemanticBounds(at: index)
            return LittleASemanticNode(handle: handle, role: role, label: label, text: text,
                                       state: state, choiceLabels: choiceLabels, bounds: bounds)
        }
    }

    public func semanticAction(handle: UInt32, action: LittleASemanticAction) throws {
        let status = applySemanticAction(handle: handle, action: action)
        guard status == 1 else {
            throw LittleAError.apiFailure("littlea_semantic_action(\(handle)): status \(status)")
        }
    }

    /// Whether the scene took the gesture. The engine's `status -2` is its answer
    /// to a reader who reached the end of a pane or pressed Escape with no dialog
    /// open, so it comes back as `false` rather than an error a host has to catch;
    /// a bad operand (-1) and halted script input (0) are the caller's problem and
    /// still throw.
    public func trySemanticAction(handle: UInt32, action: LittleASemanticAction) throws -> Bool {
        let status = applySemanticAction(handle: handle, action: action)
        guard status == 1 || status == -2 else {
            throw LittleAError.apiFailure("littlea_semantic_action(\(handle)): status \(status)")
        }
        return status == 1
    }

    private func applySemanticAction(handle: UInt32, action: LittleASemanticAction) -> Int32 {
        let (operation, value) = Self.semanticOperation(action)
        return littlea_semantic_action(rawHandle, handle, operation, value)
    }

    private static func semanticOperation(_ action: LittleASemanticAction) -> (UInt32, Double) {
        switch action {
        case .focus: return (UInt32(LITTLEA_ACTION_FOCUS), 0)
        case .activate: return (UInt32(LITTLEA_ACTION_ACTIVATE), 0)
        case .increment: return (UInt32(LITTLEA_ACTION_INCREMENT), 0)
        case .decrement: return (UInt32(LITTLEA_ACTION_DECREMENT), 0)
        case .setValue(let number): return (UInt32(LITTLEA_ACTION_SET_VALUE), Double(number))
        case .selectIndex(let index): return (UInt32(LITTLEA_ACTION_SELECT_INDEX), Double(index))
        case .dismiss: return (UInt32(LITTLEA_ACTION_DISMISS), 0)
        case .scroll(let direction, let distance):
            return (UInt32(Self.scrollOperation(direction)), Double(distance))
        }
    }

    private static func scrollOperation(_ direction: LittleAScrollDirection) -> Int32 {
        switch direction {
        case .up: return LITTLEA_ACTION_SCROLL_UP
        case .down: return LITTLEA_ACTION_SCROLL_DOWN
        case .left: return LITTLEA_ACTION_SCROLL_LEFT
        case .right: return LITTLEA_ACTION_SCROLL_RIGHT
        }
    }

    /// Dictate a whole value into the text field `handle`, whether or not it
    /// holds the scene's text focus. This is the door a host-native overlay, a
    /// dictation commit and `ACTION_SET_TEXT` use: one string in, one binding
    /// write, one change event and one undo record out. It is a separate method
    /// rather than a case of [`LittleASemanticAction`] because that gesture
    /// vocabulary crosses the ABI as a number, and a string has no operand slot.
    public func semanticSetText(handle: UInt32, text: String) throws {
        let bytes = Array(text.utf8)
        let status = bytes.withUnsafeBufferPointer { buffer in
            littlea_semantic_set_text(rawHandle, handle, buffer.baseAddress, buffer.count)
        }
        guard status == 1 else {
            throw LittleAError.apiFailure("littlea_semantic_set_text(\(handle)): status \(status)")
        }
    }

    private func readSemanticText(at index: UInt32) throws -> String? {
        let len = littlea_semantics_text(rawHandle, index, nil, 0)
        if len == -2 {
            return nil
        }
        return try readOptionalString(api: "littlea_semantics_text") { out, outLen in
            littlea_semantics_text(rawHandle, index, out, outLen)
        }
    }

    private func readSemanticState(at index: UInt32) throws -> LittleASemanticState {
        var values = [Float](repeating: 0, count: 3)
        let kind = values.withUnsafeMutableBufferPointer { buffer in
            littlea_semantics_state(rawHandle, index, buffer.baseAddress, buffer.count)
        }
        switch kind {
        case LITTLEA_STATE_NONE:
            return .none
        case LITTLEA_STATE_TOGGLE:
            return .toggle(checked: values[0] != 0)
        case LITTLEA_STATE_RANGE:
            return .range(value: values[0], min: values[1], max: values[2])
        case LITTLEA_STATE_TEXT:
            return .text
        case LITTLEA_STATE_CHOICE:
            return .choice(selected: Int(values[0]), count: Int(values[1]), expanded: values[2] != 0)
        case LITTLEA_STATE_SCROLL:
            return .scroll(vertical: values[0] != 0, horizontal: values[1] != 0)
        default:
            throw LittleAError.apiFailure("littlea_semantics_state(\(index)) returned \(kind)")
        }
    }

    /// One caption per option of a choice element, read from the same
    /// snapshot as its state, so the count and the captions always agree.
    private func readChoiceLabels(at index: UInt32, state: LittleASemanticState) throws -> [String] {
        guard case .choice(_, let count, _) = state, count > 0 else { return [] }
        return try (0..<UInt32(count)).map { choice in
            guard let caption = try readOptionalString(api: "littlea_semantics_choice_label", body: { out, outLen in
                littlea_semantics_choice_label(rawHandle, index, choice, out, outLen)
            }) else {
                throw LittleAError.apiFailure("littlea_semantics_choice_label(\(index), \(choice))")
            }
            return caption
        }
    }

    private func readSemanticBounds(at index: UInt32) throws -> LittleASemanticNode.Bounds {
        var values = [Float](repeating: 0, count: 4)
        let status = values.withUnsafeMutableBufferPointer { buffer in
            littlea_semantics_bounds(rawHandle, index, buffer.baseAddress, buffer.count)
        }
        guard status == 0 else {
            throw LittleAError.apiFailure("littlea_semantics_bounds(\(index))")
        }
        #if canImport(CoreGraphics)
        return CGRect(
            x: CGFloat(values[0]),
            y: CGFloat(values[1]),
            width: CGFloat(values[2]),
            height: CGFloat(values[3])
        )
        #else
        return (x: values[0], y: values[1], width: values[2], height: values[3])
        #endif
    }

    private func readOptionalString(
        api: String,
        body: (UnsafeMutablePointer<UInt8>?, Int) -> Int32
    ) throws -> String? {
        try Self.readString(api: api, body: body)
    }

    fileprivate static func readString(
        api: String,
        body: (UnsafeMutablePointer<UInt8>?, Int) -> Int32
    ) throws -> String? {
        let len = body(nil, 0)
        guard len >= 0 else {
            return nil
        }
        var buffer = [UInt8](repeating: 0, count: Int(len))
        let written = buffer.withUnsafeMutableBufferPointer { ptr in
            body(ptr.baseAddress, ptr.count)
        }
        guard written == len else {
            throw LittleAError.shortRead(api: api, expected: Int(len), actual: Int(written))
        }
        guard let string = String(bytes: buffer, encoding: .utf8) else {
            throw LittleAError.invalidUTF8(api)
        }
        return string
    }

    /// Read a copy-out string whose C accessor returns `ptrdiff_t`: a -1
    /// length means "no such string". Pass `missing` to throw in that case
    /// (an out-of-range index), or `nil` to answer `nil` (a field the report
    /// kind legitimately does not have).
    fileprivate static func readOffsetString(
        api: String,
        missing: Error?,
        _ body: (UnsafeMutablePointer<UInt8>?, Int) -> Int
    ) throws -> String? {
        let len = body(nil, 0)
        guard len >= 0 else {
            if let missing {
                throw missing
            }
            return nil
        }
        var buffer = [UInt8](repeating: 0, count: len)
        let written = buffer.withUnsafeMutableBufferPointer { ptr in
            body(ptr.baseAddress, ptr.count)
        }
        guard written == len else {
            throw LittleAError.shortRead(api: api, expected: len, actual: written)
        }
        guard let string = String(bytes: buffer, encoding: .utf8) else {
            throw LittleAError.invalidUTF8(api)
        }
        return string
    }

    fileprivate static func withUTF8<R>(
        _ string: String,
        _ body: (UnsafePointer<UInt8>?, Int) throws -> R
    ) rethrows -> R {
        let bytes = Array(string.utf8)
        return try bytes.withUnsafeBufferPointer { buffer in
            try body(buffer.baseAddress, buffer.count)
        }
    }

    private static func withDataBytes<R>(_ data: Data, _ body: (UnsafePointer<UInt8>?, Int) -> R) -> R {
        data.withUnsafeBytes { rawBuffer in
            body(rawBuffer.bindMemory(to: UInt8.self).baseAddress, rawBuffer.count)
        }
    }
}
