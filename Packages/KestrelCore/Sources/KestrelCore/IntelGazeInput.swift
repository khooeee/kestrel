import CoreGraphics
import simd

/// Intel's unmirrored 60 px eye crops, ordered from left to right in the camera image.
public struct IntelGazeInput: Sendable {
    public let left: GazeCrop
    public let right: GazeCrop
    public let angles: [Float]

    public init?(face: FaceSnapshot) {
        guard let a = Self.crop(face.leftEye), let b = Self.crop(face.rightEye),
              let leftX = face.leftEye.outlineBounds?.midX, let rightX = face.rightEye.outlineBounds?.midX,
              leftX != rightX
        else { return nil }
        (left, right) = leftX < rightX ? (a, b) : (b, a)
        // Vision reports radians with counterclockwise roll. Intel expects clockwise roll in degrees.
        let pose = face.headPose
        angles = [pose.yaw ?? 0, pose.pitch ?? 0, -(pose.roll ?? 0)].map { Float($0 * 180 / .pi) }
        guard angles.allSatisfy(\.isFinite) else { return nil }
    }

    private static func crop(_ eye: EyeSnapshot) -> GazeCrop? {
        guard let ends = eye.corners, (eye.openness ?? 0) >= GazeFeatures.minimumOpenness else { return nil }
        let width = hypot(ends.right.x - ends.left.x, ends.right.y - ends.left.y)
        guard width.isFinite, width >= 2 else { return nil }
        let x = Float((ends.left.x + ends.right.x) / 2)
        let y = Float((ends.left.y + ends.right.y) / 2)
        let scale = Float(60 / (1.8 * width))
        return GazeCrop(size: 60, imageToCrop: simd_float3x3(
            [scale, 0, 0], [0, scale, 0], [30 - scale * x, 30 - scale * y, 1]
        ))
    }

    /// Intel's direction vector does not have unit length.
    public static func features(x: Double, y: Double, z: Double) -> GazeFeatures? {
        let length = hypot(hypot(x, y), z)
        guard length.isFinite, length > 1e-8 else { return nil }
        return GazeFeatures(x: x / length, y: y / length)
    }
}
