import AppKit
import KestrelCore

/// Draws the face box, eye outlines and pupils over the camera picture.
final class FaceOverlayLayer: CALayer {
    /// Turns off Core Animation's default fades and slides, which would make
    /// the overlay lag behind the picture.
    static var noAnimations: [String: any CAAction] {
        ["contents": NSNull(), "bounds": NSNull(), "position": NSNull(), "path": NSNull(), "hidden": NSNull()]
    }

    private let faceShape = CAShapeLayer()
    private let eyeShape = CAShapeLayer()
    private let pupilShape = CAShapeLayer()

    override init() {
        super.init()
        actions = Self.noAnimations
        style(faceShape, stroke: NSColor.white.withAlphaComponent(0.7), fill: nil)
        style(eyeShape, stroke: .systemGreen, fill: nil)
        style(pupilShape, stroke: nil, fill: .systemRed)
    }

    /// Core Animation copies layers this way while rendering; the copy needs
    /// no shapes of its own.
    override init(layer: Any) {
        super.init(layer: layer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    /// Draws `face`, or clears the overlay when it is nil.
    func show(_ face: FaceSnapshot?) {
        let size = bounds.size
        faceShape.path = face.map { FaceOverlayPaths.box($0, in: size) }
        eyeShape.path = face.map { FaceOverlayPaths.eyes($0, in: size) }
        pupilShape.path = face.map { FaceOverlayPaths.pupils($0, in: size) }
    }

    /// Keeps lines sharp on Retina screens.
    func setScale(_ scale: CGFloat) {
        for shape in [faceShape, eyeShape, pupilShape] {
            shape.contentsScale = scale
        }
    }

    override func layoutSublayers() {
        super.layoutSublayers()
        for shape in [faceShape, eyeShape, pupilShape] {
            shape.frame = bounds
        }
    }

    private func style(_ shape: CAShapeLayer, stroke: NSColor?, fill: NSColor?) {
        shape.actions = Self.noAnimations
        shape.strokeColor = stroke?.cgColor
        shape.fillColor = fill?.cgColor
        shape.lineWidth = 1.5
        addSublayer(shape)
    }
}
