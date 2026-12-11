import Foundation

#if canImport(CoreGraphics)
import CoreGraphics
#endif

struct PlayerViewport {
    let sceneSize: CGSize
    let bounds: CGRect

    var scale: CGFloat {
        guard sceneSize.width > 0, sceneSize.height > 0 else { return 0 }
        return min(bounds.width / sceneSize.width, bounds.height / sceneSize.height)
    }

    var contentRect: CGRect {
        let size = CGSize(width: sceneSize.width * scale, height: sceneSize.height * scale)
        return CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2,
                      width: size.width, height: size.height)
    }

    func scenePoint(_ point: CGPoint) -> CGPoint {
        guard scale > 0 else { return .zero }
        return CGPoint(x: (point.x - contentRect.minX) / scale,
                       y: (point.y - contentRect.minY) / scale)
    }

    func viewRect(_ rect: CGRect) -> CGRect {
        CGRect(x: contentRect.minX + rect.minX * scale, y: contentRect.minY + rect.minY * scale,
               width: rect.width * scale, height: rect.height * scale)
    }
}

/// When the view last drew, so each repaint can tell the engine how long it has
/// been. The engine turns that time into steps (`LittleAEngine.frame`): it
/// carries what is too short for one and cuts a late repaint short, so nothing
/// here does arithmetic on frames.
struct PlayerClock {
    let fps: Double
    private var previous: Double?

    init(fps: Double) {
        precondition(fps.isFinite && fps > 0)
        self.fps = fps
    }

    mutating func reset() {
        previous = nil
    }

    /// Seconds since the last repaint. The first repaint after a reset has
    /// none, so time spent paused or in the background is not played back.
    mutating func elapsed(at timestamp: Double) -> Double {
        defer { previous = timestamp }
        guard let previous else { return 0 }
        return max(timestamp - previous, 0)
    }
}

/// The fixed step rate to drive a loaded scene at.
///
/// A packaged game passes the rate its build record (`game.json`) declares.
/// An imported `.lab` has no record next to it, so `nil` inherits the loaded
/// scene's authored rate instead of assuming 60 and playing scripts and media
/// cues at the wrong speed. Returns nil when the chosen rate falls outside
/// what `PlayerClock` accepts.
func playbackFramesPerSecond(override: Double?, authored: Double) -> Double? {
    let rate = override ?? authored
    return rate.isFinite && (1...240).contains(rate) ? rate : nil
}
