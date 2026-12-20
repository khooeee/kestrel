import CoreGraphics
import simd

/// Builds a normalized ptgaze patch and retains the rotation needed to
/// express the prediction in the camera's coordinate system.
public struct FaceGazeInput: Sendable {
    public let crop: GazeCrop
    private let toCamera: simd_float3x3

    public init?(face: FaceSnapshot, model: GazeModel) {
        // Both reference models use the four eye corners and two more
        // points, on the nose for ETH and the lips for MPIIFaceGaze.
        let anchor: CGPoint?
        switch model {
        case .eth: anchor = face.noseBase
        case .mpii: anchor = face.mouthCenter
        default: return nil
        }
        guard let anchor, let a = Self.center(face.leftEye), let b = Self.center(face.rightEye),
              face.imageSize.width > 0, face.imageSize.height > 0 else { return nil }
        let (left, right) = a.x < b.x ? (a, b) : (b, a)
        guard right.x - left.x > 4 else { return nil }
        let center = (left + right + SIMD2(Float(anchor.x), Float(anchor.y))) / 3

        // Map bottom-left image pixels to pinhole camera rays (y down).
        // macOS lacks camera intrinsics here. Use ptgaze's uncalibrated
        // camera convention, with focal length equal to image width.
        let width = Float(face.imageSize.width)
        let height = Float(face.imageSize.height)
        let focal = width
        let rays = simd_float3x3([1 / focal, 0, 0], [0, -1 / focal, 0],
                                [-width / (2 * focal), height / (2 * focal), 1])
        let z = simd_normalize(rays * SIMD3(center, 1))
        let y = simd_normalize(simd_cross(z, rays * SIMD3(right - left, 0)))
        let x = simd_cross(y, z)
        toCamera = simd_float3x3(x, y, z)
        let normalized = toCamera.transpose * rays

        // Estimate distance using the ptgaze template's 63 mm eye spacing.
        // Both trained cameras give 1600 px/m (960 / 0.6 and 1600 / 1.0).
        let l = normalized * SIMD3(left, 1)
        let r = normalized * SIMD3(right, 1)
        let separation = r.x / r.z - l.x / l.z
        let yaw = Float(face.headPose.yaw ?? 0)
        let apparentWidth = 0.063 * max(0.5, cos(yaw))
        let scale = 1600 * apparentWidth / separation
        guard scale.isFinite, scale > 0 else { return nil }
        let toPatch = simd_float3x3([scale, 0, 0], [0, -scale, 0], [112, 112, 1])
        crop = GazeCrop(size: 224, imageToCrop: toPatch * normalized)
    }

    private static func center(_ eye: EyeSnapshot) -> SIMD2<Float>? {
        guard let ends = eye.corners, (eye.openness ?? 0) >= GazeFeatures.minimumOpenness else { return nil }
        return SIMD2(Float(ends.left.x + ends.right.x), Float(ends.left.y + ends.right.y)) / 2
    }

    /// ptgaze angles are in radians and describe a ray pointing toward the viewer.
    public func features(pitch: Float, yaw: Float) -> GazeFeatures? {
        guard pitch.isFinite, yaw.isFinite else { return nil }
        let ray = SIMD3(-cos(pitch) * sin(yaw), -sin(pitch), -cos(pitch) * cos(yaw))
        let direction = toCamera * ray
        return GazeFeatures(x: Double(direction.x), y: -Double(direction.y))
    }
}
