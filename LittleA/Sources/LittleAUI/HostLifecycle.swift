import Foundation

#if canImport(UIKit)
import UIKit

extension HostSizeClass {
    /// UIKit's size class, named here so the lifecycle model can be read and
    /// checked without UIKit.
    init(_ sizeClass: UIUserInterfaceSizeClass) {
        switch sizeClass {
        case .compact: self = .compact
        case .regular: self = .regular
        default: self = .unspecified
        }
    }
}

extension HostInterfaceOrientation {
    /// The orientation UIKit reports for a window scene. Anything it does not
    /// name — including its own `unknown` — is no orientation.
    init(_ orientation: UIInterfaceOrientation) {
        switch orientation {
        case .portrait: self = .portrait
        case .portraitUpsideDown: self = .portraitUpsideDown
        case .landscapeLeft: self = .landscapeLeft
        case .landscapeRight: self = .landscapeRight
        default: self = .unknown
        }
    }
}
#endif

/// The orientation a host surface is in.
///
/// UIKit reports the device orientation through the window scene, and the
/// trait collection reports the size classes that follow a rotation. Neither
/// is available to a host without a window scene — a test, an offscreen
/// renderer — so the lifecycle model names the orientations itself and the
/// view maps UIKit's values onto them.
public enum HostInterfaceOrientation: String, CaseIterable, Sendable {
    /// Upright portrait.
    case portrait
    /// Portrait with the surface turned upside down.
    case portraitUpsideDown
    /// Landscape, with the side of the surface unknown.
    case landscape
    /// Landscape with the top of the surface on the left.
    case landscapeLeft
    /// Landscape with the top of the surface on the right.
    case landscapeRight
    /// No orientation is known.
    case unknown

    /// The axis the surface lies on. Known even when the side is not, which
    /// is what a size class can tell on its own.
    public var axis: HostOrientationAxis {
        switch self {
        case .portrait, .portraitUpsideDown: return .portrait
        case .landscape, .landscapeLeft, .landscapeRight: return .landscape
        case .unknown: return .unknown
        }
    }
}

/// The axis a host surface lies on.
public enum HostOrientationAxis: String, Sendable {
    case portrait
    case landscape
    case unknown
}

/// The size classes a trait collection reports.
public enum HostSizeClass: String, Sendable {
    case compact
    case regular
    case unspecified
}

/// A rotation of the host surface.
///
/// A rotation is not a viewport resize: it says which way up the surface is,
/// so a host can lay out for the orientation and the engine can be told the
/// shape it is in.
public struct HostRotation: Equatable, Sendable {
    /// The orientation the surface was in.
    public let from: HostInterfaceOrientation
    /// The orientation the surface is in now.
    public let to: HostInterfaceOrientation

    public init(from: HostInterfaceOrientation, to: HostInterfaceOrientation) {
        self.from = from
        self.to = to
    }

    /// True when the surface moved between the portrait and landscape axes.
    /// A turn from one landscape side to the other keeps the axis and still
    /// is a rotation.
    public var changedAxis: Bool { from.axis != to.axis }
}

/// What a host knows about its surface at one moment.
public struct HostTraitFacts: Equatable, Sendable {
    /// The horizontal size class: a narrow surface is compact, a wide one regular.
    public var horizontalSizeClass: HostSizeClass
    /// The vertical size class: a short surface is compact, a tall one regular.
    public var verticalSizeClass: HostSizeClass
    /// The orientation the host's window scene reports, `unknown` when the host
    /// has no window scene to ask.
    public var orientation: HostInterfaceOrientation

    public init(horizontalSizeClass: HostSizeClass, verticalSizeClass: HostSizeClass,
                orientation: HostInterfaceOrientation) {
        self.horizontalSizeClass = horizontalSizeClass
        self.verticalSizeClass = verticalSizeClass
        self.orientation = orientation
    }
}

/// The orientation the facts describe.
///
/// A host that reports its own interface orientation knows the side of the
/// surface as well as the axis. A host that does not still knows the axis
/// from the vertical size class: a compact height is a surface lying down and
/// a regular height an upright one.
public func hostOrientation(for facts: HostTraitFacts) -> HostInterfaceOrientation {
    if facts.orientation != .unknown { return facts.orientation }
    switch facts.verticalSizeClass {
    case .compact: return .landscape
    case .regular: return .portrait
    case .unspecified: return .unknown
    }
}

/// What a trait-collection change means.
public enum HostTraitChange: Equatable, Sendable {
    /// The trait collection changed, but the surface did not turn.
    case none
    /// The surface turned.
    case rotation(HostRotation)
}

/// Decides whether a trait-collection change was a rotation.
///
/// A change of orientation is a rotation. Nothing else is: a split-view
/// resize changes the horizontal size class, and a dark-mode or accessibility
/// change changes neither, and neither is a turn of the device.
public func hostTraitChange(previous: HostTraitFacts,
                            current: HostTraitFacts) -> HostTraitChange {
    let from = hostOrientation(for: previous)
    let to = hostOrientation(for: current)
    guard from != to, from != .unknown, to != .unknown else { return .none }
    return .rotation(HostRotation(from: from, to: to))
}

/// A lifecycle signal a host can send.
public enum HostLifecycleSignal: Sendable {
    /// The application is about to lose focus: the legacy signal, and the one
    /// a host that knows nothing else still sends.
    case willResignActive
    /// The scene, or the application, entered the background.
    case didEnterBackground
    /// The scene, or the application, is coming back to the foreground.
    case willEnterForeground
    /// The application became active again.
    case didBecomeActive
}

/// What a lifecycle signal does to a running scene.
public enum HostLifecycleEffect: Equatable, Sendable {
    /// Nothing changes.
    case none
    /// Stop the scene.
    case pause
    /// Resume what the interruption stopped.
    case resume
}

/// Tracks what the host's lifecycle signals interrupted.
///
/// The state remembers whether the scene was running when the host
/// interrupted it, so that a foregrounding resumes exactly that scene and
/// not one the user had paused on purpose.
public struct HostLifecycleState: Equatable, Sendable {
    /// The scene was running when the host interrupted it.
    public private(set) var interruptedWhilePlaying = false

    public init() {}

    /// Forgets an interruption.
    ///
    /// A host that stops the scene on purpose — the user pressed pause while
    /// the interruption was open — has said the scene should not run, so a
    /// later foreground must not start it again.
    public mutating func forgetInterruption() {
        interruptedWhilePlaying = false
    }

    /// The effect of a signal on a scene that is `playing` now.
    ///
    /// `willResignActive` and `didEnterBackground` both pause. The second of
    /// them follows the first in every real backgrounding, and must not
    /// forget that the scene was running.
    public mutating func effect(of signal: HostLifecycleSignal,
                                 playing: Bool) -> HostLifecycleEffect {
        switch signal {
        case .willResignActive, .didEnterBackground:
            if playing { interruptedWhilePlaying = true }
            return .pause
        case .willEnterForeground, .didBecomeActive:
            defer { interruptedWhilePlaying = false }
            return interruptedWhilePlaying ? .resume : .none
        }
    }
}
