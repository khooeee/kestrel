import CoreGraphics
import Foundation

/// Decides when the cursor should follow your gaze and when it should hold still.
///
/// Gaze estimates wander even while you stare at one spot. The steadier holds
/// the cursor until your gaze lands clearly elsewhere, more than
/// `releaseRadius` away. It then follows the gaze until it slows below
/// `settleSpeed` for `settleDuration`, and holds again where it landed.
public struct GazeSteadier: Sendable {
    public struct Settings: Sendable {
        /// How far gaze must move from the held cursor to start it moving, in points.
        public var releaseRadius: Double = 70
        /// Gaze slower than this, in points per second, counts as settling.
        public var settleSpeed: Double = 200
        /// How long gaze must stay slow before the cursor holds again.
        public var settleDuration: TimeInterval = 0.15

        public init() {}
    }

    public enum State: Sendable, Equatable {
        case holding, moving
    }

    public let settings: Settings
    public private(set) var state = State.holding
    /// Where the cursor is, as far as the steadier knows.
    public private(set) var cursor: CGPoint?
    private var lastGaze: (point: CGPoint, time: TimeInterval)?
    private var slowSince: TimeInterval?

    public init(settings: Settings = Settings()) {
        self.settings = settings
    }

    /// Holds the cursor at `point`, such as where your hand left it.
    public mutating func anchor(at point: CGPoint) {
        cursor = point
        state = .holding
        lastGaze = nil
        slowSince = nil
    }

    /// Feeds a smoothed gaze point. Returns where to move the cursor, or nil to
    /// leave it where it is.
    public mutating func update(gaze: CGPoint, at time: TimeInterval) -> CGPoint? {
        let previous = lastGaze
        lastGaze = (gaze, time)
        guard let held = cursor else {
            cursor = gaze
            return gaze
        }

        switch state {
        case .holding:
            guard Self.distance(gaze, held) > settings.releaseRadius else { return nil }
            state = .moving
            slowSince = nil
        case .moving:
            if isSlow(from: previous, to: gaze, at: time) {
                let since = slowSince ?? time
                slowSince = since
                if time - since >= settings.settleDuration {
                    state = .holding
                }
            } else {
                slowSince = nil
            }
        }
        cursor = gaze
        return gaze
    }

    private func isSlow(from previous: (point: CGPoint, time: TimeInterval)?, to gaze: CGPoint, at time: TimeInterval) -> Bool {
        guard let previous, time > previous.time else { return false }
        return Self.distance(gaze, previous.point) / (time - previous.time) < settings.settleSpeed
    }

    private static func distance(_ a: CGPoint, _ b: CGPoint) -> Double {
        hypot(a.x - b.x, a.y - b.y)
    }
}
