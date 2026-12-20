import CoreGraphics
import KestrelCore

/// Builds the overlay's shapes, scaled from image pixels to the size the
/// picture is shown at.
enum FaceOverlayPaths {
    static let pupilRadius: CGFloat = 3

    static func box(_ face: FaceSnapshot, in size: CGSize) -> CGPath {
        var scale = transform(face, size)
        return CGPath(rect: face.bounds, transform: &scale)
    }

    static func eyes(_ face: FaceSnapshot, in size: CGSize) -> CGPath {
        let scale = transform(face, size)
        let path = CGMutablePath()
        for eye in [face.leftEye, face.rightEye] where eye.outline.count > 1 {
            path.addLines(between: eye.outline, transform: scale)
            path.closeSubpath()
        }
        return path
    }

    static func pupils(_ face: FaceSnapshot, in size: CGSize) -> CGPath {
        let scale = transform(face, size)
        let path = CGMutablePath()
        for pupil in [face.leftEye.pupil, face.rightEye.pupil].compactMap({ $0 }) {
            let center = pupil.applying(scale)
            path.addEllipse(in: CGRect(
                x: center.x - pupilRadius,
                y: center.y - pupilRadius,
                width: pupilRadius * 2,
                height: pupilRadius * 2
            ))
        }
        return path
    }

    private static func transform(_ face: FaceSnapshot, _ size: CGSize) -> CGAffineTransform {
        guard face.imageSize.width > 0, face.imageSize.height > 0 else { return .identity }
        return CGAffineTransform(scaleX: size.width / face.imageSize.width, y: size.height / face.imageSize.height)
    }
}
