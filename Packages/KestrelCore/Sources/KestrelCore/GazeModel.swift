/// The detector whose measurements are mapped to screen coordinates.
public enum GazeModel: String, CaseIterable, Sendable {
    case vision, iris, intel, eth, mpii

    public var title: String {
        switch self {
        case .vision: "Apple Vision"
        case .iris: "MediaPipe Iris"
        case .intel: "Intel"
        case .eth: "ETH-XGaze"
        case .mpii: "MPIIFaceGaze"
        }
    }

    /// Base names for locally converted, independently trained ptgaze models.
    public var localName: String? {
        switch self {
        case .eth: "ETHXGaze"
        case .mpii: "MPIIFaceGaze"
        default: nil
        }
    }

    /// Never apply an iris calibration to Vision's fallback measurements.
    public func features(from face: FaceSnapshot) -> GazeFeatures? {
        switch (self, face.pupilSource) {
        case (.vision, .vision), (.iris, .irisModel): GazeFeatures(face: face)
        default: nil
        }
    }
}
