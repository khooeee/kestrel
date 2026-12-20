import simd
import Testing
@testable import KestrelCore

struct IntelGazeTests {
    @Test func preservesBGRAndRowOrderWithPadding() {
        let bytes: [UInt8] = [1, 2, 3, 255, 4, 5, 6, 255, 0, 0, 0, 0,
                             7, 8, 9, 255, 10, 11, 12, 255, 0, 0, 0, 0]
        let crop = GazeCrop(size: 2, imageToCrop: matrix_identity_float3x3)
        var result = [Float](repeating: 0, count: 12)
        let success = bytes.withUnsafeBytes { base in
            result.withUnsafeMutableBufferPointer {
                crop.sample(bgra: base, width: 2, height: 2, bytesPerRow: 12, into: $0)
            }
        }
        #expect(success)
        #expect(result == [1, 4, 7, 10, 2, 5, 8, 11, 3, 6, 9, 12])
    }

    @Test func usesImageOrderAndDegrees() throws {
        let fixtures = GazeFeaturesTests()
        var other = fixtures.eye()
        other.outline = other.outline.map { .init(x: $0.x + 100, y: $0.y) }
        var face = fixtures.face(left: other, right: fixtures.eye())
        face.headPose = .init(roll: .pi / 6, yaw: .pi / 4, pitch: -.pi / 3)
        let input = try #require(IntelGazeInput(face: face))
        #expect(input.angles == [45, -60, -30])
        let center = SIMD3<Float>(30, 30, 1)
        #expect(simd_distance(input.left.imageToCrop * [100, 50, 1], center) < 0.001)
        #expect(simd_distance(input.right.imageToCrop * [200, 50, 1], center) < 0.001)
        face.leftEye = fixtures.eye(height: 1)
        #expect(IntelGazeInput(face: face) == nil)
    }

    @Test func normalizesDirection() {
        #expect(IntelGazeInput.features(x: 3, y: 0, z: 4) == GazeFeatures(x: 0.6, y: 0))
        #expect(IntelGazeInput.features(x: 0, y: 0, z: 0) == nil)
        #expect(IntelGazeInput.features(x: .nan, y: 1, z: 2) == nil)
    }
}
