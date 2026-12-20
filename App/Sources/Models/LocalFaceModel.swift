import CoreML
import CoreVideo
import KestrelCore

/// Loads only the version and input layout produced by the bundled installer.
/// The model, input and feature provider are confined to the capture queue.
final class LocalFaceModel {
    private let model: MLModel
    private let image: MLMultiArray
    private let inputs: MLDictionaryFeatureProvider

    init?(selection: GazeModel) {
        guard let url = selection.localURL else { return nil }
        do {
            let configuration = MLModelConfiguration()
            configuration.computeUnits = .cpuOnly
            model = try MLModel(contentsOf: url, configuration: configuration)
            let description = model.modelDescription
            let metadata = description.metadata[.creatorDefinedKey] as? [String: String]
            guard metadata?["kestrel"] == url.deletingPathExtension().lastPathComponent,
                  let input = description.inputDescriptionsByName["image"]?.multiArrayConstraint,
                  input.dataType == .float32, input.shape == [1, 3, 224, 224],
                  description.outputDescriptionsByName["angles"]?.multiArrayConstraint?.shape == [1, 2]
            else { return nil }
            image = try MLMultiArray(shape: input.shape, dataType: .float32)
            inputs = try MLDictionaryFeatureProvider(dictionary: ["image": image])
        } catch { return nil }
    }

    func estimate(_ input: FaceGazeInput, in frame: CVPixelBuffer) -> GazeFeatures? {
        guard input.crop.read(frame, into: image),
              let result = try? model.prediction(from: inputs),
              let angles = result.featureValue(for: "angles")?.multiArrayValue, angles.count == 2
        else { return nil }
        return input.features(pitch: angles[0].floatValue, yaw: angles[1].floatValue)
    }
}
