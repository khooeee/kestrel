import CoreGraphics
import Foundation

/// The square around one eye that the iris model looks at, following
/// MediaPipe's recipe: centered between the eye corners, turned so the corners
/// sit level, and 2.3 eye-widths across.
///
/// The model was trained on eyes with the nose-side corner on the right, as
/// the image-left eye appears in an unmirrored camera image. The other eye is
/// cropped flipped so it looks the same.
///
/// Image points are pixels with the origin at the bottom left. Crop points are
/// 0 to 64 with the origin at the bottom left too; the model's own outputs use
/// a top-left origin, which `imagePoint(fromModelPoint:)` accounts for.
public struct EyeCrop: Sendable, Equatable {
    /// Width and height of the model's input in pixels.
    public static let size: Double = 64
    /// The crop's width as a multiple of the distance between the eye corners.
    public static let scale = 2.3

    public let center: CGPoint
    /// Tilt of the line from left corner to right corner, in radians.
    public let angle: Double
    /// Crop width in image pixels.
    public let side: Double
    public let isFlipped: Bool

    /// Nil when the corners coincide.
    public init?(leftCorner: CGPoint, rightCorner: CGPoint, flipped: Bool) {
        let dx = rightCorner.x - leftCorner.x, dy = rightCorner.y - leftCorner.y
        let width = hypot(dx, dy)
        guard width > 0 else { return nil }
        center = CGPoint(x: (leftCorner.x + rightCorner.x) / 2, y: (leftCorner.y + rightCorner.y) / 2)
        angle = atan2(dy, dx)
        side = width * Self.scale
        isFlipped = flipped
    }

    /// Maps image points into the crop.
    public var imageToCrop: CGAffineTransform {
        let zoom = Self.size / side
        return CGAffineTransform(translationX: -center.x, y: -center.y)
            .concatenating(CGAffineTransform(rotationAngle: -angle))
            .concatenating(CGAffineTransform(scaleX: isFlipped ? -zoom : zoom, y: zoom))
            .concatenating(CGAffineTransform(translationX: Self.size / 2, y: Self.size / 2))
    }

    /// Maps crop points back into the image.
    public var cropToImage: CGAffineTransform {
        imageToCrop.inverted()
    }

    /// The image point for a point the model reports, given in crop pixels
    /// with the origin at the top left.
    public func imagePoint(fromModelPoint point: CGPoint) -> CGPoint {
        CGPoint(x: point.x, y: Self.size - point.y).applying(cropToImage)
    }
}
