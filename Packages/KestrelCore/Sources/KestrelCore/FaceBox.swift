import CoreGraphics

/// Converts Vision's face-relative landmark points into image pixels.
///
/// Vision reports a face's bounds as fractions of the image, and each landmark
/// point as a fraction of those bounds. Both use a bottom-left origin, which
/// this type keeps.
public struct FaceBox: Sendable, Equatable {
    /// Face bounds as fractions of the image, origin bottom-left.
    public var normalizedBounds: CGRect
    /// Size of the camera image in pixels.
    public var imageSize: CGSize

    public init(normalizedBounds: CGRect, imageSize: CGSize) {
        self.normalizedBounds = normalizedBounds
        self.imageSize = imageSize
    }

    /// Face bounds in image pixels, origin bottom-left.
    public var pixelBounds: CGRect {
        CGRect(
            x: normalizedBounds.minX * imageSize.width,
            y: normalizedBounds.minY * imageSize.height,
            width: normalizedBounds.width * imageSize.width,
            height: normalizedBounds.height * imageSize.height
        )
    }

    /// The image pixel for a landmark point given as a fraction of the face bounds.
    public func imagePoint(fromFacePoint point: CGPoint) -> CGPoint {
        let bounds = pixelBounds
        return CGPoint(
            x: bounds.minX + point.x * bounds.width,
            y: bounds.minY + point.y * bounds.height
        )
    }
}
