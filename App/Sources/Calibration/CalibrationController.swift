import AppKit
import KestrelCore

/// Runs one calibration on one screen: shows the dots, feeds camera frames to
/// the run, then shows the result until the user saves, retries or cancels.
@MainActor
final class CalibrationController {
    /// Called once with the new calibration, or nil when cancelled.
    var onFinish: ((SavedCalibration?) -> Void)?

    private static let firstDotInstructions = "Look at each dot until it shrinks away. Keep your head still.\nPress Esc to cancel."
    private static let eyesLostHint = "Kestrel can't see your eyes. Check the camera and the lighting on your face."
    private static let resultKeys = "Press Return to save, R to try again, or Esc to cancel."

    private let model: GazeModel
    private let window: OverlayWindow
    private let view: CalibrationView
    private let geometry: ScreenGeometry
    private let cameraID: () -> String?
    private var run = CalibrationRun()
    private var result: CalibrationResult?
    private var isShowingOutcome = false
    private var lastEyesTime: TimeInterval?
    private var hasSeenFrame = false

    /// `cameraID` is read when saving, so the calibration records the camera it used.
    init(screen: NSScreen, geometry: ScreenGeometry, model: GazeModel, cameraID: @escaping () -> String?) {
        self.model = model
        self.geometry = geometry
        self.cameraID = cameraID
        window = OverlayWindow(screen: screen, clickThrough: false)
        view = CalibrationView(frame: CGRect(origin: .zero, size: geometry.frame.size))
        window.contentView = view
        view.message = "Starting the camera…"
        view.onCommand = { [weak self] command in self?.perform(command) }
    }

    func begin() {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(view)
    }

    /// Shows camera status, such as a camera that failed to open, until the first dot.
    func showMessage(_ message: String) {
        guard !hasSeenFrame else { return }
        view.message = message + "\nPress Esc to cancel."
    }

    func handle(_ frame: TrackingFrame) {
        if let failure = frame.failure {
            showMessage(failure)
            return
        }
        hasSeenFrame = true
        guard !isShowingOutcome else { return }
        let features = frame.features
        if features != nil || lastEyesTime == nil {
            lastEyesTime = frame.time
        }
        switch run.update(time: frame.time, features: features) {
        case let .dot(target, progress, number, _):
            let eyesLost = frame.time - (lastEyesTime ?? frame.time) > 1
            view.message = nil
            view.instructions = eyesLost ? Self.eyesLostHint : (number == 1 ? Self.firstDotInstructions : nil)
            view.showDot(at: geometry.localPoint(fromFraction: target), progress: progress)
        case .finished:
            showOutcome()
        }
    }

    private func showOutcome() {
        isShowingOutcome = true
        view.hideDot()
        guard let result = run.result() else {
            view.message = "Kestrel couldn't tell where you were looking.\nPress R to try again, or Esc to cancel."
            view.instructions = nil
            return
        }
        self.result = result
        view.checks = result.checks.map {
            (geometry.localPoint(fromFraction: $0.target), geometry.localPoint(fromFraction: $0.estimate))
        }
        view.message = "\(model.title) · Average error \(geometry.describeError(of: result))"
        view.instructions = "Rings are the check dots; red dots are where Kestrel thought you looked.\n" + Self.resultKeys
    }

    private func perform(_ command: CalibrationView.Command) {
        switch command {
        case .cancel:
            finish(with: nil)
        case .redo:
            guard isShowingOutcome else { return }
            run = CalibrationRun()
            result = nil
            lastEyesTime = nil
            isShowingOutcome = false
            view.checks = []
            view.message = "Get ready…"
            view.instructions = nil
        case .save:
            guard let result else { return }
            finish(with: SavedCalibration(
                model: result.model, displayID: geometry.displayID,
                cameraID: cameraID(), averageError: geometry.describeError(of: result)
            ))
        }
    }

    private func finish(with calibration: SavedCalibration?) {
        window.orderOut(nil)
        onFinish?(calibration)
    }
}
