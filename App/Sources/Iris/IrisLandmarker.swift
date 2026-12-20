import CoreML
import KestrelCore

/// Runs MediaPipe's iris model, converted to Core ML, on one eye crop.
///
/// It reuses one input buffer, so it must only be used from one thread at a
/// time; Kestrel uses it only on the camera queue.
final class IrisLandmarker: @unchecked Sendable {
    private let model: MLModel
    private let input: MLMultiArray

    /// Nil when the bundled model is missing or fails to load.
    init?() {
        guard let url = Bundle.main.url(forResource: "IrisLandmark", withExtension: "mlmodelc") else { return nil }
        let configuration = MLModelConfiguration()
        // The model is tiny, so the CPU beats the cost of handing work to the GPU or Neural Engine.
        configuration.computeUnits = .cpuOnly
        guard let model = try? MLModel(contentsOf: url, configuration: configuration),
              let input = try? MLMultiArray(shape: [1, 64, 64, 3], dataType: .float32)
        else { return nil }
        self.model = model
        self.input = input
    }

    /// Lets `fill` write the crop's 64 × 64 × 3 floats, runs the model, and
    /// returns its eye contour and iris outputs.
    func landmarks(fill: (UnsafeMutablePointer<Float>) -> Void) -> (contour: [Float], iris: [Float])? {
        input.withUnsafeMutableBufferPointer(ofType: Float.self) { buffer, _ in
            if let base = buffer.baseAddress { fill(base) }
        }
        guard let features = try? MLDictionaryFeatureProvider(dictionary: ["image": input]),
              let output = try? model.prediction(from: features),
              let contour = output.featureValue(for: "eyeContour")?.multiArrayValue,
              let iris = output.featureValue(for: "iris")?.multiArrayValue
        else { return nil }
        return (floats(contour), floats(iris))
    }

    private func floats(_ array: MLMultiArray) -> [Float] {
        guard array.dataType == .float32 else {
            return (0..<array.count).map { array[$0].floatValue }
        }
        return array.withUnsafeBufferPointer(ofType: Float.self) { Array($0) }
    }
}
