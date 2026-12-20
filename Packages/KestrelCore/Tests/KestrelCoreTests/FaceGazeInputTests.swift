import simd
import Testing
@testable import KestrelCore

struct FaceGazeInputTests {
    private func sample() -> FaceSnapshot {
        let fixtures = GazeFeaturesTests()
        var eye = fixtures.eye()
        eye.outline = eye.outline.map { .init(x: $0.x + 126, y: $0.y) }
        var face = fixtures.face(left: eye, right: fixtures.eye())
        face.imageSize = .init(width: 326, height: 80)
        face.noseBase = .init(x: 163, y: 20)
        face.mouthCenter = .init(x: 163, y: 5)
        return face
    }

    @Test func centersTheRightLandmarksAndScalesEyes() throws {
        let face = sample()
        for (model, y) in [(GazeModel.eth, Float(40)), (.mpii, 35)] {
            let input = try #require(FaceGazeInput(face: face, model: model))
            let matrix = input.crop.imageToCrop
            func project(_ x: Float, _ y: Float) -> SIMD2<Float> {
                let point = matrix * SIMD3(x, y, 1)
                return SIMD2(point.x, point.y) / point.z
            }
            #expect(simd_distance(project(163, y), [112, 112]) < 0.01)
            #expect(abs(project(226, 50).x - project(100, 50).x - 100.8) < 0.2)
            #expect(project(100, 50).y > 112)
        }
    }

    @Test func levelsATiltedFace() throws {
        var face = sample()
        face.leftEye.outline = face.leftEye.outline.map { .init(x: $0.x, y: $0.y + 20) }
        let input = try #require(FaceGazeInput(face: face, model: .eth))
        let a = input.crop.imageToCrop * SIMD3(100, 50, 1)
        let b = input.crop.imageToCrop * SIMD3(226, 70, 1)
        #expect(abs(a.y / a.z - b.y / b.z) < 0.1)
        #expect(a.x / a.z < b.x / b.z)
    }

    @Test func samplesTheExpectedPartOfTheCameraImage() {
        // Select the top-right two pixels of the first two rows of a 4 × 4 image.
        let bytes: [UInt8] = (0..<16).flatMap { [UInt8($0), 0, 0, 255] }
        let matrix = simd_float3x3([1, 0, 0], [0, 1, 0], [-2, -2, 1])
        let crop = GazeCrop(size: 2, imageToCrop: matrix)
        var result = [Float](repeating: 0, count: 12)
        let success = bytes.withUnsafeBytes { base in
            result.withUnsafeMutableBufferPointer {
                crop.sample(bgra: base, width: 4, height: 4, bytesPerRow: 16, into: $0)
            }
        }
        #expect(success)
        #expect(Array(result.prefix(4)) == [2, 3, 6, 7])
    }

    @Test func convertsNormalizedAnglesBackToCamera() throws {
        let input = try #require(FaceGazeInput(face: sample(), model: .eth))
        let angles = try #require(input.features(pitch: .pi / 6, yaw: .pi / 4))
        #expect(abs(angles.x + 0.6123724) < 1e-5)
        #expect(abs(angles.y - 0.5) < 1e-5)
        #expect(input.features(pitch: .nan, yaw: 0) == nil)
        var face = sample()
        face.imageSize.width = 600
        let offset = try #require(FaceGazeInput(face: face, model: .eth))
        let forward = try #require(offset.features(pitch: 0, yaw: 0))
        #expect(forward.x > 0)
    }

    @Test func handlesMissingLandmarksAndBlinks() {
        var face = sample()
        face.mouthCenter = nil
        #expect(FaceGazeInput(face: face, model: .mpii) == nil)
        #expect(FaceGazeInput(face: face, model: .eth) != nil)
        face.leftEye = GazeFeaturesTests().eye(height: 1)
        #expect(FaceGazeInput(face: face, model: .eth) == nil)
        #expect(GazeModel.allCases.compactMap(\.localName) == ["ETHXGaze", "MPIIFaceGaze"])
    }
}
