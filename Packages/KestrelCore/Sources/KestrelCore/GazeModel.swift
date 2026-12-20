/// The detector whose measurements are mapped to screen coordinates.
public enum GazeModel: String, CaseIterable, Sendable {
    case vision, iris, intel

    public var title: String {
        switch self {
        case .vision: "Apple Vision"
        case .iris: "MediaPipe Iris"
        case .intel: "Intel"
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
