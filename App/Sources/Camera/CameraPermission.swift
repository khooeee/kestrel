import AppKit
import AVFoundation

/// Asks for camera access and helps the user turn it back on.
enum CameraPermission {
    /// Whether Kestrel may use the camera, asking the first time.
    static func request() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        default:
            return false
        }
    }

    /// Explains that camera access is off and offers to open the Camera privacy settings.
    @MainActor
    static func offerSettings() {
        let alert = NSAlert()
        alert.messageText = "Kestrel needs the camera"
        alert.informativeText = "Turn on Kestrel in System Settings → Privacy & Security → Camera, then show the debug window again."
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn,
              let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")
        else { return }
        NSWorkspace.shared.open(url)
    }
}
