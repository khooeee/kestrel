import CoreGraphics
import Foundation

/// One eye as seen in a single camera frame.
///
/// Points are in image pixels with a bottom-left origin, so ratios such as
/// `openness` are true proportions regardless of the image's aspect ratio.
public struct EyeSnapshot: Sendable, Equatable {
    /// Points around the eye opening.
    public var outline: [CGPoint]
    /// Center of the pupil, when found.
    public var pupil: CGPoint?

    public init(outline: [CGPoint], pupil: CGPoint?) {
        self.outline = outline
        self.pupil = pupil
    }

    /// Smallest rectangle containing the eye outline.
    public var outlineBounds: CGRect? {
        guard let first = outline.first else { return nil }
        var minX = first.x, maxX = first.x, minY = first.y, maxY = first.y
        for point in outline.dropFirst() {
            minX = min(minX, point.x)
            maxX = max(maxX, point.x)
            minY = min(minY, point.y)
            maxY = max(maxY, point.y)
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// The eye's corners: the outline points furthest left and right in the image.
    public var corners: (left: CGPoint, right: CGPoint)? {
        guard let left = outline.min(by: { $0.x < $1.x }),
              let right = outline.max(by: { $0.x < $1.x }),
              left != right
        else { return nil }
        return (left, right)
    }

    /// Where the pupil sits relative to the midpoint between the eye corners,
    /// in eye widths.
    ///
    /// `x` runs along the line through the corners, toward the image's right;
    /// `y` runs across it, toward the image's top. Measuring from the corners
    /// instead of the eyelids keeps blinks and squints from moving the value,
    /// and measuring along the eye's own axis cancels head tilt.
    public var pupilOffset: CGPoint? {
        guard let pupil, let (left, right) = corners else { return nil }
        let dx = right.x - left.x, dy = right.y - left.y
        let width = hypot(dx, dy)
        guard width > 0 else { return nil }
        let ux = dx / width, uy = dy / width
        let px = pupil.x - (left.x + right.x) / 2
        let py = pupil.y - (left.y + right.y) / 2
        return CGPoint(x: (px * ux + py * uy) / width, y: (py * ux - px * uy) / width)
    }

    /// Height of the eye opening divided by its width. It drops toward 0 in a blink.
    public var openness: Double? {
        guard let box = outlineBounds, box.width > 0 else { return nil }
        return box.height / box.width
    }
}
