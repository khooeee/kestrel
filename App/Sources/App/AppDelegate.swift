import AppKit
import KestrelCore

/// Wires the menu bar icon, the camera, calibration, cursor follow, the gaze
/// dot and the debug window together.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = CalibrationStore()
    private var current: SavedCalibration? { store.load(for: store.selected) }
    private let hub = TrackingHub()
    private let debugWindow = DebugWindowController()
    private let gazeDot = GazeDotController()
    private let follower = CursorFollower()
    private var calibration: CalibrationController?
    /// What was on before calibration started, to bring back afterwards.
    private var suspended = (gazeDot: false, follow: false)
    private var statusMenu: StatusMenuController?
    private var hotKey: GlobalHotKey?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if !store.selected.installed {
            store.selected = .vision
            FollowPreference.isOn = false
        }
        NSApp.mainMenu = MainMenu.make()
        statusMenu = StatusMenuController(actions: .init(
            calibrate: { [weak self] in self?.calibrate() },
            toggleFollow: { [weak self] in self?.toggleFollow() },
            toggleGazeDot: { [weak self] in self?.toggleGazeDot() },
            showDebugWindow: { [weak self] in self?.showDebugWindow() },
            selectModel: { [weak self] model in self?.selectModel(model) },
            selectCamera: { [weak self] id in self?.selectCamera(id) },
            isFollowing: { [weak self] in self?.follower.isActive ?? false },
            isGazeDotVisible: { [weak self] in self?.gazeDot.isVisible ?? false },
            isCalibrated: { [weak self] in self?.current != nil }
        ))
        let shortcut = GlobalHotKey.followGaze
        hotKey = GlobalHotKey(keyCode: shortcut.keyCode, modifiers: shortcut.modifiers) { [weak self] in self?.toggleFollow() }
        hub.onMessage = { [weak self] message in
            self?.debugWindow.showMessage(message)
            self?.calibration?.showMessage(message)
        }
        debugWindow.onClose = { [weak self] in self?.hub.remove(.debugWindow) }

        if let saved = current {
            if FollowPreference.isOn {
                startFollowing(saved, askPermission: false)
            }
        } else {
            showDebugWindow()
        }
    }

    private func showDebugWindow() {
        debugWindow.showWindow(nil)
        NSApp.activate()
        hub.add(.debugWindow) { [weak self] frame in self?.debugWindow.show(frame) }
    }

    // MARK: Calibration

    /// Calibrates the screen the pointer is on. Follow and the gaze dot step aside meanwhile.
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
            suspended = (gazeDot.isVisible, follower.isActive)
            hideGazeDot()
            stopFollowing()
            let controller = CalibrationController(screen: screen, geometry: geometry, model: store.selected) { [weak self] in self?.hub.cameraID }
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
            store.save(saved, for: store.selected)
        }
        guard let current = current else { return }
        if saved != nil || suspended.gazeDot {
            showGazeDot(current)
        }
        if suspended.follow {
            startFollowing(current, askPermission: false)
        }
    }

    // MARK: Follow Gaze

    private func toggleFollow() {
        guard calibration == nil else { return }
        if follower.isActive {
            stopFollowing()
            FollowPreference.isOn = false
        } else if let saved = current {
            FollowPreference.isOn = startFollowing(saved, askPermission: true)
        } else {
            calibrate()
        }
    }

    /// Starts cursor follow. With `askPermission`, explains a missing
    /// Accessibility permission or recalibrates when the screen is gone;
    /// otherwise fails quietly.
    @discardableResult
    private func startFollowing(_ saved: SavedCalibration, askPermission: Bool) -> Bool {
        guard PointerPermission.isGranted else {
            if askPermission { PointerPermission.offerSettings() }
            return false
        }
        guard follower.start(saved) else {
            if askPermission { calibrate() }
            return false
        }
        hub.add(.cursor) { [weak self] frame in self?.follower.handle(frame) }
        statusMenu?.setFollowing(true)
        return true
    }

    private func stopFollowing() {
        follower.stop()
        hub.remove(.cursor)
        statusMenu?.setFollowing(false)
    }

    // MARK: Gaze dot

    private func toggleGazeDot() {
        guard calibration == nil else { return }
        if gazeDot.isVisible {
            hideGazeDot()
        } else if let saved = current {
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

    private func selectModel(_ model: GazeModel) {
        guard calibration == nil else { return }
        if model == store.selected {
            if current == nil { calibrate() }
            return
        }
        let wasVisible = gazeDot.isVisible
        let wasFollowing = follower.isActive
        hideGazeDot()
        stopFollowing()
        store.selected = model
        hub.restart()
        guard let current else {
            FollowPreference.isOn = false
            calibrate()
            return
        }
        if wasVisible { showGazeDot(current) }
        if wasFollowing { FollowPreference.isOn = startFollowing(current, askPermission: false) }
    }

    private func selectCamera(_ id: String) {
        guard calibration == nil else { return }
        CameraPreference.storedID = id
        hub.restart()
    }
}
