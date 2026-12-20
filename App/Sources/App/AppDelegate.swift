import AppKit

/// Wires the menu bar icon, the camera, calibration, the gaze dot and the
/// debug window together.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let hub = TrackingHub()
    private let debugWindow = DebugWindowController()
    private let gazeDot = GazeDotController()
    private var calibration: CalibrationController?
    /// Whether to bring the gaze dot back if calibration is cancelled.
    private var restoreGazeDot = false
    private var statusMenu: StatusMenuController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make()
        statusMenu = StatusMenuController(actions: .init(
            calibrate: { [weak self] in self?.calibrate() },
            toggleGazeDot: { [weak self] in self?.toggleGazeDot() },
            showDebugWindow: { [weak self] in self?.showDebugWindow() },
            selectCamera: { [weak self] id in self?.selectCamera(id) },
            isGazeDotVisible: { [weak self] in self?.gazeDot.isVisible ?? false },
            isCalibrated: { CalibrationStore.load() != nil }
        ))
        hub.onMessage = { [weak self] message in
            self?.debugWindow.showMessage(message)
            self?.calibration?.showMessage(message)
        }
        debugWindow.onClose = { [weak self] in self?.hub.remove(.debugWindow) }
        showDebugWindow()
    }

    private func showDebugWindow() {
        debugWindow.showWindow(nil)
        NSApp.activate()
        hub.add(.debugWindow) { [weak self] frame in self?.debugWindow.show(frame) }
    }

    /// Calibrates the screen the pointer is on. The gaze dot steps aside meanwhile.
    private func calibrate() {
        guard calibration == nil,
              let screen = ScreenGeometry.screenUnderPointer(),
              let geometry = ScreenGeometry(screen: screen)
        else { return }
        Task { [weak self] in
            // Ask before covering the screen, so the permission alert stays visible.
            guard await CameraPermission.request() else {
                CameraPermission.offerSettings()
                return
            }
            guard let self, calibration == nil else { return }
            restoreGazeDot = gazeDot.isVisible
            hideGazeDot()
            let controller = CalibrationController(screen: screen, geometry: geometry) { [weak self] in self?.hub.cameraID }
            controller.onFinish = { [weak self] saved in self?.finishCalibration(saved) }
            calibration = controller
            controller.begin()
            hub.add(.calibration) { [weak controller] frame in controller?.handle(frame) }
        }
    }

    private func finishCalibration(_ saved: SavedCalibration?) {
        hub.remove(.calibration)
        calibration = nil
        if let saved {
            CalibrationStore.save(saved)
            showGazeDot(saved)
        } else if restoreGazeDot, let previous = CalibrationStore.load() {
            showGazeDot(previous)
        }
    }

    private func toggleGazeDot() {
        if gazeDot.isVisible {
            hideGazeDot()
        } else if let saved = CalibrationStore.load() {
            showGazeDot(saved)
        }
    }

    private func showGazeDot(_ saved: SavedCalibration) {
        guard gazeDot.show(saved) else {
            // The calibrated screen is gone, so calibrate the one in use now.
            calibrate()
            return
        }
        hub.add(.gazeDot) { [weak self] frame in self?.gazeDot.handle(frame) }
    }

    private func hideGazeDot() {
        gazeDot.hide()
        hub.remove(.gazeDot)
    }

    private func selectCamera(_ id: String) {
        CameraPreference.storedID = id
        hub.restart()
    }
}
