import AppKit
import KestrelCore

/// Shows a dot over the calibrated screen where Kestrel thinks you're looking.
///
/// The dot ignores the mouse, so you can keep working while it's up.
@MainActor
final class GazeDotController {
    private(set) var isVisible = false
    private var window: OverlayWindow?
    private var view: GazeDotView?
    private var geometry: ScreenGeometry?
    private var model: PolynomialGazeModel?
    /// Measured in screen points: steady at rest, quick to follow a big glance.
    private var filter = OneEuroPointFilter(minCutoff: 0.5, beta: 0.01)
    private var lastSeen: TimeInterval?
    private static let lostAfter: TimeInterval = 0.5

    /// Shows the dot for `calibration`. Returns false when its screen isn't connected.
    func show(_ calibration: SavedCalibration) -> Bool {
        guard let screen = ScreenGeometry.screen(withID: calibration.displayID),
              let geometry = ScreenGeometry(screen: screen)
        else { return false }
        hide()
        let window = OverlayWindow(screen: screen, clickThrough: true)
        let view = GazeDotView(frame: CGRect(origin: .zero, size: geometry.frame.size))
        window.contentView = view
        window.orderFrontRegardless()
        self.window = window
        self.view = view
        self.geometry = geometry
        model = calibration.model
        filter = OneEuroPointFilter(minCutoff: 0.5, beta: 0.01)
        lastSeen = nil
        isVisible = true
        return true
    }

    func hide() {
        window?.orderOut(nil)
        window = nil
        view = nil
        isVisible = false
    }

    func handle(_ frame: TrackingFrame) {
        guard let view, let geometry, let model else { return }
        guard let features = frame.face.flatMap(GazeFeatures.init(face:)) else {
            // Hold the dot through a blink; hide it once the eyes stay out of sight.
            if let lastSeen, frame.time - lastSeen <= Self.lostAfter { return }
            view.show(at: nil)
            return
        }
        lastSeen = frame.time
        let point = geometry.localPoint(fromFraction: model.predict(features))
        view.show(at: filter.filter(point, at: frame.time))
    }
}
