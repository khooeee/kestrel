import Foundation

/// Runs the camera and face detection, and hands each analyzed frame to the
/// main thread.
///
/// Face detection runs on the camera's queue, so the main thread only draws.
@MainActor
final class TrackingController {
    var onFrame: ((TrackingFrame) -> Void)?
    var onFailure: ((String) -> Void)?
    private(set) var isRunning = false
    private let capture = CameraCapture()

    func start(cameraID: String) {
        isRunning = true
        capture.start(
            deviceID: cameraID,
            onFrame: { [weak self] pixelBuffer, time in
                let frame = TrackingFrame(pixelBuffer: pixelBuffer, face: FaceDetector.detect(in: pixelBuffer), time: time)
                DispatchQueue.main.async {
                    guard let self, self.isRunning else { return }
                    self.onFrame?(frame)
                }
            },
            onFailure: { [weak self] in
                DispatchQueue.main.async {
                    self?.isRunning = false
                    self?.onFailure?("Couldn't open the camera. Another app may be using it.")
                }
            }
        )
    }

    func stop() {
        isRunning = false
        capture.stop()
    }
}
