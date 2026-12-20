import Foundation

/// Shares one camera between everything that needs frames.
///
/// The camera starts when the first listener arrives and stops when the last
/// one leaves, so it never runs with nobody watching.
@MainActor
final class TrackingHub {
    enum Listener: Hashable {
        case debugWindow, calibration, gazeDot, cursor
    }

    /// Status text for the debug window, such as a camera that failed to open.
    var onMessage: ((String) -> Void)?
    /// The camera in use, if any.
    private(set) var cameraID: String?

    private let tracking = TrackingController()
    private var listeners: [Listener: (TrackingFrame) -> Void] = [:]
    private var isStarting = false

    init() {
        tracking.onFrame = { [weak self] frame in
            guard let self else { return }
            for listener in listeners.values {
                listener(frame)
            }
        }
        tracking.onFailure = { [weak self] message in self?.onMessage?(message) }
    }

    func add(_ listener: Listener, _ handler: @escaping (TrackingFrame) -> Void) {
        listeners[listener] = handler
        startIfNeeded()
    }

    func remove(_ listener: Listener) {
        listeners[listener] = nil
        if listeners.isEmpty {
            tracking.stop()
            cameraID = nil
        }
    }

    /// Switches to the camera chosen in the menu, if the camera is running.
    func restart() {
        guard tracking.isRunning else { return }
        tracking.stop()
        startIfNeeded()
    }

    private func startIfNeeded() {
        guard !listeners.isEmpty, !tracking.isRunning, !isStarting else { return }
        isStarting = true
        Task {
            defer { isStarting = false }
            guard await CameraPermission.request() else {
                onMessage?("Camera access is off. Turn on Kestrel in System Settings → Privacy & Security → Camera.")
                CameraPermission.offerSettings()
                return
            }
            guard !listeners.isEmpty else { return }
            guard let camera = CameraDevices.preferred() else {
                onMessage?("No camera found.")
                return
            }
            onMessage?("Starting \(camera.localizedName)…")
            cameraID = camera.uniqueID
            tracking.start(cameraID: camera.uniqueID)
        }
    }
}
