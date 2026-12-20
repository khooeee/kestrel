import AppKit

/// Wires the menu bar icon, the tracker and the debug window together.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let tracking = TrackingController()
    private let debugWindow = DebugWindowController()
    private var statusMenu: StatusMenuController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make()
        statusMenu = StatusMenuController(
            onShowDebugWindow: { [weak self] in self?.showDebugWindow() },
            onSelectCamera: { [weak self] id in self?.selectCamera(id) }
        )
        tracking.onFrame = { [weak self] frame in self?.debugWindow.show(frame) }
        tracking.onFailure = { [weak self] message in self?.debugWindow.showMessage(message) }
        // Nothing else uses the camera yet, so it runs only while the window is open.
        debugWindow.onClose = { [weak self] in self?.tracking.stop() }
        showDebugWindow()
    }

    private func showDebugWindow() {
        debugWindow.showWindow(nil)
        NSApp.activate()
        if !tracking.isRunning {
            Task { await startTracking() }
        }
    }

    private func startTracking() async {
        guard await CameraPermission.request() else {
            debugWindow.showMessage("Camera access is off. Turn on Kestrel in System Settings → Privacy & Security → Camera.")
            CameraPermission.offerSettings()
            return
        }
        guard let camera = CameraDevices.preferred() else {
            debugWindow.showMessage("No camera found.")
            return
        }
        debugWindow.showMessage("Starting \(camera.localizedName)…")
        tracking.start(cameraID: camera.uniqueID)
    }

    private func selectCamera(_ id: String) {
        CameraPreference.storedID = id
        if tracking.isRunning {
            Task { await startTracking() }
        }
    }
}
