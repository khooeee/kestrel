import CoreML
import CoreVideo
import KestrelCore

/// One model and reusable inputs, confined to the serial camera queue.
final class IntelGaze {
    private let model: MLModel
    private let left: MLMultiArray
    private let right: MLMultiArray
    private let pose: MLMultiArray
    private let inputs: MLDictionaryFeatureProvider

    init?() {
        guard let url = Bundle.main.url(forResource: "IntelGaze", withExtension: "mlmodelc") else { return nil }
        let configuration = MLModelConfiguration()
        configuration.computeUnits = .cpuOnly
        do {
            model = try MLModel(contentsOf: url, configuration: configuration)
            left = try MLMultiArray(shape: [1, 3, 60, 60], dataType: .float32)
            right = try MLMultiArray(shape: [1, 3, 60, 60], dataType: .float32)
            pose = try MLMultiArray(shape: [1, 3], dataType: .float32)
            inputs = try MLDictionaryFeatureProvider(dictionary: [
                "left_eye_image": left, "right_eye_image": right, "head_pose_angles": pose,
            ])
        } catch { return nil }
    }

    func estimate(_ face: FaceSnapshot, in frame: CVPixelBuffer) -> GazeFeatures? {
        guard let input = IntelGazeInput(face: face),
              input.left.read(frame, into: left), input.right.read(frame, into: right) else { return nil }
        for (i, angle) in input.angles.enumerated() {
            pose[i] = NSNumber(value: angle)
        }
        guard let prediction = try? model.prediction(from: inputs),
              let vector = prediction.featureValue(for: "gaze_vector")?.multiArrayValue, vector.count == 3
        else { return nil }
        return IntelGazeInput.features(x: vector[0].doubleValue, y: vector[1].doubleValue, z: vector[2].doubleValue)
    }
}
