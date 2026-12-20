import CoreGraphics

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

    /// Where the pupil sits inside the eye opening.
    ///
    /// Zero is the center. −1 and 1 are the left and right edges across, and
    /// the bottom and top edges up and down, in image directions.
    public var pupilOffset: CGPoint? {
        guard let pupil, let box = outlineBounds, box.width > 0, box.height > 0 else { return nil }
        return CGPoint(
            x: (pupil.x - box.midX) / (box.width / 2),
            y: (pupil.y - box.midY) / (box.height / 2)
        )
    }

    /// Height of the eye opening divided by its width. It drops toward 0 in a blink.
    public var openness: Double? {
        guard let box = outlineBounds, box.width > 0 else { return nil }
        return box.height / box.width
    }
}
