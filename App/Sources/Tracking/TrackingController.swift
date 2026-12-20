import Foundation
import KestrelCore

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
    private var generation = 0
    private let refiner = IrisRefiner()

    func start(cameraID: String) {
        isRunning = true
        generation += 1
        let session = generation
        let model = CalibrationStore().selected
        let refiner = refiner
        capture.start(
            deviceID: cameraID,
            onFrame: { [weak self] pixelBuffer, time in
                var face = FaceDetector.detect(in: pixelBuffer)
                if model == .iris, let detected = face {
                    face = refiner.refine(detected, in: pixelBuffer)
                }
                let frame = TrackingFrame(
                    pixelBuffer: pixelBuffer, face: face, model: model,
                    features: face.flatMap(model.features), time: time
                )
                DispatchQueue.main.async {
                    guard let self, self.generation == session, self.isRunning else { return }
                    self.onFrame?(frame)
                }
            },
            onFailure: { [weak self] in
                DispatchQueue.main.async {
                    guard let self, self.generation == session, self.isRunning else { return }
                    self.isRunning = false
                    self.onFailure?("Couldn't open the camera. Another app may be using it.")
                }
            }
        )
    }

    func stop() {
        isRunning = false
        capture.stop()
    }
}
