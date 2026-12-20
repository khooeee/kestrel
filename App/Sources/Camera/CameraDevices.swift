import AVFoundation

/// Lists the cameras Kestrel can use and picks one.
enum CameraDevices {
    /// Built-in, USB and iPhone (Continuity) cameras. Desk View is left out.
    static func available() -> [AVCaptureDevice] {
        AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external, .continuityCamera],
            mediaType: .video,
            position: .unspecified
        ).devices
    }

    /// The camera chosen in the menu, else the built-in camera, else any camera.
    static func preferred() -> AVCaptureDevice? {
        let cameras = available()
        if let id = CameraPreference.storedID, let chosen = cameras.first(where: { $0.uniqueID == id }) {
            return chosen
        }
        return cameras.first { $0.deviceType == .builtInWideAngleCamera } ?? cameras.first
    }
}
