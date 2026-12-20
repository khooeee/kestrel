import CoreVideo
import KestrelCore

/// Owned by one camera session. The camera queue alone loads and runs the selected model.
final class GazeEstimator: @unchecked Sendable {
    private let model: GazeModel
    private lazy var iris = IrisRefiner()
    private lazy var local = LocalFaceModel(selection: model)
    private lazy var intel = IntelGaze()

    init(model: GazeModel) {
        self.model = model
    }

    func analyze(_ buffer: CVPixelBuffer, time: Double) -> TrackingFrame {
        if model.localName != nil, local == nil {
            return TrackingFrame(pixelBuffer: buffer, face: nil, model: model, features: nil, time: time,
                                 failure: "Unable to load \(model.title). Run make install-\(model.rawValue) in the Kestrel folder.")
        }
        var face = FaceDetector.detect(in: buffer)
        var features: GazeFeatures?
        if let detected = face {
            switch model {
            case .vision, .iris:
                if model == .iris { face = iris.refine(detected, in: buffer) }
                features = face.flatMap(model.features)
            case .intel:
                features = intel?.estimate(detected, in: buffer)
            case .eth, .mpii:
                if let input = FaceGazeInput(face: detected, model: model) {
                    features = local?.estimate(input, in: buffer)
                }
            }
        }
        return TrackingFrame(pixelBuffer: buffer, face: face, model: model, features: features, time: time)
    }
}
