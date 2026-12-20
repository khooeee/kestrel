import AppKit
import KestrelCore

/// Moves the cursor to where you look on the calibrated screen.
///
/// Each frame's gaze estimate is smoothed, then the steadier decides whether
/// the cursor moves or holds. Your hand always wins: moving, scrolling or
/// clicking pauses gaze for a moment, and gaze then picks up from wherever
/// your hand left the cursor. Gaze also leaves the cursor alone while it's on
/// another screen or a button is held.
@MainActor
final class CursorFollower {
    private static let handPause: TimeInterval = 1

    private(set) var isActive = false
    private let mover = CursorMover()
    private let hand = HandWatcher()
    /// The calibrated display in global Quartz coordinates.
    private var bounds = CGRect.zero
    private var model: PolynomialGazeModel?
    private var filter = OneEuroPointFilter(minCutoff: 0.5, beta: 0.01)
    private var steadier = GazeSteadier()
    private var handUntil: TimeInterval = 0
    private var needsAnchor = true

    init() {
        hand.isOwn = { [weak mover] event in mover?.isOwn(event) ?? false }
        hand.onActivity = { [weak self] in self?.handMoved() }
    }

    /// Starts following with `calibration`. Returns false when its screen isn't connected.
    func start(_ calibration: SavedCalibration) -> Bool {
        guard ScreenGeometry.screen(withID: calibration.displayID) != nil else { return false }
        bounds = CGDisplayBounds(calibration.displayID)
        model = calibration.model
        filter = OneEuroPointFilter(minCutoff: 0.5, beta: 0.01)
        steadier = GazeSteadier()
        handUntil = 0
        needsAnchor = true
        hand.start()
        isActive = true
        return true
    }

    func stop() {
        hand.stop()
        model = nil
        isActive = false
    }

    func handle(_ frame: TrackingFrame) {
        guard isActive, let model, let features = frame.face.flatMap(GazeFeatures.init(face:)) else { return }
        // Keep smoothing during pauses so the estimate is warm when gaze resumes.
        let smoothed = filter.filter(globalPoint(fromFraction: model.predict(features)), at: frame.time)

        let cursor = mover.location
        guard ProcessInfo.processInfo.systemUptime >= handUntil, !mover.isButtonDown, bounds.contains(cursor) else {
            needsAnchor = true
            return
        }
        if needsAnchor {
            steadier.anchor(at: cursor)
            needsAnchor = false
        }
        if let target = steadier.update(gaze: smoothed, at: frame.time) {
            mover.move(to: target)
        }
    }

    private func handMoved() {
        handUntil = ProcessInfo.processInfo.systemUptime + Self.handPause
        needsAnchor = true
    }

    /// Converts a screen fraction (origin bottom-left) to a global Quartz point
    /// on the calibrated display, kept on the screen.
    private func globalPoint(fromFraction fraction: CGPoint) -> CGPoint {
        let x = min(max(fraction.x, 0), 1)
        let y = min(max(fraction.y, 0), 1)
        return CGPoint(
            x: min(bounds.minX + x * bounds.width, bounds.maxX - 1),
            y: min(bounds.minY + (1 - y) * bounds.height, bounds.maxY - 1)
        )
    }
}
