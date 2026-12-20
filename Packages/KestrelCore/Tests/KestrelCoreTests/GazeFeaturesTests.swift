import CoreGraphics
import Testing
@testable import KestrelCore

struct GazeFeaturesTests {
    /// An eye 40 wide with corners at y 50 and its pupil `dx`, `dy` pixels off center.
    func eye(dx: Double = 0, dy: Double = 0, height: Double = 10) -> EyeSnapshot {
        EyeSnapshot(
            outline: [
                CGPoint(x: 80, y: 50), CGPoint(x: 100, y: 50 + height / 2),
                CGPoint(x: 120, y: 50), CGPoint(x: 100, y: 50 - height / 2),
            ],
            pupil: CGPoint(x: 100 + dx, y: 50 + dy)
        )
    }

    func face(left: EyeSnapshot, right: EyeSnapshot) -> FaceSnapshot {
        FaceSnapshot(
            imageSize: CGSize(width: 1280, height: 720),
            bounds: .zero,
            leftEye: left,
            rightEye: right,
            headPose: HeadPose(roll: nil, yaw: nil, pitch: nil)
        )
    }

    @Test func rejectsReadingsFromTheWrongSource() {
        var sample = face(left: eye(), right: eye())
        #expect(GazeModel.vision.features(from: sample) != nil)
        #expect(GazeModel.iris.features(from: sample) == nil)
        sample.pupilSource = .irisModel
        #expect(GazeModel.vision.features(from: sample) == nil)
        #expect(GazeModel.iris.features(from: sample) != nil)
    }

    @Test func averagesBothEyes() {
        let features = GazeFeatures(face: face(left: eye(dx: 4), right: eye(dx: 8, dy: 4)))
        #expect(abs((features?.x ?? 0) - 0.15) < 1e-9)
        #expect(abs((features?.y ?? 0) - 0.05) < 1e-9)
    }

    @Test func skipsAClosedEye() {
        let features = GazeFeatures(face: face(left: eye(dx: 4), right: eye(dx: 20, height: 1)))
        #expect(features == GazeFeatures(x: 0.1, y: 0))
    }

    @Test func nilWhenBothEyesAreClosed() {
        #expect(GazeFeatures(face: face(left: eye(height: 1), right: eye(height: 1))) == nil)
    }
}
