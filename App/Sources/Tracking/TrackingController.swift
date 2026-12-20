import Foundation

/// Runs the camera and face detection, and hands each analyzed frame to the
/// main thread.
///
/// Face detection and the iris model run on the camera's queue, so the main
/// thread only draws.
@MainActor
final class TrackingController {
    var onFrame: ((TrackingFrame) -> Void)?
    var onFailure: ((String) -> Void)?
    private(set) var isRunning = false
    private let capture = CameraCapture()
    private let refiner = IrisRefiner()

    func start(cameraID: String) {
        isRunning = true
        let refiner = refiner
        capture.start(
            deviceID: cameraID,
            onFrame: { [weak self] pixelBuffer, time in
                let face = FaceDetector.detect(in: pixelBuffer).map { refiner.refine($0, in: pixelBuffer) }
                let frame = TrackingFrame(pixelBuffer: pixelBuffer, face: face, time: time)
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
