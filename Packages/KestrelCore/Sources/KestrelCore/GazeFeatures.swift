import CoreGraphics

/// The two measurements calibration maps to the screen. Depending on the model,
/// they are average pupil offsets or components of a gaze direction.
public struct GazeFeatures: Sendable, Equatable, Codable {
    /// Eyes less open than this are treated as mid-blink and ignored.
    public static let minimumOpenness = 0.1

    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    /// Reads the features from a face, or returns nil when neither eye is open
    /// with a pupil found.
    public init?(face: FaceSnapshot) {
        let offsets = [face.leftEye, face.rightEye]
            .filter { ($0.openness ?? 0) >= Self.minimumOpenness }
            .compactMap(\.pupilOffset)
        guard !offsets.isEmpty else { return nil }
        let count = Double(offsets.count)
        x = offsets.reduce(0) { $0 + $1.x } / count
        y = offsets.reduce(0) { $0 + $1.y } / count
    }
}
