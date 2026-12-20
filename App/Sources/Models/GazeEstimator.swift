import CoreVideo
import KestrelCore

/// Owned by one camera session. The camera queue alone loads and runs the selected model.
final class GazeEstimator: @unchecked Sendable {
    private let model: GazeModel
    private lazy var iris = IrisRefiner()
    private lazy var intel = IntelGaze()

    init(model: GazeModel) {
        self.model = model
    }

    func analyze(_ buffer: CVPixelBuffer, time: Double) -> TrackingFrame {
        var face = FaceDetector.detect(in: buffer)
        var features: GazeFeatures?
        if let detected = face {
            switch model {
            case .vision, .iris:
                if model == .iris { face = iris.refine(detected, in: buffer) }
                features = face.flatMap(model.features)
            case .intel:
                features = intel?.estimate(detected, in: buffer)
            }
        }
        return TrackingFrame(pixelBuffer: buffer, face: face, model: model, features: features, time: time)
    }
}
